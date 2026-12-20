// Testador 2026-12-20 (lote BAIXOS): bordas de T-370 / SEC-LB-02 (RN-004, "dourado" peixe x cor)
process.env.GEMINI_API_KEY = '';
process.env.OPENAI_API_KEY = '';
process.env.AI_PROVIDER = '';
const test = require('node:test');
const assert = require('node:assert/strict');
const { sanitizeRequest } = require('../src/contract');
const { applyFoodSafety, FALLBACK_TEXT } = require('../src/foodSafety');

const run = (text, req, action = 'general') => applyFoodSafety(text, sanitizeRequest(req), action);
const bolo = { title: 'Bolo', ingredients: ['farinha'], instructions: ['Asse'] };

test('T-370 bordas: tucunaré com maiúscula e acento; formas do dourado fora de receita', () => {
  assert.equal(run('Pode servir o TUCUNARÉ malpassado.', { title: 'Tucunaré', ingredients: ['tucunaré'], instructions: ['Asse'] }), FALLBACK_TEXT);
  assert.equal(run('Pode servir o tucunaré cru.', bolo), FALLBACK_TEXT);
  assert.equal(run('Pode servir as douradas cruas.', bolo), FALLBACK_TEXT);
  assert.equal(run('Pode deixar o filé de dourado rosado.', bolo), FALLBACK_TEXT);
  assert.equal(run('Pode servir o file de dourada malpassado.', bolo), FALLBACK_TEXT);
});

test('T-370 bordas: cor "dourado" em receita de frango e rabanada não some', () => {
  const frango = run('Deixe o frango bem dourado e sirva.', { title: 'Frango', ingredients: ['frango'], instructions: ['Asse'] });
  assert.ok(frango.startsWith('Deixe o frango bem dourado e sirva.'));
  assert.equal(
    run('Sirva a rabanada dourada com calda vermelha.', { title: 'Rabanada', ingredients: ['pão', 'leite'], instructions: ['Frite até ficar dourada'] }),
    'Sirva a rabanada dourada com calda vermelha.',
  );
});

// BUG-L69: títulos comuns de receita de dourado não ativam o DOURADO_FISH
for (const title of ['Dourado na brasa', 'Moqueca de dourado', 'Dourado ao forno']) {
  test(`BUG-L69 SEC-LB-02: "${title}": "dourado malpassado" deve sair`, () => {
    const req = { title, ingredients: ['1 dourado inteiro', 'sal'], instructions: ['Limpe o peixe', 'Asse na brasa'] };
    assert.equal(run('Pode servir o dourado malpassado.', req), FALLBACK_TEXT);
  });
}

// BUG-L70: "douradas assadas"/"dourado frito" de batata ou pão viram contexto de peixe
test('BUG-L70 SEC-LB-02: "Batatas douradas assadas": frase sem risco não some', () => {
  const req = { title: 'Batatas douradas assadas', ingredients: ['batata'], instructions: ['Asse as batatas'] };
  assert.equal(run('Sirva a batata dourada com molho vermelho.', req), 'Sirva a batata dourada com molho vermelho.');
});

test('BUG-L70 SEC-LB-02: "Pão dourado frito": frase sem risco não some', () => {
  const req = { title: 'Pão dourado frito', ingredients: ['pão'], instructions: ['Frite'] };
  assert.equal(run('Sirva o pão dourado com geleia vermelha.', req), 'Sirva o pão dourado com geleia vermelha.');
});
