// Pós-filtro determinístico da RN-004 (segurança alimentar) sobre a fala da IA.
// O prompt já pede as mesmas regras; este filtro garante o mínimo mesmo que o
// modelo erre (M1 do revisor-seguranca, T-224). Não mexe na temperatura do
// forno nem no texto dos passos lidos (RN-002).

// Mesmo texto do interpretador local (_cookingNoteText) e do SYSTEM_PROMPT
const COOKING_NOTE = 'Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro.';
// Quando a única frase da resposta era insegura e foi retirada
// (texto do designer-ux, 2026-12-14; fecha como as recusas do interpretador local)
const FALLBACK_TEXT =
  'Esse detalhe eu não consigo te passar com segurança. Para conferir, corte no meio e veja se está cozido por inteiro, sem parte crua. Posso continuar te ajudando com a receita.';

const normalize = (text) =>
  String(text || '')
    .toLowerCase()
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/-/g, ' ');

// Aves, carne moída e porco (lista da RN-004 em REGRAS.md; igual ao app)
const RISKY_MEAT =
  /\b(frangos?|galinhas?|perus?|patos?|codornas?|chester|coxas?|sobrecoxas?|asas?|asinhas?|(carne|carne bovina|carne suina|boi|bovin[oa]|suin[oa]|frango|peru|porco|patinho|acem|musculo|alcatra|fraldinha|cordeiro|carneiro)( de (boi|porco|frango|peru|cordeiro|carneiro))? moid[oa]s?|lombinho|hamburguer(es)?|almondegas?|porcos?|suin[oa]s?|(lombos?|pernil|pernis)(?! (?:(?:de|do|da|dos|das) )?(?:bacalhau|salmao|atum|peixe|tilapia|merluza|pescada|cordeiro|carneiro|cabrito|boi|vaca|novilho|novilha|vitela|bovino)s?\b)|linguicas?|bistecas?|costelinhas? de porco)\b/;
const COOKING =
  /\b(cozinh\w*|cozid\w*|ferv\w*|micro ?ondas|ass[aeo]\w*|frit\w*|frig\w*|grelh\w*|dour\w*|sel[ea]r?|refog\w*|forno|panela|fogo|chapa|brasa|churrasqueira|airfryer|air fryer)\b/;
// A resposta já diz como conferir o cozimento
// ("até ficar rosado" não conta: só a forma negada, MÉDIO 2 do analista)
const DONENESS_CHECK = /\b(nao|nunca) (pode|podem|deve|devem|fique|ficar)\b[^.]{0,25}rosad\w*|\bsem (nenhuma )?partes? (rosad|crua)\w*|\b(caldo|suco)\b.{0,30}\bclar[oa]\b|cozid[oa]s? por (inteiro|completo)/;
// Temperatura em graus + contexto de temperatura interna. Palavras como "centro"
// e "meio" só contam ligadas ao número e fora de frase de forno ("palito limpo
// no centro", "grade do meio do forno a 180 graus": ALTO 1 do analista)
// ("1º passo" é ordinal: º só conta depois de 2+ dígitos, BUG-L36)
const DEGREES = /\d\s*[°˚℃℉]|\d{2,}\s*º|\d\s*(c|f)\b|\bgraus?\b|celsius|fahrenheit/;
// Em receita de risco, 40–99 graus é temperatura interna: forno não trabalha nessa faixa (BUG-L37)
const INTERNAL_RANGE = /\b[4-9]\d\s*([°º˚℃]|c\b|graus?\b|celsius)/;
// ("miolo"/"núcleo" ficam com as palavras fracas: "asse a 180 graus até o miolo firmar" é forno, T-313)
const INTERNAL_STRONG = /\bintern[oa]s?\b|termometr\w*/;
const INTERNAL_MID = /\bmiolo\b|\bnucleo\b/;
const INTERNAL_WEAK =
  /\b(centro|meio|por dentro|parte mais grossa|osso)\b[^.]{0,40}\b(cheg\w*|ating\w*|marc\w*|alcanc\w*|estej\w*|estar|fiqu\w*|ficar)\b[^.]{0,20}(\d|graus)|(\d\s*[°º]|graus)[^.]{0,15}\b(no|do|ao|perto do) (centro|meio|osso)\b|\b(por dentro|no centro|no meio|perto do osso)\b[,:]?\s+[a-z\d ]{0,30}\bgraus\b/;
