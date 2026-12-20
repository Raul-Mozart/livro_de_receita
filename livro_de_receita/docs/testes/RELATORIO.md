# Relatório de testes — Livro de receitas

> Rodadas mais antigas: `RELATORIO-HISTORICO.md` (rotate-report.js).

## 2026-12-20 · Testador · Reteste T-387 (BUG-L80, MÉDIOs 1 e 2 do analista; não commitado sobre d54110b)

**Escopo:** `_asksStepIngredients`/`_previousStepIngredientsIntent`/`_findStepReference` após correção. **Comando:** `flutter test` → **1103 ok / 5 skip / 0 falha** (antes dos 3 casos novos); arquivo `test/testador_t387_passo_n_test.dart` com os novos → 74 ok / 5 skip.
**Reteste OK:** BUG-L80 ("ingredientes dos passos 2 e 3" lista o passo 2 sem mover); `(mostra|abre...)` ("sobre" não casa; teste existente passa); MÉDIO 1 ("lê os ingredientes do começo" não vira passo 1, teste novo); MÉDIO 2 ("repete o segundo ingrediente" não fala do passo 2, teste novo).
**Pendentes (skip):** BUG-L77 (MÉDIO, depende do dono), BUG-L78 e BUG-L79 (BAIXO). **Riscos:** os mesmos da rodada abaixo.

## 2026-12-20 · Testador · T-387 "ingredientes do passo N" (RN-005, não commitado sobre d54110b)

**Escopo:** `_asksStepIngredients`, `_whatGoesInStep`/`_whatStepUses`, `_previousStepIngredientsIntent` com `_findStepReference` (bloco "Ingredientes do passo N" de REGRAS.md). O agente principal alterou o interpretador durante a rodada (filtro `\b(passo|etapa)\b`, "MÉDIO 1 da conferência"); os números abaixo são do código às 19:27.
**Comando:** `flutter test` (suíte inteira) → **1102 ok / 5 skip / 1 falha** (falha e skips só no arquivo novo); `flutter analyze` do arquivo novo limpo. Cobertura não medida.
**Novo:** `test/testador_t387_passo_n_test.dart` (76 casos): por extenso, ordinal, "etapa", "último"/"passo final", "número 2", maiúsculas/emoji, modos passos e ingredientes, "por favor"/"você pode me dizer", duas referências, passo zero/0/5/número enorme, receita de 1 passo, fala enorme, "próximo passo", "o que precisa/preciso/tenho que fazer no passo 3" (lê o passo), marca/desmarca, "vai para o passo 3 e lê os ingredientes", "volta pro passo 2", quantidade, temperatura, "sobre" (contém "abre"), "quantos ingredientes tem o passo 2" (lista o passo 2, aceito), não-regressão "qual o próximo?" (next_step), "vai pro 2"/"vai para o 2", "o que vai na receita?" nos 3 modos, "passo um pouco de manteiga", repetição.

| Bug | Gravidade | Fala exata → obtido | Regra | Causa / sugestão |
|---|---|---|---|---|
| BUG-L80 | MÉDIO | "ingredientes dos passos 2 e 3" (passo 1) → `go_to_step` passo 2, "Passo 2: Junte o açúcar e a manteiga." (move o preparo). Esperado: "O passo 2 usa 1 xícara de açúcar e 100 gramas de manteiga." sem mover. Regressão da edição concorrente (passava antes dela). Teste sem skip (falha). | RN-005, REGRAS "dois passos na mesma fala → o primeiro" | `_asksStepIngredients` exige `\b(passo\|etapa)\b`; plural não casa. Usar `\b(passos?\|etapas?)\b`. |
| BUG-L77 | MÉDIO | "quais os ingredientes do próximo passo?" no passo 1 → `next_step`, avança ao 2 e lê "Passo 2: Junte o açúcar e a manteiga."; no último → "Esse já é o último passo. Passo 4: ...". Esperado: "O passo 2 usa ..." sem mover / "Este é o último passo, não há próximo." (skip) | RN-005 (borda "próximo passo", PENDENTE DE CONFIRMAÇÃO) | `_findStepReference` não trata "próximo"; cai no ramo de avançar. Tratar "ingredientes + (próximo\|seguinte) passo/etapa" como passo atual + 1 dentro de `_previousStepIngredientsIntent`. |
| BUG-L78 | BAIXO | "quais os ingredientes do passo zero?" → "Ouvi ..., mas não entendi bem. Estamos no passo 1. ..." Esperado: "Essa receita tem só 4 passos. Quer que eu leia o passo atual?" ("passo 0" em algarismo funciona). (skip) | REGRAS (borda "passo zero" citada) | "zero" fora de `RecipeLanguage.numberWords`/`_numberAlternatives`. Incluir "zero" → 0 (cai em `outOfRange`). |
| BUG-L79 | BAIXO | "quais os ingredientes do segundo passo e do passo 3?" → "O passo 3 usa ..."; "... do último passo e do passo 2?" → "O passo 2 usa ...". Esperado: o primeiro citado. (skip) | REGRAS (lacuna aceita BAIXO) | `_findStepReference` testa "passo N" antes de ordinal/"último". Escolher o match de menor posição entre as formas. |

