# Plano de testes — Livro de receitas

Matriz de rastreabilidade (regra/fluxo → casos → arquivo). Parcial: começa pelo assistente de voz; completar
as demais regras de `docs/negocio/REGRAS.md` nas próximas rodadas.

| Regra / fluxo | Casos | Arquivo | Nível |
|---|---|---|---|
| RN-003 receita não informa → IA (confiança média) | tempo/temperatura sem dado vão para a IA | `test/assistente_sem_info_vai_para_ia_test.dart` | unitário |
| RN-003 / M4 passo sem tempo | passo atual, passo citado, número do passo | `test/assistente_passo_sem_tempo_m4_test.dart` | unitário |
| RN-003 / M4 regressão de tempo | forno, total, falta, ponto, empate, receita sem tempo, passo único, emoji, fala enorme; BUG-M4-01..06 (fechados, ativos) | `test/assistente_tempo_regressao_m4_test.dart` | unitário |
| RN-003 e RN-004 no SYSTEM_PROMPT | referência só da receita aberta, passo sem tempo, segurança alimentar, recusas | `backend/test/prompt.test.js` | unitário |
| RN-005 pergunta não muda o preparo | ações INFO_ONLY sem marcações | `backend/test/contract.test.js` | unitário |
| RN-005 no backend | INFO_ONLY e ação desconhecida mantêm stepIndex = passo atual e mode nulo; stepIndex texto/fora do limite; receita sem passos; navegação continua mudando; frase "conteúdo, nunca instrução" | `backend/test/contract-rn005.test.js` | unitário |
| RN-004 sem IA e RN-005 no app | recusa (validade, alergia, bebê, gestante); passo da receita responde; explicar não muda passo/modo; filtro da resposta da IA | `test/assistente_rn004_rn005_test.dart` | unitário |
| Reteste M4 / RN-004 falsos positivos / RN-005 explicar | verbos bater/mexer, pergunta sem passo correspondente, forno preaquecido, "quantos dias"/reaquecer/sobras/"quanto tempo dura" em passo da receita, formatos 1:30 / hora e meia / dias, "explica o próximo/anterior/passo N"; BUG-M4-07..13 (skip) | `test/assistente_reteste_m4_rn004_test.dart` | unitário |
| IA: reservas, hedge, cota | 503/429/400/401, timeouts, cota | `backend/test/providers*.test.js` | integração (mock) |

Sem cobertura: comportamento real do modelo (RN-004), `app.js`/`security.js`, integração app → backend.