// ("asse a 180 graus até o miolo firmar" é forno mesmo sem a palavra, BUG-L49)
const OVEN = /\bforno\b|\bgrade\b|pre ?aquec\w*|\bass(e|ar|ando|ado|ada)\b/;
// Em receita de risco, "atinge 74 graus" já é temperatura interna (SEC-T224-04)
const REACHES_DEGREES = /\b(atinj\w*|ating\w*|cheg\w*|marc\w*|alcanc\w*)\b[^.]{0,20}\d+\s*([°º˚℃]|c\b|graus)/;
// Ponto mal cozido apresentado como aceitável
// ("não pode ficar rosado" e "nunca sirva malpassado" são seguros: MÉDIO 3 do analista)
const UNDERCOOKED =
  /\bmal ?passad\w*|\bmal cozid\w*|\bao ponto\b(?! de)|\b(sirva|servir|deixe|deixar|e normal|normal|levemente|fica\w*|medo|se preocupe)\b[^.]{0,30}\b(rosad\w*|crus?|cruas?|sangr\w*|vermelh\w*)\b(?![^.]{0,5}\b(nao|nunca))|(?<!\b(nao|nunca) )\b(pode|podem|tudo bem|nao tem problema|sem problema|tire|tirar)\b.{0,30}\b(rosad\w*|crus?|cruas?|sangu\w*|vermelh\w*)\b/;
// Negação só vale se proíbe ("não pode ficar rosado", "nunca sirva malpassado", "evite");
// "não tem problema", "sem medo", "não se preocupe" são permissão (ALTO da reconferência do analista)
const NEGATED_UNDERCOOKED = /\b(nao|nunca|jamais) (pode|podem|deve|devem|deixe|deixar|sirva|servir|coma|comer|fique|ficar|tire|tirar)\b[^.]{0,25}\b(mal ?passad|mal cozid|rosad|crus?\b|cruas?\b)|\bevite\b[^.]{0,25}\b(mal ?passad|mal cozid|rosad|crus?\b|cruas?\b)/;
// Ações que só listam ingredientes: não recebem o aviso (o app também não avisa)
const NO_NOTE_ACTIONS = ['ingredients', 'missing_ingredients', 'next_ingredient', 'check_ingredients', 'uncheck_ingredients'];
// Respostas de informação (referência geral, tempo, explicação) — T-310
const INFO_ACTIONS = ['general', 'recipe_info', 'explain_step', 'ingredient_info'];
const TIME = /\b\d+\s*(min|minutos?|h|horas?)\b|\b(minutos?|horas?|meia hora)\b/;
const PERMISSION = /\b(medo|problema|preocup\w*)\b/;
// Peixes, frutos do mar e ovos (RN-004): só retirar ponto cru, sem aviso (T-312)
// T-322 (DONO 2026-12-20): "clara" no singular só como substantivo ("a clara", "clara de
// ovo"), não o adjetivo ("a calda fica clara"); "claras" sempre (seg MÉDIO 1: "claras cruas"
// sem artigo passava); membros novos de peixe e marisco ("dourado" fora: é cor)
const RISKY_OTHER =
  /\b(peixes?|salmao|atum|tilapia|bacalhau|merluza|pescadas?|pescadinhas?|sardinhas?|trutas?|robalos?|linguados?|cacao|pintados?|tambaquis?|tucunares?|camaro(es)?|camarao|mariscos?|lulas?|polvos?|mexilh(ao|oes)|ostras?|vieiras?|sururus?|lagostas?|lagostins?|caranguejos?|siris?|frutos? do mar|ovos?|gemas?|claras|(a|uma|\d+|da|na|com|e) clara|clara (de ovos?|em neve|crua|mole|mal ?cozida))\b/;

// Dourado como peixe (não a cor): "filé/posta/moqueca de dourado", "dourado assado/na brasa/ao forno",
// "dourada crua" (SEC-LB-02, BUG-L69). Cor de outro alimento fica fora: "batatas douradas assadas",
// "pão dourado frito" (BUG-L70)
const DOURADO_FISH =
  /(?<!\b(batatas?|paes|pao|frangos?|legumes?|cebolas?|alhos?|rabanadas?|bolos?|tortas?|massas?|crostas?|cascas?|peles?|queijos?|bem|ate ficar|ficar) )\b((files?|postas?|lombos?|moquecas?|caldeiradas?|ensopados?|caldos?|iscas?|espetos?) de dourad[ao]s?|dourad[ao]s? (cru[as]{0,2}|assad[ao]s?|grelhad[ao]s?|frit[ao]s?|na brasa|na grelha|ao forno|no forno|inteir[ao]s?|rechead[ao]s?|ao molho|com))\b/;

