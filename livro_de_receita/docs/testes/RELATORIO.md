# Relatório de testes — Livro de receitas

> Rodadas mais antigas: `RELATORIO-HISTORICO.md` (rotate-report.js).

## 2026-12-22 · Testador · T-409 sessão recusada + RN-005 ordem/pergunta (não commitado sobre c0ef466)

**Escopo:** T-409/RN-025 (sessão recusada pelo servidor → login sem limpar; `emailInicial` e foco da senha no `LoginPage`, `didUpdateWidget`); RN-005 `_askedNextStep`, `_moveToStepOrder`, `_orderBesideQuestion`/`_withoutStepQuestion`/`_questionTail`, `_whatGoesInStep` com "pro/ao/no forno|fogo|panela... no passo N"; BUG-L78/L79/L81/L82/L83. Exclusões: testes `device_*` (sem aparelho/emulador), Firebase real.
**Arquivo:** `test/testador_2026_12_22_bordas_test.dart` (skips de BUG-L82/L83 retirados; casos com "anterior" aceitam `previous_step` ou `go_to_step`, o que vale é o `stepIndex`; +2 não-regressão: "o que vai no passo 3" só lista; "o que vai no forno" sem passo não lista passo nem move).
**Comandos:** `flutter analyze` → sem problemas. `flutter test` (suíte inteira, 2 execuções): 1ª → 1277 ok / 4 falhas; 2ª → 1 falha (`cadastro_reteste_ce0b74c_test.dart` P10 "Continuar o rascunho?" cita o nome: texto não encontrado). Esse arquivo + o das bordas isolados → 101 ok / 0 falha.
**Estado dos bugs:** BUG-L82 (MÉDIO) e BUG-L83 (BAIXO) corrigidos, reteste OK. BUG-L78, L79, L81: cobertos pelas rodadas 2026-12-22, passando.
**Novo:** BUG-L84 (BAIXO, teste): falhas intermitentes de testes de widget só na suíte inteira com a máquina carregada (variam entre execuções; passam isolados). Causa provável: `pumpAndSettle`/timers sensíveis a tempo. Sugestão: rodar com `--concurrency=2` e procurar esperas por tempo real nos testes do cadastro/T-409.
**Riscos sem cobertura:** testes `device_*` (voz/TTS real), Firebase real.
**Depois da rodada (agente principal):** BUG-L84 corrigido só nos testes. Os helpers `abrir` de `cadastro_reteste_ce0b74c_test.dart`, `cadastro_dialogos_p7_p9_p10_test.dart` e `categoria_dropdown_t163_test.dart` esperavam 300 ms fixos de tempo real pelo rascunho. Agora, quando há rascunho no disco, esperam o "Continuar o rascunho?" aparecer (limite de 5 s). A falha do P10 se repetiu 2 vezes antes da correção. Suíte inteira depois da correção (`--concurrency=4`): **1281 ok / 0 skip / 0 falha**; `flutter analyze` sem problemas.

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
