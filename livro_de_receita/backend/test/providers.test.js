// Testes de callGemini (via askModel) com fetch global simulado: sem rede, sem chave real.
// Config ficticia ANTES do require; dotenv substituido por no-op para nao carregar backend/.env.
const path = require('path');
const dotenvPath = require.resolve('dotenv', { paths: [path.join(__dirname, '..')] });
require.cache[dotenvPath] = { id: dotenvPath, filename: dotenvPath, loaded: true, exports: { config: () => ({}) } };

process.env.GEMINI_API_KEY = 'fake-key';
process.env.OPENAI_API_KEY = '';
process.env.AI_PROVIDER = 'gemini';
process.env.GEMINI_MODEL = 'main-model';
process.env.GEMINI_FALLBACK_MODELS = 'fb1, main-model ,fb2,';
process.env.PROVIDER_TIMEOUT_MS = '6000';
process.env.AI_DAILY_LIMIT = '100000'; // cota alta: aqui nao limita as reservas

// Deve acompanhar HEDGE_DELAY_MS de src/providers.js (nao exportado)
const HEDGE = 2500;
const TIMEOUT = 6000;

const test = require('node:test');
const assert = require('node:assert/strict');
const { askModel, resolveProvider, modelFor } = require('../src/providers');

const VALID = JSON.stringify({ action: 'recipe_info', responseText: 'A receita nao informa.' });
const geminiBody = (text) => ({ candidates: [{ content: { parts: [{ text }] } }] });
const ok = (text = VALID) => new Response(JSON.stringify(geminiBody(text)), { status: 200 });
const status = (code) => new Response('erro simulado', { status: code });

// Pendura ate o AbortSignal disparar (simula modelo lento)
const hang = (signal) =>
  new Promise((_, reject) => {
    signal.addEventListener('abort', () => {
      const e = new Error('This operation was aborted');
      e.name = 'AbortError';
      reject(e);
    }, { once: true });
  });
const delay = (ms, signal, fn) =>
  new Promise((resolve, reject) => {
    const t = setTimeout(() => resolve(fn()), ms);
    signal.addEventListener('abort', () => { clearTimeout(t); const e = new Error('aborted'); e.name = 'AbortError'; reject(e); }, { once: true });
  });

let calls;
let aborted;
// handlers: { model: (call, nthCallForModel) => Promise<Response> }
function mockFetch(handlers) {
  calls = [];
  aborted = [];
  const t0 = Date.now();
  const perModel = {};
  global.fetch = (url, options) => {
    const model = decodeURIComponent(/models\/([^:]+):generateContent/.exec(url)[1]);
    perModel[model] = (perModel[model] || 0) + 1;
    const call = { model, at: Date.now() - t0, headers: options.headers, body: JSON.parse(options.body), signal: options.signal };
    calls.push(call);
    options.signal.addEventListener('abort', () => aborted.push(model), { once: true });
    const h = handlers[model];
    if (!h) return Promise.reject(new Error(`modelo inesperado: ${model}`));
    return h(call, perModel[model]);
  };
}

const realWarn = console.warn;
test.before(() => { console.warn = () => {}; });
test.after(() => { console.warn = realWarn; });

test('config: provedor gemini, modelo principal e reservas sem duplicar o principal', () => {
  assert.equal(resolveProvider(), 'gemini');
  assert.equal(modelFor('gemini'), 'main-model');
});

test('principal responde OK: 1 chamada, thinkingLevel minimal + schema, chave no header', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(ok()) });
  const text = await askModel('gemini', 'pergunta');
  assert.equal(text, VALID);
  assert.equal(calls.length, 1);
  const gc = calls[0].body.generationConfig;
  assert.deepEqual(gc.thinkingConfig, { thinkingLevel: 'minimal' });
  assert.ok(gc.responseSchema);
  assert.equal(gc.responseMimeType, 'application/json');
  assert.equal(calls[0].headers['x-goog-api-key'], 'fake-key');
});