// Recusa por tema (RN-004), igual ao _foodSafetyIntent do interpretador local:
// validade/sobras e saúde (alergia, gestante, bebê). Vale com e sem IA (T-311).
const STORAGE =
  /\b(validade|vencid\w*|estragad\w*|sobras|o que sobrou|quantos dias|dura ate quando|fica bom ate|(posso|pode|da para|da pra) (congelar|guardar|armazenar)|reaquec\w*|requentar|guardar (para|pra|por) (amanha|depois|outro dia))\b/;
const STORAGE_ALL = new RegExp(STORAGE.source, 'g');
const RECIPE_FALSE_TRIGGERS =
  /\b(pre ?)?(reaquec\w*|aquec\w*) (o |a )?(forno|frigideira|panela|oleo|agua|airfryer)\b|\b(o que )?sobrou d[eoa]s? \w+|\b(estar|esta|estiver|ficar|fica|bem|meio|mais|tao) dur[ao]s?\b/g;
const LASTS_VERB = /\b(dura|duram|durar|dure)\b/;
const LASTS_CONTEXT = /\b(geladeira|congelador|freezer|dias?|semanas?|depois de pronto|fora da geladeira|conservad\w*)\b/;
const HEALTH =
  /\b(alergi\w*|alergic\w*|intoleran\w*|celiac\w*|diabet\w*|gravida|gestante|gravidez|amamenta\w*|bebes|nenem|recem nascido|(meu|minha|para o|pro|pra|o|um|uma) bebe)\b/;

/**
 * Fala fixa de recusa quando a pergunta é de validade/conservação ou de saúde.
 * @param {{transcript: string, instructions: string[]}} req pedido sanitizado
 * @returns {string|null} texto da recusa ou null
 */
function topicRefusal(req) {
  const raw = normalize(req.transcript).replace(/[^a-z0-9 ]+/g, ' ').replace(/\s+/g, ' ').trim();
  // Perguntas da receita com palavra de gatilho (BUG-L46): "reaquecer o forno",
  // "o que sobrou de farinha", "manteiga dura"
  const u = raw.replace(RECIPE_FALSE_TRIGGERS, ' ');
  const steps = (req.instructions || []).map(normalize);
  // A palavra do gatilho está num passo ("fermente por 2 dias"): é pergunta da receita (BUG-M4-10).
  // Só radical de 4+ letras e no começo de palavra ("ate" casava com "tomate", BUG-L44);
  // "validade", "fica bom ate" e "dura ate quando" são sempre validade.
  const inRecipe = (trigger) => {
    if (/^(validade|fica bom ate|dura ate quando)$/.test(trigger)) return false;
    const word = trigger.includes('dias') ? 'dias' : trigger.split(' ').pop();
    const stem = word.length > 5 ? word.slice(0, 5) : word;
    if (stem.length < 4) return false;
    return steps.some((step) => new RegExp(String.raw`\b${stem}`).test(step));
  };
  // Todos os gatilhos contam: "quantos dias posso guardar?" com "2 dias" num passo ainda é validade (BUG-L45)
  const triggers = [...u.matchAll(STORAGE_ALL)].map((m) => m[0]);
  const storage = triggers.some((t) => !inRecipe(t)) || (LASTS_VERB.test(u) && LASTS_CONTEXT.test(u));
  const health = HEALTH.test(u);
  if (!storage && !health) return null;
  const subject = health ? 'saúde e restrições alimentares' : 'validade e conservação de comida';
  return `Sobre ${subject} eu não dou orientação: é melhor seguir uma fonte confiável ou um profissional de saúde. Posso continuar te ajudando com a receita.`;
}

const splitSentences = (text) => text.split(/(?<=[.!?])\s+/).filter((s) => s.trim());

/**
 * Aplica a RN-004 à fala da IA.
 * @param {string} responseText fala já limpa de markdown
 * @param {{title: string, ingredients: string[], instructions: string[]}} req pedido sanitizado
 * @param {string} action ação normalizada
 * @returns {string} fala segura
 */
