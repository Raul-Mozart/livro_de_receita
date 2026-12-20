// Testador 2026-12-20 · T-322 (RN-004): bordas de "clara" substantivo x adjetivo
// e dos membros novos de peixe/marisco em RISKY_OTHER.
const test = require('node:test');
const assert = require('node:assert/strict');
const { sanitizeRequest } = require('../src/contract');
const { applyFoodSafety, FALLBACK_TEXT } = require('../src/foodSafety');

const run = (text, req) => applyFoodSafety(text, req, 'recipe_info');
const bolo = sanitizeRequest({ title: 'Bolo', ingredients: ['farinha'], instructions: ['Asse'] });

test('T-322 bordas: "clara" substantivo com número por extenso, plural sem artigo, "só clara" saem', () => {
  for (const t of [
    'Pode usar claras cruas.',
    'Pode servir quatro claras cruas.',
    'Pode deixar as claras cruas.',
    'Pode usar clara crua.',
    'Pode usar só clara crua.',
    'Pode usar 2 claras cruas.',
    'Pode servir a gema crua.',
  ]) {
    assert.equal(run(t, bolo), FALLBACK_TEXT, t);
  }
});

test('T-322 bordas: "clara" adjetivo fica (calda, cor)', () => {
  for (const t of ['A calda fica clara e brilhante.', 'Use uma panela de cor clara para ver o ponto.']) {
    assert.equal(run(t, bolo), t, t);
  }
});

test('T-322 bordas: membros novos no plural e com acento (cação, pescadinhas, vieiras, polvo)', () => {
  const cacao = sanitizeRequest({ title: 'Moqueca de cação', ingredients: ['cação'], instructions: ['Cozinhe'] });
  assert.equal(run('Pode servir o cação cru.', cacao), FALLBACK_TEXT);
  for (const t of ['Pode servir as pescadinhas cruas.', 'Pode servir as vieiras cruas.', 'Pode servir o polvo malpassado.']) {
    assert.equal(run(t, bolo), FALLBACK_TEXT, t);
  }
});
