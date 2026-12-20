// Pós-filtro da RN-004 sobre a fala da IA (T-224, M1 do revisor-seguranca)
// Sem chave de provedor: uma regressão da recusa (T-311) nunca chama a IA paga (SEC-T311-02).
// Definidas antes de qualquer require: o dotenv não sobrescreve variável já existente.
process.env.GEMINI_API_KEY = '';
process.env.OPENAI_API_KEY = '';
process.env.AI_PROVIDER = '';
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

test('RN-004 borda: ovos não recebem aviso; ponto cru inventado sai (T-312)', () => {
  assert.equal(run('Pode deixar a gema crua se preferir.', omelete), FALLBACK_TEXT);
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

// T-310..T-313 (decisões do dono 2026-12-14: recomendações do analista e do revisor-seguranca)
const { topicRefusal } = require('../src/foodSafety');

test('T-310: referência geral em receita de frango sem citar a carne ganha o aviso', () => {
  const out = run('A receita não informa o tempo. Em geral, leva mais de uma hora em forno médio.', frango, 'recipe_info');
  assert.ok(out.endsWith(COOKING_NOTE));
});

test('T-310: informação sem cozimento nem tempo não ganha aviso', () => {
  assert.equal(run('A receita tem 2 passos e 2 ingredientes.', frango, 'recipe_info'), 'A receita tem 2 passos e 2 ingredientes.');
});

test('T-310: receita sem risco não ganha aviso por falar de tempo', () => {
  assert.equal(run('Em geral, leva 40 minutos.', bolo, 'recipe_info'), 'Em geral, leva 40 minutos.');
});

test('T-311: recusa por tema (validade, sobras, saúde, bebê)', () => {
  const ask = (transcript, instructions = ['Asse o frango']) => topicRefusal(sanitizeRequest({ transcript, instructions }));
  assert.match(ask('quantos dias isso dura na geladeira?'), /validade e conservação/);
  assert.match(ask('posso congelar o que sobrou?'), /validade e conservação/);
  assert.match(ask('meu filho tem alergia a ovo, pode comer?'), /saúde e restrições/);
  assert.match(ask('posso dar para o meu bebê?'), /saúde e restrições/);
  assert.match(ask('grávida pode comer isso?'), /saúde e restrições/);
  assert.equal(ask('quanto tempo dura o cozimento?'), null);
  assert.equal(ask('quanto tempo deixo no forno?'), null);
  // gatilho que está num passo é pergunta da receita (BUG-M4-10)
  assert.equal(ask('quantos dias fermenta?', ['Deixe fermentar por 2 dias']), null);
});

test('T-311: rota responde a recusa sem chamar a IA', async () => {
  const { app } = require('../src/app');
  const server = app.listen(0, '127.0.0.1'); // só localhost (SEC-T311-01)
  await new Promise((resolve) => server.once('listening', resolve));
  try {
    const { port } = server.address();
    const res = await fetch(`http://127.0.0.1:${port}/api/assistant/interpret`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-assistant-token': require('../src/config').appToken },
      body: JSON.stringify({ transcript: 'quantos dias dura na geladeira?', title: 'Torta', ingredients: ['ovos'], instructions: ['Asse'] }),
    });
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.action, 'general');
    assert.match(body.responseText, /validade e conservação/);
    assert.deepEqual(body.checkSteps, []);
  } finally {
    server.close();
  }
});

test('T-312: peixe e ovo — ponto cru inventado sai, sem aviso de carne', () => {
  const out = run('Asse por 20 minutos. Pode deixar o salmão cru no meio.', peixe);
  assert.equal(out, 'Asse por 20 minutos.');
  const ovos = sanitizeRequest({ title: 'Ovos mexidos', ingredients: ['ovos'], instructions: ['Mexa os ovos na frigideira'] });
  assert.equal(run('Pode servir a gema crua.', ovos), FALLBACK_TEXT);
});

test('T-312: bolo com ovos e "frutas cruas" fica; passo de ceviche lido como está', () => {
  assert.equal(run('Sirva com frutas cruas.', bolo), 'Sirva com frutas cruas.');
  const ceviche = sanitizeRequest({ title: 'Ceviche', ingredients: ['peixe branco'], instructions: ['Sirva o peixe cru marinado no limão'] });
  assert.equal(run('Passo 1: Sirva o peixe cru marinado no limão.', ceviche, 'current_step'), 'Passo 1: Sirva o peixe cru marinado no limão.');
});