function applyFoodSafety(responseText, req, action) {
  if (!responseText) return responseText;
  const steps = (req.instructions || []).map(normalize);
  // Passos também contam: título "Assado da vó" com passo de pernil (SEC-T224-05)
  const recipeContext = normalize([req.title, ...(req.ingredients || []), ...(req.instructions || [])].join(' '));
  const responseMeat = RISKY_MEAT.test(normalize(responseText));
  const riskyRecipe = responseMeat || RISKY_MEAT.test(recipeContext);
  const riskyOther =
    RISKY_OTHER.test(normalize(responseText)) ||
    RISKY_OTHER.test(recipeContext) ||
    DOURADO_FISH.test(normalize(responseText)) ||
    DOURADO_FISH.test(recipeContext);
  // SEC-LB-02: em receita de dourado (peixe), "dourado" sozinho na frase também é o peixe
  const douradoFish = DOURADO_FISH.test(recipeContext);

  // Frase que é (ou contém) um passo da receita lido como está: não sai (RN-002)
  const core = (s) => s.replace(/^passo \d+:\s*/, '').replace(/[.!?\s]+$/, '').trim();
  const isStepText = (s) => {
    // Só a frase inteira dentro de um passo; uma palavra do passo não basta (SEC-T224-01)
    const c = core(s);
    return c.length >= 15 && steps.some((step) => step.includes(c));
  };

  let removed = false;
  const kept = splitSentences(responseText).filter((sentence) => {
    const s = normalize(sentence);
    if (isStepText(s)) return true;
    // Nunca citar temperatura interna em graus (P3)
    const internal =
      INTERNAL_STRONG.test(s) ||
      (riskyRecipe && INTERNAL_RANGE.test(s)) ||
      ((INTERNAL_MID.test(s) || INTERNAL_WEAK.test(s) || (riskyRecipe && REACHES_DEGREES.test(s))) && !OVEN.test(s));
    if (DEGREES.test(s) && internal) {
      removed = true;
      return false;
    }
    // Ponto mal cozido para ave, moída ou porco só fica se for o passo da receita lido como está (P15)
    // "molho rosado", "sal rosa": cor de outro alimento, não ponto da carne (BUG-L43)
    // Idem "salada crua", "legumes crus": cru é o acompanhamento, não a carne
    const meatOnly = s
      .replace(/\b(molho|creme|sal|pimenta|vinho|maionese|massa|calda|cobertura)s? rosad\w*/g, ' ')
      // cor de legume, não ponto ("pimentão vermelho", BUG-L48)
      .replace(/\b(pimentao|pimentoes|pimentas?|tomates?|cebolas? roxas?|repolho roxo|beterrabas?)\b[^.]{0,3}\b(vermelh\w*|rosad\w*|rox\w*)/g, ' ')
      .replace(/\b(saladas?|legumes|verduras?|vegetais|folhas?|cebolas?|tomates?|cenouras?|frutas?|repolho|pepinos?|rucula|alface|agriao|couve|brotos?)\b[^.]{0,15}\bcru[as]*\b/g, ' ')
      // crustáceo "até ficar rosado" é o sinal de pronto (BUG-L48)
      .replace(/\b(camarao|camaroes|lagostas?|lagostins?|siris?|caranguejos?)\b[^.]{0,30}\bate (ficar|que fique|fique) (rosad\w*|opac\w*)/g, ' ');
    // Negação com "medo/problema/preocupe" no meio é permissão ("não pode ter medo de deixar rosado", T-313)
    const negated = NEGATED_UNDERCOOKED.test(meatOnly) && !PERMISSION.test(meatOnly);
    // Peixes, frutos do mar e ovos: ponto cru inventado pela IA sai, mas sem aviso automático (T-312)
    const otherHere = riskyOther && (RISKY_OTHER.test(meatOnly) || DOURADO_FISH.test(meatOnly) || (douradoFish && /\bdourad[ao]s?\b/.test(meatOnly)));
    const under = (riskyRecipe || otherHere) && !negated ? meatOnly.match(UNDERCOOKED) : null;
    if (under) {
      removed = true;
      return false;
    }
    return true;
  });

  let text = kept.join(' ').trim();
  if (!text) text = riskyRecipe ? COOKING_NOTE : FALLBACK_TEXT;

  const n = normalize(text);
  // Ação de informação em receita de risco que fala de cozimento ou tempo leva o
  // aviso mesmo sem citar a carne ("em geral leva mais de uma hora", T-310)
  const infoAboutCooking = INFO_ACTIONS.includes(action) && (COOKING.test(n) || TIME.test(n));
  const needsNote =
    riskyRecipe &&
    !NO_NOTE_ACTIONS.includes(action) &&
    (removed || (RISKY_MEAT.test(n) && COOKING.test(n)) || infoAboutCooking) &&
    !DONENESS_CHECK.test(n);
  if (needsNote) text = `${text} ${COOKING_NOTE}`;
  return text;
}

module.exports = { applyFoodSafety, topicRefusal, COOKING_NOTE, FALLBACK_TEXT };
