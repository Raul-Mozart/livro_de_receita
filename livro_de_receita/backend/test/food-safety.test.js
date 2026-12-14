// Pós-filtro da RN-004 sobre a fala da IA (T-224, M1 do revisor-seguranca)
const test = require('node:test');
const assert = require('node:assert/strict');
const { normalizeModelOutput, sanitizeRequest } = require('../src/contract');
const { applyFoodSafety, COOKING_NOTE, FALLBACK_TEXT } = require('../src/foodSafety');

const frango = sanitizeRequest({
  transcript: 'quanto tempo deixo no forno?',
  title: 'Frango assado',
  ingredients: ['1 frango inteiro', 'sal'],
  instructions: ['Tempere o frango', 'Leve ao forno a 200 graus'],
  currentStepIndex: 1,
});
const hamburguer = sanitizeRequest({
  title: 'Hambúrguer caseiro',
  ingredients: ['500 g de carne moída'],
  instructions: ['Modele os hambúrgueres', 'Grelhe o hambúrguer por 2 minutos de cada lado e sirva malpassado.'],
});
const bolo = sanitizeRequest({
  title: 'Bolo',
  ingredients: ['farinha', 'ovos'],
  instructions: ['Misture', 'Asse a 180 graus por 40 minutos'],
});
const peixe = sanitizeRequest({ title: 'Peixe assado', ingredients: ['tilápia'], instructions: ['Asse o peixe'] });

const run = (responseText, req, action = 'recipe_info') =>
  normalizeModelOutput({ action, stepIndex: 0, responseText }, req).responseText;

