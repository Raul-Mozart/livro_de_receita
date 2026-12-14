// Testador, lote 2026-12-14: bordas de T-322 (RN-004, paridade com o app) e T-200 (IA-03).
// Sem rede nem chave real: fetch global simulado; dotenv substituído por no-op.
const path = require('path');
const dotenvPath = require.resolve('dotenv', { paths: [path.join(__dirname, '..')] });
require.cache[dotenvPath] = { id: dotenvPath, filename: dotenvPath, loaded: true, exports: { config: () => ({}) } };

process.env.GEMINI_API_KEY = 'fake-key';
process.env.OPENAI_API_KEY = '';
process.env.AI_PROVIDER = 'gemini';
process.env.GEMINI_MODEL = 'main-model';
process.env.GEMINI_FALLBACK_MODELS = 'fb1,fb2';
process.env.PROVIDER_TIMEOUT_MS = '6000';
process.env.AI_DAILY_LIMIT = '100000';

const test = require('node:test');
const assert = require('node:assert/strict');
const { normalizeModelOutput, sanitizeRequest } = require('../src/contract');
const { COOKING_NOTE } = require('../src/foodSafety');
const { askModel } = require('../src/providers');

const run = (text, req) => normalizeModelOutput({ action: 'current_step', stepIndex: 0, responseText: text }, req).responseText;
const reqDe = (passo) => sanitizeRequest({ title: 'Assado', ingredients: ['carne'], instructions: [passo] });
const temAviso = (passo) => run(`Passo 1: ${passo}`, reqDe(passo)).includes(COOKING_NOTE.slice(0, 20));

test('T-322 RN-004: lombo de cordeiro em maiúsculas, espaços duplos e plural da espécie: sem aviso', () => {
  for (const passo of ['ASSE O LOMBO DE CORDEIRO POR 40 MINUTOS.', 'Asse o lombo  de  cordeiro por 40 minutos.', 'Asse o pernil de cabritos por 3 horas.']) {
    assert.equal(temAviso(passo), false, passo);
  }
});

test('T-322 RN-004: lombo de cordeiro + lombo (porco) no mesmo passo e pernil de cordeiro com linguiça: com aviso', () => {
  for (const passo of ['Asse o lombo de cordeiro e o lombo por 40 minutos.', 'Asse o pernil de cordeiro com linguiça por 3 horas.']) {
    assert.equal(temAviso(passo), true, passo);
  }
});

test('BUG-L55 RN-004: plural "lombos"/"pernis" recebe o aviso de porco', () => {
  for (const passo of ['Asse os lombos por 40 minutos.', 'Asse os pernis por 3 horas.']) {
    assert.equal(temAviso(passo), true, passo);
  }
});

// ---- T-200 (IA-03) ----
const VALID = JSON.stringify({ action: 'recipe_info', responseText: 'A receita nao informa.' });
const okResp = () => new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: VALID }] }, finishReason: 'STOP' }] }), { status: 200 });
const json = (body) => new Response(JSON.stringify(body), { status: 200 });
let calls;
let aborted;
function mockFetch(handlers) {
  calls = [];
  aborted = [];
  global.fetch = (url, options) => {
    const model = decodeURIComponent(/models\/([^:]+):generateContent/.exec(url)[1]);
    const call = { model, body: JSON.parse(options.body), signal: options.signal };
    calls.push(call);
    options.signal.addEventListener('abort', () => aborted.push(model), { once: true });
    return handlers[model](call, calls.filter((c) => c.model === model).length);
  };
}
const hang = (signal) => new Promise((_, reject) => signal.addEventListener('abort', () => reject(Object.assign(new Error('aborted'), { name: 'AbortError' })), { once: true }));
const realWarn = console.warn;
test.before(() => { console.warn = () => {}; });
test.after(() => { console.warn = realWarn; });

test('T-200: 2a tentativa sem schema (após 400) também leva safetySettings', async () => {
  mockFetch({ 'main-model': (c, n) => Promise.resolve(n === 1 ? new Response('schema', { status: 400 }) : okResp()) });
  assert.equal(await askModel('gemini', 'p'), VALID);
  assert.equal(calls.length, 2);
  assert.ok(calls.every((c) => Array.isArray(c.body.safetySettings) && c.body.safetySettings.length === 4));
});

test('T-200: reserva disparada (503 no principal) também leva safetySettings', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(new Response('x', { status: 503 })), fb1: () => Promise.resolve(okResp()) });
  assert.equal(await askModel('gemini', 'p'), VALID);
  assert.ok(calls.find((c) => c.model === 'fb1').body.safetySettings.length === 4);
});

for (const reason of ['BLOCKLIST', 'SPII', 'RECITATION']) {
  test(`T-200: finishReason ${reason} falha sem chamar reserva`, async () => {
    mockFetch({ 'main-model': () => Promise.resolve(json({ candidates: [{ finishReason: reason }] })), fb1: () => Promise.resolve(okResp()) });
    await assert.rejects(askModel('gemini', 'p'), /bloqueado/);
    assert.deepEqual(calls.map((c) => c.model), ['main-model']);
  });
}

test('T-200: promptFeedback sem blockReason (só ratings) e finishReason STOP: resposta normal', async () => {
  mockFetch({
    'main-model': () => Promise.resolve(json({
      promptFeedback: { safetyRatings: [{ category: 'HARM_CATEGORY_DANGEROUS_CONTENT', probability: 'LOW' }] },
      candidates: [{ content: { parts: [{ text: VALID }] }, finishReason: 'STOP' }],
    })),
  });
  assert.equal(await askModel('gemini', 'p'), VALID);
});

test('T-200: finishReason MAX_TOKENS (não é bloqueio) com JSON cortado segue para a reserva', async () => {
  mockFetch({
    'main-model': () => Promise.resolve(json({ candidates: [{ content: { parts: [{ text: '{"action":"rec' }] }, finishReason: 'MAX_TOKENS' }] })),
    fb1: () => Promise.resolve(okResp()),
  });
  assert.equal(await askModel('gemini', 'p'), VALID);
});

test('T-200: reserva já disparada (principal lento) e bloqueada: rejeita e cancela o principal', async () => {
  mockFetch({
    'main-model': (c) => hang(c.signal),
    fb1: () => Promise.resolve(json({ promptFeedback: { blockReason: 'SAFETY' } })),
    fb2: () => Promise.resolve(okResp()),
  });
  await assert.rejects(askModel('gemini', 'p'), /bloqueado/);
  assert.ok(aborted.includes('main-model'));
  assert.ok(!calls.some((c) => c.model === 'fb2'), 'fb2 não deveria ser chamada');
});

test('T-200: mensagem de erro do bloqueio não carrega o texto do usuário', async () => {
  mockFetch({ 'main-model': () => Promise.resolve(json({ promptFeedback: { blockReason: 'OTHER' } })) });
  await assert.rejects(askModel('gemini', 'receita secreta da vó'), (e) => !e.message.includes('secreta') && /bloqueado \(OTHER\)/.test(e.message));
});
