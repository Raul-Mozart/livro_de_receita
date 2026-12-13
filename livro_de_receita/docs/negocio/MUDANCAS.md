# Histórico de mudanças de regra — Livro de Receitas
Formato: data · regra · antes → depois · motivo · fonte.

| Data | Regra | Antes | Depois | Motivo | Fonte |
|---|---|---|---|---|---|
| 2026-12-07 | RN-001 a RN-006 (novas) | Regras do assistente só no código (`prompt.js`, `contract.js`, interpretador local) | Consolidadas em `REGRAS.md` | Registro da mudança abaixo | este arquivo |
| 2026-12-07 | RN-003 | "Use somente os dados da receita para quantidades, tempos, temperaturas e passos. Nunca invente valores. Se a informação não estiver na receita, diga isso." No app, "A receita não informa..." com confiança alta (não consultava a IA) | Diz que a receita não informa e dá a referência geral da culinária como sugestão, sem atribuí-la à receita. No app, tempo/temperatura não informados têm confiança 0,6 e consultam a IA; sem IA, fica "A receita não informa..." | Resposta "a receita não informa" não ajudava quem está cozinhando (ex.: "quanto tempo em média demora o macarrão?") | DONO; commits `6fc13f5`, `4ed8d7c` |
| 2026-12-07 | RN-005 | IA podia devolver `uncheckSteps`/`checkSteps` junto de `recipe_info` e o passo era desmarcado | Ações de informação nunca mudam marcações (`INFO_ONLY_ACTIONS` em `contract.js`) | Passo desmarcado ao fazer uma pergunta | DONO; commit `4ed8d7c` |
| 2026-12-07 | RN-004 (nova, proposta) | Sem regra | Segurança alimentar na referência geral (carnes, aves, ovos, peixes) | Risco de orientação de cozimento insuficiente dita em voz alta | analista, PENDENTE |
| 2026-12-13 | RN-001, RN-002 | CÓDIGO, pendentes de confirmação | Confirmadas pelo dono; RN-001 passa a citar o caso "dúvida de culinária sobre alimento fora da receita" | Resposta do dono (pergunta 5 de 2026-12-07) | DONO |
| 2026-12-13 | RN-003 | Casos de borda "escopo" e "passo sem tempo" como PROPOSTA; código citava o tempo de outro passo | Escopo: referência só para ingrediente, técnica ou etapa da receita aberta. Passo sem tempo: "a receita não informa um tempo para o passo N" + referência; nunca o tempo de outro passo | Respostas do dono (perguntas 3 e 4); bug M4 / T-201 | DONO |
| 2026-12-13 | RN-004 | PROPOSTA, pendente | Ativa, como proposta; sem fonte oficial definida, não cita temperatura interna; recusa vale com e sem IA; dado informado pela receita segue a RN-002 | Resposta do dono (pergunta 1) | DONO |
| 2026-12-13 | RN-005 | Pergunta de informação não muda marcações | Também não muda o passo atual nem o modo | Resposta do dono (pergunta 2) | DONO |
| 2026-12-13 | RN-004 (status de implementação) | Implementação pendente | Parcial: recusa local de validade/sobras, saúde/restrições e bebês/gestantes (`_foodSafetyIntent`) e texto completo no `SYSTEM_PROMPT`. Faltam: "quanto tempo dura" no filtro local, pós-filtro determinístico da saída da IA (M1) e a pergunta 15 (I2) | Conferência código × regras sobre a análise de impacto abaixo | analista; diff não commitado sobre `9bc3f74` |
| 2026-12-13 | RN-007 a RN-024 (novas) | Regras de conta, cadastro, categorias, limites, nuvem e cotas da IA só no código | Consolidadas em `REGRAS.md`, origem CÓDIGO, pendentes de confirmação | Resposta do dono (pergunta 6) | DONO; leitura de `lib/`, `firebase/firestore.rules`, `backend/src/` no commit `9bc3f74` |

## Análise de impacto — 2026-12-13 (RN-003, RN-004, RN-005)
Base: commit `9bc3f74`. Linhas aproximadas. Nada foi alterado no código por esta análise.

### RN-003 · passo sem tempo (bug M4 / T-201)
`lib/assistant/local_recipe_interpreter.dart`, `_timeAnswer(_Utterance u, {int? onlyStep})`:
1. Ramo `onlyStep` sem tempo (l. 1869-1877, "quanto tempo leva o passo 2?"): hoje "O passo N não indica um tempo..."
   com confiança **alta** (não chama a IA, sem referência). Mudar para "A receita não informa um tempo para o passo N.
   Ele diz: <passo>." com `confidence: medium`.