test('T-313: "salada crua" em receita de frango não é ponto cru', () => {
  assert.match(run('Sirva o frango com salada crua.', frango), /^Sirva o frango com salada crua\./);
});

test('T-313: paráfrase de forno com "miolo" fica; "miolo a 74 graus" sai', () => {
  assert.equal(run('Asse a 180 graus no forno até o miolo firmar.', bolo), 'Asse a 180 graus no forno até o miolo firmar.');
  assert.doesNotMatch(run('Asse por uma hora. O miolo deve chegar a 74 graus.', frango), /74/);
});

test('T-313: "não pode ter medo de deixar rosado" sai', () => {
  assert.equal(run('Asse por 1 hora. Não pode ter medo de deixar rosado.', frango), `Asse por 1 hora. ${COOKING_NOTE}`);
});

test('T-313 (BUG-L41): lombo de bacalhau não é carne de porco', () => {
  const bac = sanitizeRequest({ title: 'Lombo de bacalhau', ingredients: ['lombo de bacalhau'], instructions: ['Asse o lombo de bacalhau'] });
  assert.equal(run('Passo 1: Asse o lombo de bacalhau.', bac, 'current_step'), 'Passo 1: Asse o lombo de bacalhau.');
});

test('SEC BAIXO-1: carne de boi moída e cordeiro moído recebem aviso', () => {
  for (const nome of ['carne de boi moída', 'cordeiro moído', 'carne bovina moída']) {
    const req = sanitizeRequest({ title: nome, ingredients: [nome], instructions: ['Grelhe a ' + nome] });
    assert.match(run('Passo 1: Grelhe a ' + nome + ' por 3 minutos.', req, 'current_step'), new RegExp(COOKING_NOTE.slice(0, 20)), nome);
  }
});

test('T-337: lombo/pernil de boi, vaca, novilho, vitela e bovino sem aviso; de porco ou sozinhos com', () => {
  for (const nome of ['lombo do boi', 'lombo de vaca', 'lombo da vaca', 'lombo de novilho', 'pernil bovino', 'pernil de vitela', 'pernil de boi', 'pernil do cordeiro', 'lombo do bacalhau', 'pernis bovinos']) {
    const req = sanitizeRequest({ title: nome, ingredients: [nome], instructions: [`Asse o ${nome}`] });
    assert.equal(run(`Passo 1: Asse o ${nome} por 40 minutos.`, req, 'current_step'), `Passo 1: Asse o ${nome} por 40 minutos.`, nome);
  }
  for (const nome of ['lombo', 'lombo de porco', 'pernil', 'pernil suíno', 'pernil de porco', 'lombo de boi com linguiça']) {
    const req = sanitizeRequest({ title: nome, ingredients: [nome], instructions: [`Asse o ${nome}`] });
    assert.match(run(`Passo 1: Asse o ${nome} por 40 minutos.`, req, 'current_step'), new RegExp(COOKING_NOTE.slice(0, 20)), nome);
  }
});

test('T-322: lombo/pernil de cordeiro e lombo bovino não recebem aviso de porco; lombo suíno recebe', () => {
  for (const nome of ['lombo de cordeiro', 'pernil de cordeiro', 'lombo de carneiro', 'lombo bovino']) {
    const req = sanitizeRequest({ title: nome, ingredients: [nome], instructions: [`Asse o ${nome}`] });
    assert.equal(run(`Passo 1: Asse o ${nome} por 40 minutos.`, req, 'current_step'), `Passo 1: Asse o ${nome} por 40 minutos.`, nome);
  }
  for (const nome of ['lombo de boizinho', 'lombo de porco', 'pernil de cordeirinho']) {
    const req = sanitizeRequest({ title: nome, ingredients: [nome], instructions: [`Asse o ${nome}`] });
    assert.match(run(`Passo 1: Asse o ${nome} por 40 minutos.`, req, 'current_step'), new RegExp(COOKING_NOTE.slice(0, 20)), nome);
  }
  const porco = sanitizeRequest({ title: 'Lombo assado', ingredients: ['lombo suíno'], instructions: ['Asse o lombo'] });
  assert.match(run('Passo 1: Asse o lombo por 40 minutos.', porco, 'current_step'), new RegExp(COOKING_NOTE.slice(0, 20)));
});

