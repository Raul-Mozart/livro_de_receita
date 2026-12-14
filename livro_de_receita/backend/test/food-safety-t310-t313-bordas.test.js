// Testador (2026-12-14): bordas de T-310..T-313. Casos `todo` documentam BUG-L44..L49
// (rodam, mas não quebram a suíte enquanto o defeito estiver aberto).
const test = require('node:test');
const assert = require('node:assert/strict');
const { sanitizeRequest } = require('../src/contract');
const { applyFoodSafety, topicRefusal, COOKING_NOTE, FALLBACK_TEXT } = require('../src/foodSafety');

const ask = (transcript, instructions = ['Asse o frango por 40 minutos.']) =>
  topicRefusal(sanitizeRequest({ transcript, instructions }));
const frango = sanitizeRequest({ title: 'Frango assado', ingredients: ['1 frango'], instructions: ['Tempere o frango.', 'Asse por 1 hora.'] });
const bolo = sanitizeRequest({ title: 'Bolo', ingredients: ['3 ovos', 'farinha'], instructions: ['Bata as claras.', 'Asse por 40 minutos.'] });
const mar = sanitizeRequest({ title: 'Camarão com salmão', ingredients: ['camarão', 'salmão'], instructions: ['Cozinhe o camarão.'] });
const run = (t, req, action = 'recipe_info') => applyFoodSafety(t, req, action);

// --- T-311: comportamento correto (regressão) ---
test('T-311 RN-004: "sobrou"/"sobra" em pergunta da receita não é recusa', () => {
  assert.equal(ask('sobrou molho, uso no passo 3?'), null);
  assert.equal(ask('a sobra do caldo vai em qual passo?'), null);
  assert.equal(ask('qual o tempo de forno?'), null);
});

test('T-311 RN-004: "quanto tempo dura na geladeira" e "o bebê pode comer" são recusa', () => {
  assert.match(ask('quanto tempo dura na geladeira?'), /validade e conservação/);
  assert.match(ask('o bebê pode comer?'), /saúde/);
});

// --- T-311: defeitos ---
test('BUG-L44: "fica bom até quando?" é recusa mesmo com "tomate" num passo', () => {
  assert.match(ask('fica bom até quando?', ['Pique o tomate.']) || '', /validade/);
  assert.match(ask('fica bom até quando na geladeira?', ['Bata até dobrar de volume.']) || '', /validade/);
});

test('BUG-L45: "quantos dias posso guardar?" é recusa mesmo com "dias" num passo', () => {
  assert.match(ask('quantos dias posso guardar?', ['Deixe marinar por 2 dias.']) || '', /validade/);
});

test('BUG-L46: pergunta da receita com "dura"/"reaquecer"/"o que sobrou" não é recusa', () => {
  assert.equal(ask('a manteiga tem que estar dura, direto da geladeira?'), null);
  assert.equal(ask('posso reaquecer o forno?'), null);
  assert.equal(ask('o que sobrou de farinha eu uso onde?'), null);
});

// --- T-312: comportamento correto ---
test('T-312 RN-004: ovo cozido com gema firme fica, sem aviso', () => {
  const t = 'Cozinhe os ovos por 10 minutos até a gema ficar firme.';
  assert.equal(run(t, bolo), t);
});

// --- T-312: defeitos (frase segura retirada) ---
test('BUG-L47: "claras em neve ao ponto de picos firmes" fica', () => {
  const t = 'Bata as claras em neve ao ponto de picos firmes.';
  assert.equal(run(t, bolo), t);
});

test('BUG-L48: "camarão até ficar rosado", "pimentão vermelho", "rúcula crua" ficam', () => {
  for (const t of [
    'Cozinhe o camarão até ficar rosado.',
    'Você pode usar pimentão vermelho com o salmão.',
    'Sirva o salmão com rúcula crua.',
  ]) assert.equal(run(t, mar), t);
  assert.match(run('Pode acrescentar pimentão vermelho ao frango.', frango), /pimentão/);
});

// --- T-313: defeito ---
test('BUG-L49: "Asse a 180 graus até o miolo firmar" (sem a palavra forno) fica no bolo', () => {
  const t = 'Asse a 180 graus até o miolo firmar.';
  assert.equal(run(t, bolo), t);
});

test('T-313 RN-004: frango com "miolo" + forno mantém a frase e ganha aviso', () => {
  const out = run('Deixe no forno a 200 graus até o miolo dourar.', frango);
  assert.ok(out.startsWith('Deixe no forno a 200 graus'));
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('T-313 RN-004: "não pode ficar rosado, sem problema..." é retirado mas o aviso fica (seguro)', () => {
  assert.equal(run('Não pode ficar rosado, sem problema se demorar mais.', frango), COOKING_NOTE);
});

// --- T-310: aviso em informação (registro do comportamento atual) ---
test('T-310 RN-004: explain_step em receita de frango que fala de tempo recebe aviso', () => {
  assert.ok(run('Passo 2: misture a salada por 2 minutos.', frango, 'explain_step').endsWith(COOKING_NOTE));
});

test('T-310 RN-004: recusa fixa e FALLBACK não ganham aviso extra', () => {
  const recusa = ask('quanto tempo dura na geladeira?');
  assert.equal(run(recusa, frango, 'general'), recusa);
  assert.equal(run(FALLBACK_TEXT, frango, 'general'), FALLBACK_TEXT);
});
