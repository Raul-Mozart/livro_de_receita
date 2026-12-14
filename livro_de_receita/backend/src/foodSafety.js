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
  /\b(frangos?|galinhas?|perus?|patos?|codornas?|chester|coxas?|sobrecoxas?|asas?|asinhas?|(carne|carne bovina|carne suina|frango|peru|porco|patinho|acem|musculo|alcatra|fraldinha) moid[oa]s?|lombinho|hamburguer(es)?|almondegas?|porcos?|suin[oa]s?|lombo|pernil|linguicas?|bistecas?|costelinhas? de porco)\b/;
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
const INTERNAL_STRONG = /\bintern[oa]s?\b|termometr\w*|\bmiolo\b|\bnucleo\b/;
const INTERNAL_WEAK =
  /\b(centro|meio|por dentro|parte mais grossa|osso)\b[^.]{0,40}\b(cheg\w*|ating\w*|marc\w*|alcanc\w*|estej\w*|estar|fiqu\w*|ficar)\b[^.]{0,20}(\d|graus)|(\d\s*[°º]|graus)[^.]{0,15}\b(no|do|ao|perto do) (centro|meio|osso)\b|\b(por dentro|no centro|no meio|perto do osso)\b[,:]?\s+[a-z\d ]{0,30}\bgraus\b/;
const OVEN = /\bforno\b|\bgrade\b|pre ?aquec\w*/;
// Em receita de risco, "atinge 74 graus" já é temperatura interna (SEC-T224-04)
const REACHES_DEGREES = /\b(atinj\w*|ating\w*|cheg\w*|marc\w*|alcanc\w*)\b[^.]{0,20}\d+\s*([°º˚℃]|c\b|graus)/;
// Ponto mal cozido apresentado como aceitável
// ("não pode ficar rosado" e "nunca sirva malpassado" são seguros: MÉDIO 3 do analista)
const UNDERCOOKED =
  /\bmal ?passad\w*|\bmal cozid\w*|\bao ponto\b|\b(sirva|servir|deixe|deixar|e normal|normal|levemente|fica\w*|medo|se preocupe)\b[^.]{0,30}\b(rosad\w*|crus?|cruas?|sangr\w*|vermelh\w*)\b(?![^.]{0,5}\b(nao|nunca))|(?<!\b(nao|nunca) )\b(pode|podem|tudo bem|nao tem problema|sem problema|tire|tirar)\b.{0,30}\b(rosad\w*|crus?|cruas?|sangu\w*|vermelh\w*)\b/;
// Negação só vale se proíbe ("não pode ficar rosado", "nunca sirva malpassado", "evite");
// "não tem problema", "sem medo", "não se preocupe" são permissão (ALTO da reconferência do analista)
const NEGATED_UNDERCOOKED = /\b(nao|nunca|jamais) (pode|podem|deve|devem|deixe|deixar|sirva|servir|coma|comer|fique|ficar|tire|tirar)\b[^.]{0,25}\b(mal ?passad|mal cozid|rosad|crus?\b|cruas?\b)|\bevite\b[^.]{0,25}\b(mal ?passad|mal cozid|rosad|crus?\b|cruas?\b)/;
// Ações que só listam ingredientes: não recebem o aviso (o app também não avisa)
const NO_NOTE_ACTIONS = ['ingredients', 'missing_ingredients', 'next_ingredient', 'check_ingredients', 'uncheck_ingredients'];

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
      ((INTERNAL_WEAK.test(s) || (riskyRecipe && REACHES_DEGREES.test(s))) && !OVEN.test(s));
    if (DEGREES.test(s) && internal) {
      removed = true;
      return false;
    }
    // Ponto mal cozido para ave, moída ou porco só fica se for o passo da receita lido como está (P15)
    // "molho rosado", "sal rosa": cor de outro alimento, não ponto da carne (BUG-L43)
    const meatOnly = s.replace(/\b(molho|creme|sal|pimenta|vinho|maionese|massa|calda|cobertura)s? rosad\w*/g, ' ');
    const under = riskyRecipe && !NEGATED_UNDERCOOKED.test(meatOnly) ? meatOnly.match(UNDERCOOKED) : null;
    if (under) {
      removed = true;
      return false;
    }
    return true;
  });

  let text = kept.join(' ').trim();
  if (!text) text = riskyRecipe ? COOKING_NOTE : FALLBACK_TEXT;

  const n = normalize(text);
  const needsNote =
    riskyRecipe &&
    !NO_NOTE_ACTIONS.includes(action) &&
    (removed || (RISKY_MEAT.test(n) && COOKING.test(n))) &&
    !DONENESS_CHECK.test(n);
  if (needsNote) text = `${text} ${COOKING_NOTE}`;
  return text;
}

module.exports = { applyFoodSafety, COOKING_NOTE, FALLBACK_TEXT };