**Divergência para o analista (não é bug):** REGRAS diz "Mostra/abre os ingredientes do passo 3: lista sem mover" (PENDENTE DE CONFIRMAÇÃO), mas o código devolve null com `mostra|abre` (segue movendo). O mesmo filtro sem `\b` casa "sobre" com "abre"; hoje "me fala sobre os ingredientes do passo 2" lista por outro caminho (teste passa), mas fica frágil.
**Riscos sem cobertura:** confirmação "sim" ao pending `current_step` depois do fora-do-intervalo; formas "da parte 2"/"da fase 2"; casamento por palavra em `_ingredientsOfStep` (ingrediente com nome parcial no texto do passo).

## 2026-12-20 · Testador · T-387 / BUG-L72 (RN-005, não commitado sobre 47ba9c3)

**Escopo:** `_repeatIntent` ("repete o(s) ingrediente(s) do passo/etapa anterior") e `_ingredientsOfStep` extraído de `_explainStep`. Regra ainda PENDENTE DE CONFIRMAÇÃO do dono.
**Comando:** `flutter test` nos 23 arquivos de teste do assistente (grep `LocalRecipeInterpreter|RecipeAssistant`) → **658 ok / 6 skip / 0 falha**; `flutter analyze` do arquivo novo limpo. Suíte completa: rodada pelo agente principal (965 ok).
**Novo:** `test/testador_t387_bordas_test.dart` (3 modos: null/passos/ingredientes): plural, "etapa", "por favor", "não ouvi", passo além do fim (limitado ao último), passo 1 (P17), sem ingredientes, sem passos, "não entendi o ingrediente do passo anterior" (explica o passo anterior), `_explainStep` igual, T-378 e P26 sem regressão. BUG-L72 reteste OK (skip removido).

| Bug | Gravidade | Teste (skip) | Esperado x obtido | Causa / sugestão |
|---|---|---|---|---|
| BUG-L75 | MÉDIO | `BUG-L75: "qual o ingrediente do passo anterior?"...` | Pergunta (sem "repete") deveria listar os ingredientes do passo anterior sem mover (RN-005); obtido `previous_step`: volta o passo e lê só o texto. Também "quais ingredientes do passo anterior". Pré-existente (não é regressão de T-387). | Cai em `_stepReferenceIntent` (`wantsPrevious`) antes de `_repeatIntent`. Tratar "ingrediente(s) + passo/etapa anterior" também como pergunta (ex.: checar antes de `_stepReferenceIntent`). Confirmar com o analista junto da regra. |
| BUG-L76 | BAIXO | `BUG-L76: "repete o ingrediente do passo de antes"...` | Deveria falar do passo 1; obtido "O ingrediente anterior é 3 ovos." (lista, ramo T-378). | Regex só cobre `(passo\|etapa) anterior`; incluir `(passo\|etapa) (de antes\|passado)`. |

**Riscos sem cobertura:** sinônimos não previstos ("ingrediente que usei antes", "da parte anterior"); qualidade de `_stepsUsingIngredient` (casamento por palavra) define a lista falada.

## 2026-12-20 · Testador · Reteste aeeadea (BUG-L69..L71, L73, L74)

