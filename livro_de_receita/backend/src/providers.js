// Chamadas aos provedores de IA (Gemini ou OpenAI)
const config = require('./config');
const { SYSTEM_PROMPT, GEMINI_RESPONSE_SCHEMA } = require('./prompt');
const { parseModelJson } = require('./contract');
const { consumeAiQuota } = require('./security');

// Provedor escolhido por AI_PROVIDER ou pela chave disponível
function resolveProvider() {
  if (config.aiProvider === 'gemini' && config.geminiApiKey) return 'gemini';
  if (config.aiProvider === 'openai' && config.openaiApiKey) return 'openai';
  if (config.geminiApiKey) return 'gemini';
  if (config.openaiApiKey) return 'openai';
  return null;
}

function modelFor(provider) {
  if (provider === 'gemini') return config.geminiModel;
  if (provider === 'openai') return config.openaiModel;
  return null;
}

// cancelSignal (opcional): cancela de fora, ex.: outro modelo já respondeu
async function fetchWithTimeout(url, options, timeoutMs = config.providerTimeoutMs, cancelSignal) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  const onCancel = () => controller.abort();
  if (cancelSignal) cancelSignal.addEventListener('abort', onCancel, { once: true });
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } finally {
    clearTimeout(timer);
    if (cancelSignal) cancelSignal.removeEventListener('abort', onCancel);
  }
}

// Sem resposta do modelo atual nesse tempo, dispara o próximo em paralelo
// (acima da latência usual de 1-2 s, para não dobrar o custo à toa)
const HEDGE_DELAY_MS = 2500;

// Resposta só vale se for JSON utilizável (senão outro modelo ainda pode vencer)
function assertJson(text) {
  try {
    parseModelJson(text);
  } catch (_) {
    const error = new Error('invalid json from model');
    error.retryable = true;
    throw error;
  }
  return text;
}

// Gemini sobrecarregado (503/429) ou lento: dispara o principal e, a cada
// HEDGE_DELAY_MS sem resposta (ou logo após uma falha), o próximo modelo
// reserva; vale a primeira resposta válida. Tudo dentro de PROVIDER_TIMEOUT_MS
// (o app espera 8 s). Ao vencer, as outras chamadas são canceladas.
function callGemini(userPrompt) {
  const models = [config.geminiModel, ...config.geminiFallbackModels.filter((m) => m !== config.geminiModel)];
  const deadline = Date.now() + config.providerTimeoutMs;
  const controllers = [];
  let started = 0;
  let failed = 0;
  let settled = false;
  let lastError;
  let hedgeTimer;
  let guardTimer;

  return new Promise((resolve, reject) => {
    const finish = (fn, value) => {
      if (settled) return;
      settled = true;
      clearTimeout(hedgeTimer);
      clearTimeout(guardTimer);
      controllers.forEach((c) => c.abort());
      fn(value);
    };

    // Devolve true se disparou mais um modelo
    const startNext = () => {
      clearTimeout(hedgeTimer);
      if (settled || started >= models.length) return false;
      const remaining = deadline - Date.now();
      if (remaining < 500) return false;
      // O 1º modelo já foi contado na rota; cada reserva disparado conta 1 na cota diária
      if (started > 0 && !consumeAiQuota()) return false;
      const model = models[started];
      started += 1;
      const controller = new AbortController();
      controllers.push(controller);
      callGeminiModel(model, userPrompt, remaining, controller.signal)
        .then(assertJson)
        .then((text) => finish(resolve, text))
        .catch((error) => {
          if (settled) return;
          failed += 1;
          lastError = error;
          console.warn(`[assistant] ${model} falhou (${String(error.message).slice(0, 40)})`);
          if (!error.retryable) return finish(reject, error);
          // Nada mais em andamento e nenhum reserva pôde sair (fim da fila, prazo ou cota): desiste já
          if (!startNext() && failed >= started) finish(reject, lastError);
        });
      if (started < models.length) hedgeTimer = setTimeout(startNext, HEDGE_DELAY_MS);
      return true;
    };

    // Garantia: ninguém respondeu até o prazo
    guardTimer = setTimeout(() => finish(reject, lastError || new Error('gemini: tempo esgotado')), config.providerTimeoutMs + 100);
    startNext();
  });
}