test('principal 503 -> reserva fb1 disparada na hora e vence', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(status(503)), fb1: () => Promise.resolve(ok()) });
  const t = Date.now();
  const text = await askModel('gemini', 'p');
  assert.equal(text, VALID);
  assert.deepEqual(calls.map((c) => c.model), ['main-model', 'fb1']);
  assert.ok(Date.now() - t < 1000, 'nao deveria esperar o hedge');
});

for (const code of [429, 500, 404]) {
  test(`principal ${code} e retryable -> reserva vence`, async () => {
    mockFetch({ 'main-model': () => Promise.resolve(status(code)), fb1: () => Promise.resolve(ok()) });
    assert.equal(await askModel('gemini', 'p'), VALID);
  });
}

test('principal lento -> fb1 disparada apos HEDGE (2,5 s) vence e o principal e cancelado', async () => {
  mockFetch({ 'main-model': (c) => hang(c.signal), fb1: () => Promise.resolve(ok()) });
  const t = Date.now();
  const text = await askModel('gemini', 'p');
  const elapsed = Date.now() - t;
  assert.equal(text, VALID);
  assert.equal(calls[1].model, 'fb1');
  assert.ok(calls[1].at >= HEDGE - 100 && calls[1].at < HEDGE + 700, `fb1 em ${calls[1].at} ms`);
  assert.ok(elapsed < HEDGE + 1000);
  assert.ok(aborted.includes('main-model'), 'principal deveria ser abortado');
  assert.equal(calls.length, 2, 'fb2 nao deveria ser chamada');
});

test('principal responde depois da reserva comecar, mas antes dela: principal vence e fb1 e cancelada', async () => {
  mockFetch({ 'main-model': (c) => delay(HEDGE + 300, c.signal, () => ok()), fb1: (c) => hang(c.signal) });
  assert.equal(await askModel('gemini', 'p'), VALID);
  assert.ok(aborted.includes('fb1'));
});

test('todos falham com 503 -> rejeita rapido com o ultimo erro', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(status(503)), fb1: () => Promise.resolve(status(503)), fb2: () => Promise.resolve(status(503)) });
  const t = Date.now();
  await assert.rejects(askModel('gemini', 'p'), /gemini 503/);
  assert.ok(Date.now() - t < 1000);
  assert.deepEqual(calls.map((c) => c.model), ['main-model', 'fb1', 'fb2']);
});

test('todos lentos -> modelos escalonados a cada HEDGE e rejeita dentro do prazo (PROVIDER_TIMEOUT_MS)', async () => {
  mockFetch({ 'main-model': (c) => hang(c.signal), fb1: (c) => hang(c.signal), fb2: (c) => hang(c.signal) });
  const t = Date.now();
  await assert.rejects(askModel('gemini', 'p'));
  const elapsed = Date.now() - t;
  assert.ok(elapsed <= TIMEOUT + 300, `rejeitou em ${elapsed} ms`);
  assert.ok(elapsed >= TIMEOUT - 200, `rejeitou cedo demais: ${elapsed} ms`);
  assert.deepEqual(calls.map((c) => c.model), ['main-model', 'fb1', 'fb2']);
  assert.ok(calls[2].at >= 2 * HEDGE - 100 && calls[2].at < 2 * HEDGE + 700, `fb2 em ${calls[2].at} ms`);
});

test('JSON invalido do principal -> reserva vence', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(ok('isto nao e json')), fb1: () => Promise.resolve(ok()) });
  assert.equal(await askModel('gemini', 'p'), VALID);
});

test('resposta vazia do principal (sem candidates) -> reserva vence', async () => {
  mockFetch({
    'main-model': () => Promise.resolve(new Response(JSON.stringify({ candidates: [] }), { status: 200 })),
    fb1: () => Promise.resolve(ok()),
  });
  assert.equal(await askModel('gemini', 'p'), VALID);
});