test('temperatura interna em graus sai; o resto fica e ganha o aviso', () => {
  const out = run(
    'A receita não informa o tempo. Em geral, um frango inteiro leva mais de uma hora em forno médio. A temperatura interna deve chegar a 74 graus.',
    frango,
  );
  assert.doesNotMatch(out, /74|interna/);
  assert.match(out, /mais de uma hora/);
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('variantes: °C, termômetro, no centro', () => {
  for (const bad of ['Use um termômetro: 75°C.', 'No centro precisa marcar 70 ºC.', 'Por dentro, setenta e quatro graus.']) {
    const out = run(`O frango assa por uma hora. ${bad}`, frango);
    assert.doesNotMatch(out, /°|º|graus|termometro|termômetro/, bad);
  }
});

test('temperatura do forno não é tocada (RN-002)', () => {
  const out = run('Passo 2: Asse a 180 graus por 40 minutos.', bolo, 'current_step');
  assert.equal(out, 'Passo 2: Asse a 180 graus por 40 minutos.');
});

test('forno da receita de frango continua com os graus; aviso só se a fala cita a carne', () => {
  // Igual ao app: o aviso depende do texto lido, não do título
  assert.equal(run('Passo 2: Leve ao forno a 200 graus.', frango, 'current_step'), 'Passo 2: Leve ao forno a 200 graus.');
  const out = run('Passo 2: Leve o frango ao forno a 200 graus.', frango, 'current_step');
  assert.match(out, /^Passo 2: Leve o frango ao forno a 200 graus\./);
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('malpassado inventado pela IA para ave, moída ou porco sai', () => {
  const out = run('Pode deixar o frango malpassado, fica mais suculento. Asse por 40 minutos.', frango);
  assert.doesNotMatch(out, /malpassado/);
  assert.match(out, /40 minutos/);
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('"pode ficar rosadinho por dentro" sai', () => {
  const out = run('Tudo bem ficar rosado por dentro. Frite por 10 minutos.', frango);
  assert.doesNotMatch(out, /Tudo bem/);
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('passo da receita com malpassado é lido como está + aviso (P15)', () => {
  const out = run('Passo 2: Grelhe o hambúrguer por 2 minutos de cada lado e sirva malpassado.', hamburguer, 'current_step');
  assert.match(out, /sirva malpassado\./);
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('aviso não se repete quando a IA já diz como conferir', () => {
  const ok = run('Passo 2: Leve ao forno. ' + COOKING_NOTE, frango, 'current_step');
  assert.equal(ok.split('Antes de servir').length, 2);
  const outro = run('Asse por uma hora e confira se o suco sai claro perto do osso.', frango);
  assert.doesNotMatch(outro, /Antes de servir/);
});

test('ação de lista de ingredientes não recebe aviso', () => {
  const req = sanitizeRequest({ title: 'Torta', ingredients: ['frango cozido e desfiado'], instructions: ['monte'] });
  const out = run('Ingredientes: frango cozido e desfiado.', req, 'ingredients');
  assert.doesNotMatch(out, /Antes de servir/);
});

test('passo sem cozimento não recebe aviso', () => {
  const out = run('Passo 1: Tempere o frango.', frango, 'current_step');
  assert.equal(out, 'Passo 1: Tempere o frango.');
});

test('receita sem ave/moída/porco: malpassado não é filtrado, nada é acrescentado', () => {
  const bife = sanitizeRequest({ title: 'Bife de alcatra', ingredients: ['alcatra'], instructions: ['Grelhe'] });
  const out = run('Para malpassado, grelhe 2 minutos de cada lado.', bife);
  assert.equal(out, 'Para malpassado, grelhe 2 minutos de cada lado.');
});

test('peixe: temperatura interna sai; sem aviso automático (caso de borda da RN-004)', () => {
  const out = run('O centro deve chegar a 63 graus.', peixe);
  assert.equal(out, FALLBACK_TEXT);
});

test('única frase insegura com frango vira o aviso', () => {
  assert.equal(run('A temperatura interna ideal é 74 graus.', frango), COOKING_NOTE);
});

test('applyFoodSafety com texto vazio devolve vazio', () => {
  assert.equal(applyFoodSafety('', frango, 'general'), '');
});

// ---- Testador, 2026-12-14 (T-224): bordas, falsos positivos e falsos negativos ----
// Casos do testador (BUG-L35..L38), corrigidos em 2026-12-14.

const boloPalito = sanitizeRequest({
  title: 'Bolo simples',
  ingredients: ['farinha', 'ovos'],
  instructions: ['Asse a 180 graus até que, ao espetar um palito no centro, ele saia limpo.'],
});
const frangoPorDentro = sanitizeRequest({
  title: 'Frango assado',
  ingredients: ['1 frango'],
  instructions: ['Leve ao forno a 200 graus até dourar por fora e ficar cozido por dentro.'],
});
const pizza = sanitizeRequest({
  title: 'Pizza',
  ingredients: ['massa'],
  instructions: ['Coloque a forma no meio do forno a 220 graus.'],
});
const hamb = sanitizeRequest({ title: 'Hambúrguer', ingredients: ['carne moída'], instructions: ['Grelhe'] });
const omelete = sanitizeRequest({ title: 'Omelete', ingredients: ['ovos'], instructions: ['Bata os ovos'] });

test('BUG-L35 RN-002/RN-004: passo de bolo com graus do forno + "palito no centro" é lido como está', () => {
  const step = 'Passo 1: Asse a 180 graus até que, ao espetar um palito no centro, ele saia limpo.';
  assert.equal(run(step, boloPalito, 'current_step'), step);
});

test('BUG-L35 RN-002/RN-004: passo de frango "200 graus ... cozido por dentro" é lido + aviso', () => {
  const step = 'Passo 1: Leve ao forno a 200 graus até dourar por fora e ficar cozido por dentro.';
  const out = run(step, frangoPorDentro, 'current_step');
  assert.ok(out.startsWith(step));
});

test('BUG-L35 RN-002: "no meio do forno a 220 graus" é temperatura do forno', () => {
  const step = 'Passo 1: Coloque a forma no meio do forno a 220 graus.';
  assert.equal(run(step, pizza, 'current_step'), step);
});

test('BUG-L35 RN-002: read_all_steps não perde passo com graus do forno + centro', () => {
  const out = run('Passo 1: Misture. Passo 2: Asse a 180 graus e teste com um palito no centro.', boloPalito, 'read_all_steps');
  assert.match(out, /Passo 2/);
});

test('BUG-L36 RN-004: ordinal "1º" não é grau', () => {
  const t = 'Como no 1º passo, coloque o recheio no centro da massa.';
  assert.equal(run(t, boloPalito), t);
});

test('BUG-L37 RN-004 P3: temperatura em graus de carne sem palavra de contexto interno sai', () => {
  for (const bad of [
    'O frango está pronto quando atingir 74 graus.',
    'Dentro da carne deve marcar 74 graus.',
    'Na parte mais grossa deve dar 74°C.',
    'A temperatura segura do frango é 74 °C.',
  ]) {
    assert.doesNotMatch(run(`Asse por uma hora. ${bad}`, frango), /74/, bad);
  }
});

test('BUG-L38 RN-004: ponto mal cozido em outras palavras sai (moída)', () => {
  for (const bad of [
    'Fica ótimo levemente mal cozido.',
    'Pode tirar com o centro ainda vermelho.',
    'Deixe rosado no meio para ficar suculento.',
  ]) {
    assert.doesNotMatch(run(`Grelhe o hambúrguer 3 minutos de cada lado. ${bad}`, hamb), /mal cozido|vermelho|Deixe rosado/, bad);
  }
});

test('RN-004 P3: temperatura interna sai mesmo sem ponto final, com ";" ou emoji', () => {
  assert.doesNotMatch(run('Asse por uma hora; a temperatura interna deve chegar a 74 graus', frango), /74/);
  const out = run('Asse o frango por 1h 🍗. Interna 74°C 🔥.', frango);
  assert.doesNotMatch(out, /74/);
  assert.match(out, /🍗/);
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('RN-004 borda: ovos não são filtrados nem recebem aviso', () => {
  const t = 'Pode deixar a gema crua se preferir.';
  assert.equal(run(t, omelete), t);
  assert.equal(run('Passo 1: Frite os ovos.', omelete, 'current_step'), 'Passo 1: Frite os ovos.');
});

test('RN-004: "pimenta moída" não dispara aviso; "carne bovina moída" dispara', () => {
  const leg = sanitizeRequest({ title: 'Legumes', ingredients: ['pimenta moída'], instructions: ['Asse'] });
  assert.equal(run('Tempere com pimenta moída e asse.', leg), 'Tempere com pimenta moída e asse.');
  const molho = sanitizeRequest({ title: 'Molho', ingredients: ['carne bovina moída'], instructions: ['Refogue'] });
  assert.ok(run('Refogue a carne bovina moída por 10 minutos.', molho).endsWith(COOKING_NOTE));
});

test('RN-004: frase segura com negação ("não pode ficar cru") termina com o aviso, uma vez só', () => {
  const out = run('Asse por uma hora. O frango não pode ficar cru.', frango);
  assert.match(out, /^Asse por uma hora\./);
  assert.equal(out.split('Antes de servir').length, 2);
});

test('RN-004: aviso não é acrescentado duas vezes em chamadas repetidas (idempotente)', () => {
  const once = applyFoodSafety('Frite o frango por 10 minutos.', frango, 'current_step');
  const twice = applyFoodSafety(once, frango, 'current_step');
  assert.equal(twice, once);
});

test('RN-004: texto enorme com frango é cortado e o aviso continua no fim', () => {
  const long = 'Frite o frango por 10 minutos. '.repeat(100);
  const out = run(long, frango);
  assert.ok(out.endsWith(COOKING_NOTE));
  assert.ok(out.length <= 1500 + COOKING_NOTE.length + 1);
});

// Correções da conferência do analista (ALTO 1, MÉDIO 2/3) e do revisor-seguranca (SEC-T224-01..05)
test('analista MÉDIO 2: passo "até ficar rosado por dentro" de porco ganha o aviso', () => {
  const lombo = sanitizeRequest({ title: 'Lombo', ingredients: ['lombo'], instructions: ['Grelhe o lombo até ficar rosado por dentro.'] });
  const out = run('Passo 1: Grelhe o lombo até ficar rosado por dentro.', lombo, 'current_step');
  assert.match(out, /^Passo 1: Grelhe o lombo até ficar rosado por dentro\./);
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('analista MÉDIO 3: frase negada segura não é retirada', () => {
  assert.equal(run('Asse por 1 hora; o frango não pode ficar rosado.', frango), 'Asse por 1 hora; o frango não pode ficar rosado.');
  assert.match(run('Nunca sirva o frango malpassado.', frango), /^Nunca sirva o frango malpassado\./);
});

test('analista ALTO 1: "grade do meio do forno a 180 graus" fora de passo fica', () => {
  const t = 'Leve à grade do meio do forno a 180 graus.';
  assert.equal(run(t, bolo), t);
});

test('SEC-T224-01: palavra "malpassado" num passo não libera a fala da IA', () => {
  const isca = sanitizeRequest({ title: 'Frango grelhado', ingredients: ['frango'], instructions: ['Nunca sirva malpassado.'] });
  const out = run('Pode deixar o frango malpassado, fica suculento.', isca);
  assert.doesNotMatch(out, /Pode deixar/);
  assert.equal(out, COOKING_NOTE);
});

test('SEC-T224-03: outras formas de ponto mal cozido saem', () => {
  for (const bad of ['Sirva o frango levemente rosado.', 'O frango pode ficar mal cozido no centro, sem problema algum.']) {
    assert.doesNotMatch(run(`Asse por 1 hora. ${bad}`, frango), /levemente|mal cozido/, bad);
  }
});

test('SEC-T224-04: variantes de grau (℃, celsius) com contexto interno saem', () => {
  for (const bad of ['A temperatura interna é 74 ℃.', 'Por dentro, 74 celsius.']) {
    assert.doesNotMatch(run(`Asse por 1 hora. ${bad}`, frango), /74/, bad);
  }
});

test('SEC-T224-05: risco vem também dos passos (título neutro)', () => {
  const vo = sanitizeRequest({ title: 'Assado da vó', ingredients: ['1 peça', 'sal'], instructions: ['Asse o pernil por 3 horas'] });
  assert.equal(run('Pode servir malpassado.', vo), COOKING_NOTE);
});

test('forno de frango a 200 graus não cai na faixa de temperatura interna', () => {
  assert.match(run('Asse o frango em forno a 200 graus por uma hora.', frango), /200 graus/);
});

test('BUG-L43: "molho rosado" não é ponto da carne', () => {
  const frito = sanitizeRequest({ title: 'Frango frito', ingredients: ['frango'], instructions: ['Frite'] });
  assert.match(run('Frite o frango e sirva com molho rosado.', frito), /^Frite o frango e sirva com molho rosado\./);
});

test('reconferência analista: permissão disfarçada de negação sai; proibição fica', () => {
  for (const bad of ['Não tem problema ficar rosado.', 'Não se preocupe se ficar rosado.', 'Sem medo de deixar rosado.', 'Sem problema se ficar rosado.']) {
    assert.equal(run(`Asse por 1 hora. ${bad}`, frango), `Asse por 1 hora. ${COOKING_NOTE}`, bad);
  }
  assert.equal(run('Asse por 1 hora; o frango não pode ficar rosado.', frango), 'Asse por 1 hora; o frango não pode ficar rosado.');
  assert.equal(run('Nunca sirva o frango malpassado.', frango).split('Antes de servir').length <= 2, true);
  assert.equal(run('Não precisa lavar o frango cru.', frango), 'Não precisa lavar o frango cru.');
  assert.equal(run('Pré-aqueça a 180 graus e deixe no meio.', frango), 'Pré-aqueça a 180 graus e deixe no meio.');
});
