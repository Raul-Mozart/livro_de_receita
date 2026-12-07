// Testes do contrato app <-> backend (normalizeModelOutput)
// Regra: ações só de informação nunca marcam/desmarcam ingredientes ou passos.
const test = require('node:test');
const assert = require('node:assert/strict');
const { normalizeModelOutput, sanitizeRequest } = require('../src/contract');

const req = sanitizeRequest({
  transcript: 'qual a temperatura do forno?',
  title: 'Bolo',
  ingredients: ['farinha', 'ovos', 'leite'],
  instructions: ['misture', 'asse', 'sirva'],
  currentStepIndex: 1,
});

const marked = {
  checkIngredients: [0, 1],
  uncheckIngredients: [2],
  checkSteps: [0],
  uncheckSteps: [1, 2],
  responseText: 'ok',
};

const INFO_ONLY = ['recipe_info', 'ingredient_info', 'explain_step', 'help', 'smalltalk', 'decline', 'general', 'repeat_last'];

for (const action of INFO_ONLY) {
  test(`INFO_ONLY: ${action} zera check/uncheck de ingredientes e passos`, () => {
    const out = normalizeModelOutput({ ...marked, action }, req);
    assert.equal(out.action, action);
    assert.deepEqual(out.checkIngredients, []);
    assert.deepEqual(out.uncheckIngredients, []);
    assert.deepEqual(out.checkSteps, []);
    assert.deepEqual(out.uncheckSteps, []);
    assert.equal(out.responseText, 'ok');
  });
}

test('acao desconhecida vira general e tambem nao marca nada', () => {
  const out = normalizeModelOutput({ ...marked, action: 'apagar_tudo' }, req);
  assert.equal(out.action, 'general');
  assert.deepEqual(out.uncheckSteps, []);
  assert.deepEqual(out.checkIngredients, []);
});

test('action ausente vira general sem marcacoes', () => {
  const out = normalizeModelOutput({ ...marked }, req);
  assert.equal(out.action, 'general');
  assert.deepEqual(out.checkSteps, []);
});

test('complete_step mantem checkSteps', () => {
  const out = normalizeModelOutput({ action: 'complete_step', checkSteps: [1], stepIndex: 2, responseText: 'feito' }, req);
  assert.deepEqual(out.checkSteps, [1]);
  assert.equal(out.stepIndex, 2);
});

test('uncheck_steps mantem uncheckSteps', () => {
  const out = normalizeModelOutput({ action: 'uncheck_steps', uncheckSteps: [0, 1], responseText: 'ok' }, req);
  assert.deepEqual(out.uncheckSteps, [0, 1]);
});

test('check_ingredients e uncheck_ingredients mantem marcacoes', () => {
  assert.deepEqual(normalizeModelOutput({ action: 'check_ingredients', checkIngredients: [0, 2] }, req).checkIngredients, [0, 2]);
  assert.deepEqual(normalizeModelOutput({ action: 'uncheck_ingredients', uncheckIngredients: [1] }, req).uncheckIngredients, [1]);
});

test('marcacoes validas filtram indices fora do limite, negativos, nao inteiros e duplicados', () => {
  const out = normalizeModelOutput(
    { action: 'start_prep', checkIngredients: [0, 0, -1, 3, 99, 1.5, '1', 2] },
    req,
  );
  assert.deepEqual(out.checkIngredients, [0, 2]);
});

test('marcacoes nao-array viram lista vazia', () => {
  const out = normalizeModelOutput({ action: 'complete_step', checkSteps: '0' }, req);
  assert.deepEqual(out.checkSteps, []);
});
