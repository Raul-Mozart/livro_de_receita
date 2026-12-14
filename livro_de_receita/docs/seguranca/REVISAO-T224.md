# Revisão de segurança · T-224 (pós-filtro da RN-004, fechamento do M1)
Data: 2026-12-14 · Base `080f6a9` · Revisor: revisor-seguranca · Veredito: **APTO** (sem CRÍTICO/ALTO)

| ID | Sev. | Achado | Situação |
|---|---|---|---|
| SEC-T224-01 | MÉDIO | Palavra ("malpassado") em qualquer passo liberava a frase da IA | Corrigido: isenção só se a frase inteira (≥ 15 caracteres) está num passo (`isStepText`) |
| SEC-T224-02 | MÉDIO | Filtro de graus apagava passos de forno ("palito no centro") | Corrigido: `isStepText` antes do filtro; "centro/meio/por dentro" só ligados ao número e fora de frase de forno |
| SEC-T224-03 | MÉDIO | Variantes de ponto mal cozido passavam ("levemente rosado", "mal cozido", "ao ponto") | Corrigido em parte (regex ampliada, retirada da frase). "Menos cozimento que a receita": risco aceito, fica no prompt |
| SEC-T224-04 | BAIXO | Variantes de grau (℃, celsius, "atinge 74 graus") | Corrigido: unidades novas; em receita de risco, 40–99 graus = temperatura interna |
| SEC-T224-05 | BAIXO | Risco da receita ignorava os passos | Corrigido: passos entram no contexto de risco |
| SEC-T224-06 | BAIXO | Peixes, frutos do mar e ovos fora do filtro | Decisão do dono (risco aceito por ora) |
| SEC-T224-07 | INFO | ReDoS: sem risco (pior caso medido 3,8 ms) | — |
| SEC-T224-08 | INFO | Recusa por tema só pelo prompt na IA; aviso passa ~100 caracteres do limite | Decisão do dono (recusa) / irrelevante |

M1 (MÉDIO, revisão de 2026-12-13): fechado com a correção do SEC-T224-01. Testes: `backend/test/food-safety.test.js`.

## Rodada T-310..T-313 (2026-12-14, base 415dfbd) · Veredito: **APTO**
| ID | Sev. | Achado | Situação |
|---|---|---|---|
| SEC-T311-01 | BAIXO | Teste HTTP usava `app.listen(0)` (todas as interfaces) com o token real do .env | Corrigido: `app.listen(0, '127.0.0.1')` |
| SEC-T311-02 | BAIXO | Teste carregava o .env real; regressão da recusa chamaria o provedor pago | Corrigido: chaves do provedor zeradas no teste antes do `require` |
| SEC-T311-03 | INFO | `topicRefusal` por regex é contornável por paráfrase; cai no fluxo normal (cota + prompt) | Risco aceito |

ReDoS: regex novas sem quantificador aninhado; pior caso medido (transcript 500, passos 60×2000, fala 6000) ≤ 13 ms.
Ordem na rota: recusa após token e rate limit, sem custo → sem abuso. SEC-T224-01..05: sem regressão.
