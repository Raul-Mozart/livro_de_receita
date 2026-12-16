# Revisão de segurança — T-337, T-338 e faixa BUG-L50

Data: 2026-12-15 · Commit revisado: 108b7b5 (base 613f56e) · Revisor: revisor-seguranca · **Veredito: APTO** (sem CRÍTICO/ALTO/MÉDIO).

Escopo: `backend/src/foodSafety.js` (RISKY_MEAT, l.22) e `lib/assistant/local_recipe_interpreter.dart` (`_unknownFoodAnswer`,
`_recipeInfoIntent`, `_timeMentions`, `_clockTimes`, `_stepText`, `_formatMinutes`, regex de `_cookingNote`, dica sem preparo).
ReDoS medido no node com entradas de 100 a 300 mil caracteres ("lombo de " x20000, "pernil do " x20000): 0 a 1 ms.

## Achados

| ID | Sev. | Achado | Situação |
|---|---|---|---|
| BAIXO-1 | BAIXO | Anterior ao commit: a parte "moída" da regex só pega a palavra logo após carne/frango/porco/cortes; "carne de boi moída" e "cordeiro moído" ficam sem o aviso P15 (CWE-693, RN-004). | Correção: janela `(carne\|boi\|bovin[oa]\|suin[oa]\|frango\|peru\|porco\|patinho\|acem\|musculo\|alcatra\|fraldinha\|cordeiro)( de (boi\|porco\|frango\|peru\|cordeiro))? moid[oa]s?` no app e no backend + testes. |
| I-01 | INFO | Exclusões do T-337 (boi, vaca, novilho/a, vitela, bovino, cordeiro, carneiro, cabrito, peixes) não tocam a lista P15 (aves, moída, porco): filtro não ficou mais permissivo. "pernil de atum" também excluído (sem sentido culinário, sem risco). Sem ReDoS. | — |
| I-02 | INFO | `_unknownFoodAnswer`: regex ancoradas ou simples; `_foodSafetyIntent` roda antes (recusa de validade preservada); nunca dá tempo; eco da fala só local, sem vetor de injeção. | — |
| I-03 | INFO | Faixa de tempo vale a ponta maior (a favor da RN-004); índices seguros; `prevStart` reinicia a cada passo. | — |
| I-04 | INFO | Regex duplicada app × backend (anterior): cópias idênticas neste commit, mas podem divergir. Sugestão: teste comparando as fontes ou tabela de casos única nas duas suítes. | Backlog. |

## Bem feito
Mudança espelhada app/backend com testes positivos e negativos; recusa de segurança antes no roteador; ponta maior em faixa;
resposta a alimento desconhecido nunca dá tempo de outro passo; dica sem preparo coerente com a RN-027.
