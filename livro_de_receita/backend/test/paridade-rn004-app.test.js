// Testador 2026-12-15: paridade RN-004 com o interpretador local do app.
// Mesmos casos de ../../test/fixtures/paridade_rn004.json usados em
// test/paridade_rn004_app_backend_test.dart. Sem rede nem chave de provedor.
process.env.GEMINI_API_KEY = '';
process.env.OPENAI_API_KEY = '';
process.env.AI_PROVIDER = '';
const fs = require('fs');
const path = require('path');
const test = require('node:test');
const assert = require('node:assert/strict');
const { normalizeModelOutput, sanitizeRequest } = require('../src/contract');
const { topicRefusal, COOKING_NOTE } = require('../src/foodSafety');

const fixture = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', 'test', 'fixtures', 'paridade_rn004.json'), 'utf8'));
const run = (text, req, action = 'recipe_info') => normalizeModelOutput({ action, stepIndex: 0, responseText: text }, req).responseText;
const temAviso = (passo) => {
  const req = sanitizeRequest({ title: 'Teste', ingredients: ['farinha'], instructions: ['Tempere.', passo] });
  return run(`Passo 2: ${passo}`, req, 'current_step').includes(COOKING_NOTE.slice(0, 20));
};

test('RN-004 T-337 (paridade app): lombo/pernil sem aviso', () => {
  for (const passo of fixture.carne_sem_aviso) assert.equal(temAviso(passo), false, passo);
});

test('RN-004 T-337 (paridade app): lombo/pernil com aviso', () => {
  for (const passo of fixture.carne_com_aviso) assert.equal(temAviso(passo), true, passo);
});

test('RN-004 recusa por tema (paridade app): mesmos casos do _foodSafetyIntent', () => {
  const assunto = { validade: 'Sobre validade e conservação de comida', saude: 'Sobre saúde e restrições alimentares' };
  for (const caso of fixture.recusa_tema) {
    const req = sanitizeRequest({ transcript: caso.fala, title: 'Teste', ingredients: ['farinha'], instructions: caso.passos });
    const r = topicRefusal(req);
    if (caso.recusa === null) assert.equal(r, null, caso.fala);
    else assert.ok(r && r.startsWith(assunto[caso.recusa]), `${caso.fala} → ${r}`);
  }
});

// Reteste BUG-L43 e BUG-L47 (T-313) com bordas novas
const bolo = sanitizeRequest({ title: 'Bolo', ingredients: ['farinha', 'ovos'], instructions: ['Misture', 'Asse a 180 graus por 40 minutos'] });
const frito = sanitizeRequest({ title: 'Frango frito', ingredients: ['frango'], instructions: ['Frite'] });

test('reteste BUG-L47: "ao ponto de neve" e variações ficam', () => {
  for (const t of ['Bata as claras ao ponto de neve.', 'Bata as claras em neve até o ponto de neve.', 'BATA AS CLARAS AO PONTO DE NEVE.', 'Bata as claras ao ponto de picos firmes.']) {
    assert.equal(run(t, bolo), t, t);
  }
});

test('reteste BUG-L43: "molho rosado" fica; frango rosado não', () => {
  const t = 'Frite o frango e sirva com molho rosado e salada.';
  assert.match(run(t, frito), /^Frite o frango e sirva com molho rosado e salada\./);
  assert.doesNotMatch(run('Sirva o frango rosado.', frito), /Sirva o frango rosado/);
});