2. Ramo "cozinhando, passo atual sem tempo" (l. 1954-1963): remover "Os tempos da receita são ...". Texto "A receita
   não informa um tempo para o passo N: <passo>." com `medium`.
3. Fora do preparo (l. 1932-1976): a busca do passo citado usa `_bestMatchingStep(u, where: passos com tempo)`
   (l. 1942), então "quanto tempo refogo a cebola?" nunca acha o passo da cebola e cai em `times.length == 1`
   (l. 1964), que cita o macarrão. Corrigir: antes do ramo do forno, achar o passo-alvo com `_bestMatchingStep(u)`
   **sem** o filtro; se o alvo não tem tempo → resposta do item 1 (`medium`); se tem → "No passo N: ...". Os ramos
   `times.length == 1` e "A receita indica ..." ficam só para pergunta que não aponta passo nenhum. Tirar da busca as
   palavras da própria pergunta (tempo, quanto, leva, demora, minutos, horas) para "leva" não casar com "leve".
4. Testes: `test/assistente_passo_sem_tempo_m4_test.dart` (já escrito, 4 casos) deve passar; manter
   `test/assistente_sem_info_vai_para_ia_test.dart`.

### RN-003 · escopo e passo sem tempo na IA
`backend/src/prompt.js`, `SYSTEM_PROMPT`, regra 2 (l. 8) e regra 3 (l. 9). Acrescentar:
- a referência geral só vale para ingrediente, técnica ou etapa que está na receita; alimento ou prato fora dela →
  `action: "general"` e recusa gentil (RN-001);
- pergunta sobre um passo que não informa tempo → "a receita não informa um tempo para o passo N" + referência;
  nunca responder com o tempo de outro passo;
- ordem da resposta: não informa → sinal de ponto da receita, se houver → referência como faixa + como conferir.

### RN-004 · segurança alimentar
1. `backend/src/prompt.js`, `SYSTEM_PROMPT` (l. 8): trocar a frase "Para carnes, aves, peixes e ovos..." pelo texto
   completo da RN-004: lista (aves, carne moída, carne de porco, peixes, frutos do mar, ovos); nunca só um tempo,
   sempre como conferir; nunca menos cozimento que a receita; nunca malpassado para aves, carne moída e porco; **não
   citar temperatura interna em graus**; para conservas caseiras, fermentação, validade e sobras, alergias e
   restrições médicas, bebês e gestantes: não orientar, indicar fonte confiável, `action: "general"`; se a receita
   informa o dado, vale a RN-002.
2. `lib/assistant/local_recipe_interpreter.dart`, `interpret()` (l. 92-108): novo `_foodSafetyIntent(u)` logo depois
   de `_otherDishIntent(u)`, antes de `_stepReferenceIntent` e `_recipeInfoIntent`. Necessário porque, sem IA,
   "quantos dias dura na geladeira?" cai em `_timeAnswer` e pode citar "leve à geladeira por 2 horas". Detectar:
   validade/sobras ("validade", "estraga", "quantos dias", "dura quanto tempo", "sobra", "sobrou"; **não** "fica" ou
   "deixo" na geladeira, que é passo da receita); alergias/restrições ("alergia", "alérgico", "intolerante",
   "intolerância", "celíaco", "diabético"); bebês/gestantes ("bebê", "neném", "criança pequena", "grávida",
   "gestante", "gravidez", "amamentando"). Resposta `general`, `confidence: high`, texto fixo por tema (exemplos na
   RN-004). Conservas e fermentação **não** entram no filtro local (passo "deixe a massa fermentar por 1 hora" é
   RN-002); ficam só no prompt.
3. Testes: novo teste do interpretador (3 temas + "quanto tempo fica na geladeira?" continua citando o passo) e, em
   `backend/test/`, teste de que o `SYSTEM_PROMPT` contém as cláusulas da RN-004 (regressão barata).
4. Texto: `docs/ASSISTENTE_DE_VOZ.md` (l. 30-32) ainda diz "pendente de confirmação" e não cita a recusa; atualizar.

### RN-005 · extensão (passo atual e modo)
1. `lib/assistant/local_recipe_interpreter.dart`, `_explainStep(int index, {bool move})` (l. 2327-2357): remover
   `move`; `explain_step` nunca muda `step` nem `mode`. Chamadas que hoje movem: `_stepReferenceIntent` l. 565
   ("explica o passo 3"), `_explainIntent` l. 632 ("explica o anterior") e l. 635 ("explica o próximo").
