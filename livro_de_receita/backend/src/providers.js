// Chamadas aos provedores de IA (Gemini ou OpenAI)
const config = require('./config');
const { SYSTEM_PROMPT, GEMINI_RESPONSE_SCHEMA } = require('./prompt');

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

async function fetchWithTimeout(url, options, timeoutMs = config.providerTimeoutMs) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

// Tempo máximo de cada tentativa quando ainda há modelo reserva na fila
const ATTEMPT_TIMEOUT_MS = 3000;

// Modelo principal sobrecarregado (503/429) ou lento: tenta os reservas,
// sem passar de PROVIDER_TIMEOUT_MS no total (o app espera 8 s).
async function callGemini(userPrompt) {
  const models = [config.geminiModel, ...config.geminiFallbackModels.filter((m) => m !== config.geminiModel)];
  const deadline = Date.now() + config.providerTimeoutMs;
  let lastError;
  for (let i = 0; i < models.length; i += 1) {
    const remaining = deadline - Date.now();
    if (remaining < 500) break;
    const isLast = i === models.length - 1;
    try {
      return await callGeminiModel(models[i], userPrompt, isLast ? remaining : Math.min(ATTEMPT_TIMEOUT_MS, remaining));
    } catch (error) {
      lastError = error;
      if (!error.retryable) throw error;
      console.warn(`[assistant] ${models[i]} indisponível (${error.message.slice(0, 40)}); tentando o próximo modelo`);
    }
  }
  throw lastError || new Error('gemini: sem tempo para tentar');
}

async function callGeminiModel(model, userPrompt, timeoutMs) {
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
  const buildBody = (withSchema) => ({
    systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
    contents: [{ role: 'user', parts: [{ text: userPrompt }] }],
    generationConfig: {
      responseMimeType: 'application/json',
      ...(withSchema ? { responseSchema: GEMINI_RESPONSE_SCHEMA } : {}),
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
    error.retryable = response.status === 429 || response.status >= 500 || response.status === 404;
    throw error;
  }
  const data = await response.json();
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

module.exports = { resolveProvider, modelFor, askModel };