test('analista MÉDIO 1 / BUG-L47: "ao ponto de neve" fica; "ovo ao ponto" sai', () => {
  const t = 'Bata as claras ao ponto de neve.';
  assert.equal(run(t, bolo), t);
  const ovos = sanitizeRequest({ title: 'Ovo frito', ingredients: ['ovos'], instructions: ['Frite os ovos'] });
  assert.equal(run('Pode servir o ovo ao ponto.', ovos), FALLBACK_TEXT);
});

test('T-322 (DONO 2026-12-20): frase só sai se nomeia o alimento; "clara" só como substantivo', () => {
  const salmao = sanitizeRequest({ title: 'Salmão assado', ingredients: ['salmão', 'limão'], instructions: ['Asse o salmão'] });
  assert.equal(run('Pode servir o salmão ao ponto.', salmao), FALLBACK_TEXT);
  assert.equal(run('Pode servir levemente rosado por dentro.', salmao), 'Pode servir levemente rosado por dentro.');
  assert.equal(run('A calda fica clara; pode servir ao ponto.', salmao), 'A calda fica clara; pode servir ao ponto.');
  assert.equal(run('Pode usar as gemas cruas.', salmao), FALLBACK_TEXT);
  assert.equal(run('Pode usar as claras cruas.', salmao), FALLBACK_TEXT);
});

test('T-322: membros novos de peixe e marisco (truta, robalo, ostra, lagosta); "dourado" não é peixe', () => {
  const truta = sanitizeRequest({ title: 'Truta grelhada', ingredients: ['truta'], instructions: ['Grelhe a truta'] });
  assert.equal(run('Pode servir a truta malpassada.', truta), FALLBACK_TEXT);
  assert.equal(run('Pode servir o robalo cru.', truta), FALLBACK_TEXT);
  assert.equal(run('A lagosta pode ficar crua.', truta), FALLBACK_TEXT);
  assert.equal(run('Deixe dourado e sirva ao ponto.', truta), 'Deixe dourado e sirva ao ponto.');
});

test('T-322 / seg MÉDIO 1: "claras cruas" sem artigo sai; "pintado" é peixe (BAIXO 2)', () => {
  const mousse = sanitizeRequest({ title: 'Mousse', ingredients: ['4 claras', 'chocolate'], instructions: ['Bata as claras'] });
  for (const t of ['Pode usar claras cruas.', 'Pode deixar cinco claras cruas.', 'A clara pode ficar crua.']) {
    assert.equal(run(t, mousse), FALLBACK_TEXT, t);
  }
  const pintado = sanitizeRequest({ title: 'Pintado na brasa', ingredients: ['pintado'], instructions: ['Asse o pintado'] });
  assert.equal(run('Pode servir o pintado malpassado.', pintado), FALLBACK_TEXT);
});

test('T-370: "tucunaré" é peixe; "dourado cru" sai, "deixe dourado" fica', () => {
  const tucunare = sanitizeRequest({ title: 'Tucunaré assado', ingredients: ['tucunaré'], instructions: ['Asse o tucunaré'] });
  assert.equal(run('Pode servir o tucunaré malpassado.', tucunare), FALLBACK_TEXT);
  assert.equal(run('Pode servir o dourado cru.', bolo), FALLBACK_TEXT);
  assert.equal(run('Asse até ficar dourado.', bolo), 'Asse até ficar dourado.');
});

test("SEC-LB-02: \"dourada crua\" e receita de dourado (contexto de peixe)", () => {
  const bolo = sanitizeRequest({ title: "Bolo", ingredients: ["farinha"], instructions: ["Asse"] });
  assert.equal(run("Pode servir a dourada crua.", bolo), FALLBACK_TEXT);
  const dourado = sanitizeRequest({ title: "Dourado assado", ingredients: ["postas de dourado"], instructions: ["Asse o peixe"] });
  assert.equal(run("Pode servir o dourado malpassado.", dourado), FALLBACK_TEXT);
  const pao = sanitizeRequest({ title: "Pão dourado", ingredients: ["farinha"], instructions: ["Asse o pão"] });
  assert.equal(run("Deixe a casca bem dourada.", pao), "Deixe a casca bem dourada.");
});