// Filtros de conteúdo do Gemini: nos modelos 2.5+ vêm desligados por padrão
// (T-200, IA-03). "Perigoso" só no alto, para não barrar faca, fogo ou flambar.
const GEMINI_SAFETY_SETTINGS = [
  { category: 'HARM_CATEGORY_HARASSMENT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
  { category: 'HARM_CATEGORY_HATE_SPEECH', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
  { category: 'HARM_CATEGORY_SEXUALLY_EXPLICIT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
  { category: 'HARM_CATEGORY_DANGEROUS_CONTENT', threshold: 'BLOCK_ONLY_HIGH' },
];
const BLOCKED_FINISH = new Set(['SAFETY', 'PROHIBITED_CONTENT', 'BLOCKLIST', 'SPII', 'RECITATION']);

async function callGeminiModel(model, userPrompt, timeoutMs, cancelSignal) {
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
  const buildBody = (withSchema) => ({
    systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
    contents: [{ role: 'user', parts: [{ text: userPrompt }] }],
    safetySettings: GEMINI_SAFETY_SETTINGS,
    generationConfig: {
      responseMimeType: 'application/json',
      // Raciocínio mínimo: sem ele os Gemini 3 levavam 5-15 s (medido em 2026-12-07);
      // com ele, ~1 s. Se o modelo recusar (400), a 2ª tentativa vai sem os extras.
      ...(withSchema ? { responseSchema: GEMINI_RESPONSE_SCHEMA, thinkingConfig: { thinkingLevel: 'minimal' } } : {}),
      maxOutputTokens: 800,
    },
  });
  const startedAt = Date.now();
  const send = (withSchema) =>
    fetchWithTimeout(
      url,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': config.geminiApiKey },
        body: JSON.stringify(buildBody(withSchema)),
      },
      Math.max(timeoutMs - (Date.now() - startedAt), 1),
      cancelSignal,
    );

  let response;
  try {
    response = await send(true);
    // Alguns modelos não aceitam o esquema: tenta de novo só com JSON
    if (response.status === 400) {
      response = await send(false);
    }
  } catch (error) {
    // Tempo esgotado ou falha de rede: vale tentar outro modelo
    error.retryable = true;
    throw error;
  }
  if (!response.ok) {
    const error = new Error(`gemini ${response.status}: ${(await response.text()).slice(0, 300)}`);
    // Sobrecarga, cota do modelo ou erro do Google: outro modelo pode responder
    // 400 também: um modelo pode recusar parâmetros que outro aceita; 401/403 (chave) não
    error.retryable = response.status === 400 || response.status === 404 || response.status === 429 || response.status >= 500;
    throw error;
  }
  const data = await response.json();
  // Bloqueado pelo filtro: outro modelo não ajuda e gastaria cota; o app
  // responde com o interpretador local (502)
  const finishReason = data?.candidates?.[0]?.finishReason;
  if (data?.promptFeedback?.blockReason || BLOCKED_FINISH.has(finishReason)) {
    const error = new Error(`gemini bloqueado (${data?.promptFeedback?.blockReason || finishReason})`);
    error.retryable = false;
    throw error;
  }
  const parts = data?.candidates?.[0]?.content?.parts || [];
  return parts.map((part) => part.text || '').join('');
}

async function callOpenAI(userPrompt) {
  const response = await fetchWithTimeout('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${config.openaiApiKey}`,
    },
    body: JSON.stringify({
      model: config.openaiModel,
      messages: [
        { role: 'system', content: SYSTEM_PROMPT },
        { role: 'user', content: userPrompt },
      ],
      response_format: { type: 'json_object' },
      temperature: 0.2,
      max_tokens: 800,
    }),
  });
  if (!response.ok) {
    throw new Error(`openai ${response.status}: ${(await response.text()).slice(0, 300)}`);
  }
  const data = await response.json();
  return data?.choices?.[0]?.message?.content ?? '';
}

async function askModel(provider, userPrompt) {
  return provider === 'gemini' ? callGemini(userPrompt) : callOpenAI(userPrompt);
}

module.exports = { resolveProvider, modelFor, askModel, GEMINI_SAFETY_SETTINGS };