2. `lib/assistant/recipe_assistant_service.dart`, `_intentFromBackendJson` (l. 285-393): hoje aplica `stepIndex`,
   `mode` e marcações que vierem do backend (l. 319-335). Aplicar a RN-005 também no app (o backend publicado pode
   estar em outra versão): conjunto `infoOnlyActions` com as 8 ações; se a ação estiver nele, marcações vazias,
   `stepIndex = currentStep`, `mode = null`.
3. `backend/src/contract.js`, `normalizeModelOutput` (l. 141-154): já cumpre, mas sem teste. Em
   `backend/test/contract.test.js`: `recipe_info` com `stepIndex` diferente do atual, `mode: "ingredientes"` e
   `uncheckSteps` → sai `stepIndex` = atual, `mode` nulo, listas vazias.
4. Depende da pergunta aberta 5 (ingrediente atual): se (a), zerar `ingredientIndex` das ações de informação em
   `contract.js` (l. 148), em `_intentFromBackendJson` (l. 359-386) e no ramo de `_explainIntent` que devolve
   `ingredientIndex` (l. 640-647). `recipe_details_page.dart` `_applyAssistantIntent` (l. 647-674) aplica o que vier.
5. Testes: interpretador ("explica o passo 2" estando no 4 → `stepIndex` 3, `mode` nulo) e serviço (JSON do backend
   com `recipe_info` + `stepIndex` 0 → passo atual mantido).

### Conferência — 2026-12-13 (diff não commitado sobre `9bc3f74`)
Itens das seções acima cumpridos, exceto: RN-004 item 2 sem "dura quanto tempo"; RN-005 item 4 aguarda a pergunta 5.
Divergências novas: forno "preaquecido" tratado como preaquecimento (`_timeAnswer`, ramo do forno); "tudo/todo" numa
pergunta sobre um passo soma ou cita o tempo de outro passo (`_timeAnswer`, ramo do total); pergunta sobre o passo N
("o que diz o passo 2?") muda o passo atual (`_stepReferenceIntent` → `go_to_step`); prompt não diz que pergunta sobre
um passo é `recipe_info`/`explain_step` e não `go_to_step`.

### Reconferência — 2026-12-13 (itens corrigidos, diff não commitado sobre `9bc3f74`)
Resolvidos: "quanto tempo dura na geladeira?"/"dura quantos dias?"/"posso congelar?" recusam (RN-004); gatilho que
aparece num passo segue a RN-002; "forno preaquecido" responde pelo passo de assar; pergunta sobre o passo N lê sem
mover e "vai para o passo N" move (RN-005); prompt com `go_to_step` só a pedido e ordem da resposta da RN-003; fala
com palavra que nenhum passo tem → "A receita não informa esse tempo." (média).
Restam (status das RN-003, RN-004 e RN-005 continua "parcial"):
1. MÉDIO · RN-003/RN-002 · `_timeAnswer`, regex do ramo "total" (l. ~1980) ainda tem `o bolo demora`, `fica pronto`,
   `tudo pronto`, `receita leva` e vem antes do ramo do forno: "quanto tempo o bolo demora no forno?" (passos "bata
   por 5 minutos" e "asse por 40 minutos") responde "Somando os tempos indicados, são cerca de 45 minutos". Correção:
   só somar com `total|ao todo|receita (toda|inteira)|(leva|demora) tudo|preparo (todo|inteiro)` ou com pergunta sem
   palavra de passo; com `forno|assar` ou palavra de um passo, seguir para o ramo do forno/do passo.
2. MÉDIO · RN-004/RN-002 · `_foodSafetyIntent`, `lasts` (l. 136): `dura\w*` casa "durante"/"duração", e `lasts`
   ignora o `inRecipe`. "deixo durante quantas horas na geladeira?" (passo "leve à geladeira por 2 horas") recusa em
   vez de citar o passo. Correção: `dura|duram|durar|dure`, sem `\w*`.
3. BAIXO · RN-004 · `prompt.js` l. 9 não diz `action: "general"` na recusa nem que o dado informado pela receita
   (ex.: "fermentar por 1 hora") vale pela RN-002. Sem efeito no preparo (as duas ações são de informação).
Perguntas novas ao dono: 16 e 17 em `DECISOES.md`.

### RN-007 a RN-024
Consolidação sem mudança de comportamento. Os pontos que podem virar mudança de código estão nas perguntas abertas
6 a 12 e 14 de `DECISOES.md`; a pergunta 1 (exclusão de conta) é funcionalidade nova, bloqueante para a Play Store.
