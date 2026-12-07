# Histórico de mudanças de regra — Livro de Receitas
Formato: data · regra · antes → depois · motivo · fonte.

| Data | Regra | Antes | Depois | Motivo | Fonte |
|---|---|---|---|---|---|
| 2026-12-07 | RN-001 a RN-006 (novas) | Regras do assistente só no código (`prompt.js`, `contract.js`, interpretador local) | Consolidadas em `REGRAS.md` | Registro da mudança abaixo | este arquivo |
| 2026-12-07 | RN-003 | "Use somente os dados da receita para quantidades, tempos, temperaturas e passos. Nunca invente valores. Se a informação não estiver na receita, diga isso." No app, "A receita não informa..." com confiança alta (não consultava a IA) | Diz que a receita não informa e dá a referência geral da culinária como sugestão, sem atribuí-la à receita. No app, tempo/temperatura não informados têm confiança 0,6 e consultam a IA; sem IA, fica "A receita não informa..." | Resposta "a receita não informa" não ajudava quem está cozinhando (ex.: "quanto tempo em média demora o macarrão?") | DONO; commits `6fc13f5`, `4ed8d7c` |
| 2026-12-07 | RN-005 | IA podia devolver `uncheckSteps`/`checkSteps` junto de `recipe_info` e o passo era desmarcado | Ações de informação nunca mudam marcações (`INFO_ONLY_ACTIONS` em `contract.js`) | Passo desmarcado ao fazer uma pergunta | DONO; commit `4ed8d7c` |
| 2026-12-07 | RN-004 (nova, proposta) | Sem regra | Segurança alimentar na referência geral (carnes, aves, ovos, peixes) | Risco de orientação de cozimento insuficiente dita em voz alta | analista, PENDENTE |
