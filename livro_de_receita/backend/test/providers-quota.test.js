// callGemini x cota diaria de IA (consumeAiQuota): cada reserva disparada conta 1.
// Arquivo proprio (node --test isola processo por arquivo) para controlar AI_DAILY_LIMIT.
// Sem rede e sem chave real: fetch simulado; dotenv no-op (nao carrega backend/.env).
const path = require('path');
const dotenvPath = require.resolve('dotenv', { paths: [path.join(__dirname, '..')] });
require.cache[dotenvPath] = { id: dotenvPath, filename: dotenvPath, loaded: true, exports: { config: () => ({}) } };

process.env.GEMINI_API_KEY = 'fake-key';
process.env.OPENAI_API_KEY = '';
process.env.AI_PROVIDER = 'gemini';
process.env.GEMINI_MODEL = 'main-model';
process.env.GEMINI_FALLBACK_MODELS = 'fb1,fb2';
process.env.PROVIDER_TIMEOUT_MS = '3000';
process.env.AI_DAILY_LIMIT = '2';

const test = require('node:test');
const assert = require('node:assert/strict');
const { askModel } = require('../src/providers');
const { consumeAiQuota } = require('../src/security');

const VALID = JSON.stringify({ action: 'help', responseText: 'ok' });
const ok = () => new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text: VALID }] } }] }), { status: 200 });
const s503 = () => Promise.resolve(new Response('sobrecarga simulada', { status: 503 }));

let calls = [];
function mockFetch(handlers) {
  calls = [];
  global.fetch = (url) => {
    const model = decodeURIComponent(/models\/([^:]+):generateContent/.exec(url)[1]);
    calls.push(model);
    const h = handlers[model];
    return h ? h() : Promise.reject(new Error(`modelo inesperado: ${model}`));
  };
}

const realWarn = console.warn;
test.before(() => { console.warn = () => {}; });
test.after(() => { console.warn = realWarn; });

test('cota: cada reserva disparada consome 1 da cota diaria', async () => {
  assert.equal(consumeAiQuota(), true); // a rota consome a 1a chamada (limite 2 -> resta 1)
  mockFetch({ 'main-model': s503, fb1: () => Promise.resolve(ok()) });
  assert.equal(await askModel('gemini', 'p'), VALID);
  assert.deepEqual(calls, ['main-model', 'fb1']);
  assert.equal(consumeAiQuota(), false, 'cota deveria ter acabado (rota + fb1)');
});

test('cota esgotada: reservas nao sao disparadas e a chamada rejeita com o erro do principal', async () => {
  mockFetch({ 'main-model': s503, fb1: () => Promise.resolve(ok()) });
  await assert.rejects(askModel('gemini', 'p'), /gemini 503/);
  assert.deepEqual(calls, ['main-model']);
});

test(
  'BUG-AS-03: cota esgotada + principal 503 rejeita na hora, sem esperar o prazo inteiro',
  async () => {
    mockFetch({ 'main-model': s503 });
    const t = Date.now();
    await assert.rejects(askModel('gemini', 'p'));
    const elapsed = Date.now() - t;
    assert.ok(elapsed < 1000, `rejeitou em ${elapsed} ms`);
  },
);