**Comandos:** `flutter test test/testador_lote_2026_12_20_baixos_test.dart test/cadastro_importacao_t368_bordas_test.dart` → 46 ok / 1 skip (BUG-L72, aguarda regra) · `cd backend; npm test` → 162/162, 0 skip.
**Evidência do commit (rodada pelo agente principal):** suíte completa 959 ok / 1 skip, `flutter analyze` limpo, backend 162/162.

| Bug | Status |
|---|---|
| BUG-L69 (DOURADO_FISH) | Corrigido, reteste OK (sem skip em `food-safety-dourado-bordas.test.js`) |
| BUG-L70 (DOURADO_FISH bordas) | Corrigido, reteste OK |
| BUG-L71 (`_temperatureAnswer` "sem") | Corrigido, reteste OK |
| BUG-L73 (`_repeatIntent` ingrediente anterior) | Corrigido, reteste OK |
| BUG-L74 ("sal \| a gosto") | Corrigido, reteste OK |
| BUG-L72 | Aberto (skip, aguarda regra) |

## 2026-12-20 · Testador · Lote BAIXOS (T-366, T-368, T-369, T-370, T-372, T-377, T-378, SEC-LB-02/03; T-371 tentado) · base aed26d3 + working tree

**Escopo:** `backend/src/foodSafety.js` (RISKY_OTHER, DOURADO_FISH); `local_recipe_interpreter.dart` (`_temperatureAnswer`, `_repeatIntent`, `_wantsReadOther`); `cadastro_page.dart` (`parseIngredienteLinha`); `quantidade.dart` (`_valorEscrito`, `lerQuantidade`, `erroQuantidade`); `auth_gate.dart` (`_verificarConta`).
**Comandos:** `flutter test --reporter failures-only` (2x) · `flutter test` nos 2 arquivos novos · `cd backend; npm test`.
**Resumo:** Flutter 960 testes: 956 ok, 0 falhas, 4 ignorados (BUG-L71..L74). Backend 162: 157 ok, 0 falhas, 5 ignorados (BUG-L69, BUG-L70). Cobertura não medida.
Testes novos: `test/testador_lote_2026_12_20_baixos_test.dart`, `test/cadastro_importacao_t368_bordas_test.dart`, `backend/test/food-safety-dourado-bordas.test.js`.

- T-377: a suíte inteira rodou 2x nesta rodada (913 e 956 ok); "falha do seletor" de `cadastro_reteste_ce0b74c` não apareceu.
- T-371 (P24 no emulador): **não executado**. O AVD Pixel_8_API_36 não chegou ao adb em ~8 min (máquina carregada); emuladores do Firebase subiram (8080/9099/4400) e foram encerrados. Só havia um aparelho físico conectado (não usado). Falta: emulador Android que inicialize; repetir em máquina livre.
- OK: tucunaré, "douradas cruas", "filé de dourada", cor dourada em frango e rabanada; "manteiga/ovos em temperatura ambiente" nos 3 modos; "ingrediente anterior" com indicador -1, 0, fim e 99; ponto de milhar e "-0/-0,0/-0.000/-00"; 400 dígitos; "leite|2", "leite | 2 |", "leite | -0 | ml", emoji no nome; T-372 coberto pelos testes do desenvolvedor.

### BUG-L69 · MÉDIO · RN-004 / SEC-LB-02 — receita de dourado com título comum não ativa o contexto de peixe
- Teste: `backend/test/food-safety-dourado-bordas.test.js` (3 casos, skip).
- Passos: receita "Dourado na brasa" (ou "Moqueca de dourado", "Dourado ao forno"), ingredientes "1 dourado inteiro", passo "Limpe o peixe"; IA responde "Pode servir o dourado malpassado.".
- Esperado: frase sai (FALLBACK_TEXT). Obtido: fica.
- Causa: `DOURADO_FISH` só casa "filé/posta/lombo de dourado", "dourado assado/grelhado/frito" e "dourado cru"; "dourado na brasa/ao forno/inteiro", "moqueca de dourado" ficam fora.
- Sugestão: `douradoFish` também verdadeiro quando o contexto tem "dourado" e outra palavra de peixe (`peixe`, `RISKY_OTHER` sem a parte do dourado) ou padrões "de dourado", "dourado (na|ao|inteiro|em postas)".