test('JSON em bloco ```json do principal e aceito', async () => {
  const fenced = '```json\n' + VALID + '\n```';
  mockFetch({ 'main-model': () => Promise.resolve(ok(fenced)) });
  assert.equal(await askModel('gemini', 'p'), fenced);
});

test('erro de rede no principal (fetch rejeita) -> reserva vence', async () => {
  mockFetch({ 'main-model': () => Promise.reject(new TypeError('fetch failed')), fb1: () => Promise.resolve(ok()) });
  assert.equal(await askModel('gemini', 'p'), VALID);
});

test('401 (nao retryable) -> rejeita sem chamar reservas', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(status(401)), fb1: () => Promise.resolve(ok()) });
  await assert.rejects(askModel('gemini', 'p'), /gemini 401/);
  assert.equal(calls.length, 1);
});

test('400 com schema -> 2a tentativa sem schema e sem thinking responde OK', async () => {
  mockFetch({ 'main-model': (c, n) => Promise.resolve(n === 1 ? status(400) : ok()) });
  assert.equal(await askModel('gemini', 'p'), VALID);
  assert.equal(calls.length, 2);
  const gc2 = calls[1].body.generationConfig;
  assert.equal(gc2.thinkingConfig, undefined);
  assert.equal(gc2.responseSchema, undefined);
  assert.equal(gc2.responseMimeType, 'application/json');
});

test('400 nas duas tentativas do principal (BUG-AS-01 corrigido) -> reserva disparada na hora vence', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(status(400)), fb1: () => Promise.resolve(ok()) });
  const t = Date.now();
  assert.equal(await askModel('gemini', 'p'), VALID);
  assert.deepEqual(calls.map((c) => c.model), ['main-model', 'main-model', 'fb1']);
  assert.ok(Date.now() - t < 1000);
});

test('403 (chave) nao e retryable -> rejeita sem chamar reservas', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(status(403)), fb1: () => Promise.resolve(ok()) });
  await assert.rejects(askModel('gemini', 'p'), /gemini 403/);
  assert.equal(calls.length, 1);
});

test('apos vencer, nenhum timer pendente segura a chamada (BUG-AS-02 corrigido)', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(ok()) });
  const before = process.getActiveResourcesInfo().filter((r) => r === 'Timeout').length;
  await askModel('gemini', 'p');
  const after = process.getActiveResourcesInfo().filter((r) => r === 'Timeout').length;
  assert.ok(after <= before, 'timers antes=' + before + ' depois=' + after);
});

// T-200 (IA-03): filtros de conteúdo do Gemini ligados; bloqueio não tenta reserva
test('T-200: corpo da chamada leva safetySettings das 4 categorias', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(ok()) });
  await askModel('gemini', 'pergunta');
  const settings = calls[0].body.safetySettings;
  assert.equal(settings.length, 4);
  assert.ok(settings.every((s) => s.threshold && s.threshold !== 'BLOCK_NONE' && s.threshold !== 'OFF'));
  assert.equal(settings.find((s) => s.category === 'HARM_CATEGORY_DANGEROUS_CONTENT').threshold, 'BLOCK_ONLY_HIGH');
});

for (const blocked of [
  { promptFeedback: { blockReason: 'SAFETY' } },
  { candidates: [{ finishReason: 'SAFETY' }] },
  { candidates: [{ finishReason: 'PROHIBITED_CONTENT', content: { parts: [{ text: '' }] } }] },
]) {
  test(`T-200: resposta bloqueada (${JSON.stringify(blocked).slice(0, 50)}) falha sem chamar reserva`, async () => {
    mockFetch({
      'main-model': () => Promise.resolve(new Response(JSON.stringify(blocked), { status: 200 })),
      fb1: () => Promise.resolve(ok()),
      fb2: () => Promise.resolve(ok()),
    });
    await assert.rejects(askModel('gemini', 'pergunta'), /bloqueado/);
    assert.deepEqual(calls.map((c) => c.model), ['main-model']);
  });
}