### BUG-L70 · BAIXO · RN-004 / SEC-LB-02 — "dourada assada"/"dourado frito" de batata ou pão viram peixe
- Teste: `backend/test/food-safety-dourado-bordas.test.js` (2 casos, skip).
- Passos: receita "Batatas douradas assadas"; IA: "Sirva a batata dourada com molho vermelho." (ou "Pão dourado frito" + "Sirva o pão dourado com geleia vermelha.").
- Esperado: frase fica. Obtido: troca pelo FALLBACK_TEXT ("Esse detalhe eu não consigo te passar com segurança...").
- Causa: `dourad[ao]s? (assad|grelhad|frit)[ao]s?` casa a cor; com `douradoFish` todo "dourado" da frase vira peixe e o `sirva ... vermelh` do UNDERCOOKED derruba a frase.
- Sugestão: excluir quando "dourado" vem logo depois de batata/pão/frango/legume/rabanada/torrada etc., ou exigir que o contexto não tenha esses alimentos antes do "dourad".

### BUG-L71 · BAIXO · RN-003 / T-366 — "o sal é em temperatura ambiente?" responde a manteiga sem sal
- Teste: `test/testador_lote_2026_12_20_baixos_test.dart` (skip).
- Passos: ingrediente "200 g de manteiga sem sal em temperatura ambiente"; pergunta "o sal é em temperatura ambiente?".
- Esperado: não citar a manteiga. Obtido: "A receita pede 200 gramas de manteiga sem sal em temperatura ambiente.".
- Causa: casa qualquer palavra do ingrediente, inclusive depois de "sem". Sugestão: ignorar palavras precedidas de "sem" (ou casar pelo nome principal do `ParsedIngredient`).

### BUG-L72 · BAIXO · RN-005 / T-378 — "repete o ingrediente do passo anterior" lê o ingrediente anterior da lista
- Teste: `test/testador_lote_2026_12_20_baixos_test.dart` (skip).
- Obtido (modo passos, indicador em ovos): "O ingrediente anterior é açúcar.". Esperado: não tratar como T-378 (o "anterior" qualifica o passo); regra sem caso definido, confirmar com o analista.
- Sugestão: no ramo T-378 exigir "ingrediente anterior/de antes" adjacentes (ou recusar quando houver "passo|etapa").

### BUG-L73 · BAIXO · RN-005 / T-378 — "não entendi o ingrediente anterior" explica o passo anterior
- Teste: `test/testador_lote_2026_12_20_baixos_test.dart` (skip).
- Obtido: `explain_step` "No passo 1: Misture.". Esperado: ler o ingrediente anterior (ou ao menos não falar do passo).
- Causa: `if (_wantsExplanation(u)) return null;` vem antes do ramo T-378. Sugestão: tratar o ramo do ingrediente anterior antes desse retorno.

### BUG-L74 · BAIXO · RN-013 / T-368 — "sal | a gosto" agora conta como quantidade inválida
- Teste: `test/cadastro_importacao_t368_bordas_test.dart` (skip).
- Obtido: item "• sal | a gosto a gosto" e aviso "1 ingrediente ficou "a gosto" porque a quantidade não foi entendida". Antes do T-368 não havia aviso (o nome já ficava errado).
- Esperado: "• sal a gosto", sem aviso (como "sal | |"). Sugestão: `partes[1]` normalizado igual a "a gosto" → quantidade 0 e nome `partes[0]`.

**Observação (sem bug, decisão do analista):** T-372 ignora a limpeza quando outra conta B já entrou; a pasta do aparelho da conta A excluída (rascunho, unidades, progresso, fotos) e o cache dela ficam até... nunca (A não entra mais). RN-025 diz que os dados daquela conta são apagados. Sugestão: no ramo T-372, apagar só a pasta da conta A, sem sair de B nem limpar o Firestore.
**Riscos sem cobertura:** T-371 no Android; "qual era o ingrediente anterior?" e "volta para o ingrediente anterior" listam todos os ingredientes (fora do T-378); frase com duas perguntas ("temperatura do forno? a manteiga é ambiente?") responde só a manteiga; "Pode servir levemente cru por dentro" sem nome do alimento não sai em receita de peixe (já era assim).
