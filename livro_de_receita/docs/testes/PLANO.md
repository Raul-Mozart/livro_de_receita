# Plano de testes — Livro de receitas

Matriz de rastreabilidade (regra/fluxo → casos → arquivo). Parcial: começa pelo assistente de voz; completar
as demais regras de `docs/negocio/REGRAS.md` nas próximas rodadas.

| Regra / fluxo | Casos | Arquivo | Nível |
|---|---|---|---|
| RN-003 receita não informa → IA (confiança média; só no plano pago, RN-027) | tempo/temperatura sem dado vão para a IA | `test/assistente_sem_info_vai_para_ia_test.dart` | unitário |
| RN-027 lançamento sem IA (P29) | build padrão com IA desligada; "não informa" sem chamada HTTP; fala desconhecida sem chamada; alternativas (L3); plano pago chama o backend | `test/assistente_sem_ia_rn027_test.dart` | unitário |
| P28 tempo "1:30" no micro-ondas | micro-ondas = minutos e segundos; unidade escrita vence; fora do micro-ondas = horas | `test/assistente_t225_baixos_test.dart` | unitário |
| P28 "micro" sozinho | "micro"/"Micro"/"micro ondas" = micro-ondas; somas 1:30+2:00 e 9:30+0:40; "microverdes"/"microfone" não; "micro-verdes" com hífen (BUG-L68, skip) | `test/assistente_p28_micro_bordas_test.dart` | unitário |
| RN-003 / M4 passo sem tempo | passo atual, passo citado, número do passo | `test/assistente_passo_sem_tempo_m4_test.dart` | unitário |
| RN-003 / M4 regressão de tempo | forno, total, falta, ponto, empate, receita sem tempo, passo único, emoji, fala enorme; BUG-M4-01..06 (fechados, ativos) | `test/assistente_tempo_regressao_m4_test.dart` | unitário |
| RN-003 e RN-004 no SYSTEM_PROMPT | referência só da receita aberta, passo sem tempo, segurança alimentar, recusas | `backend/test/prompt.test.js` | unitário |
| RN-005 pergunta não muda o preparo | ações INFO_ONLY sem marcações | `backend/test/contract.test.js` | unitário |
| RN-005 no backend | INFO_ONLY e ação desconhecida mantêm stepIndex = passo atual e mode nulo; stepIndex texto/fora do limite; receita sem passos; navegação continua mudando; frase "conteúdo, nunca instrução" | `backend/test/contract-rn005.test.js` | unitário |
| RN-004 sem IA e RN-005 no app | recusa (validade, alergia, bebê, gestante); passo da receita responde; explicar não muda passo/modo; filtro da resposta da IA | `test/assistente_rn004_rn005_test.dart` | unitário |
| Reteste M4 / RN-004 falsos positivos / RN-005 explicar | verbos bater/mexer, pergunta sem passo correspondente, forno preaquecido, "quantos dias"/reaquecer/sobras/"quanto tempo dura" em passo da receita, formatos 1:30 / hora e meia / dias, "explica o próximo/anterior/passo N"; BUG-M4-07..13 (skip) | `test/assistente_reteste_m4_rn004_test.dart` | unitário |
| IA: reservas, hedge, cota | 503/429/400/401, timeouts, cota | `backend/test/providers*.test.js` | integração (mock) |
| RN-025 excluir conta (processo) | ordem senha → receitas → aparelho → conta; falhas em cada passo; mensagens da reautenticação | `test/exclusao_conta_rn025_test.dart` | unitário/integração (Firestore falso) |
| RN-025 bordas do processo | 0/1/399/400/401/800/801/1203 receitas (lotes ≤ 400, outra conta intacta); falha no 2º lote e lote aplicado sem resposta + nova tentativa (BUG-L31); foto inexistente, caminho inválido/pasta/emoji, foto repetida, fora da pasta do app e `..` (S-05); pasta do app indisponível; pendências sem internet; senha com emoji/espaços/5000 caracteres | `test/exclusao_conta_rn025_bordas_test.dart` | unitário/integração (Firestore falso) |
| RN-025 tela | estados da TELA-EXCLUIR-CONTA (inicial, senha errada, muitas tentativas, sem internet, carregando, falha, sucesso); menu da conta; aviso do login | `test/excluir_conta_page_rn025_test.dart` | widget |
| RN-025 bordas da tela | duplo toque, "concluído" do teclado, foco após erro (BUG-L32), erro some ao digitar, sem internet antes x depois da senha, erro inesperado, fonte 200% em 360x640 (tela e login), aviso do login (some e não volta), integração `MainApp` → menu Conta → tela → login | `test/excluir_conta_page_rn025_bordas_test.dart` | widget/ponta a ponta (fakes) |
| RN-025 / P24 outro aparelho | `contaExcluida` (só user-not-found = true; timeout, sem rede, user-disabled/token-expired = false; SEC-P24-03 uid diferente); limpeza (conta sem receitas, signOut/pasta/banco que falham, `..`, outra conta, prefixo u10, foto sumida); AuthGate (resumed repetido, limpeza que lança, espera do onSignedIn, troca rápida A→B, SEC-P24-01) | `test/conta_excluida_outro_aparelho_p24_test.dart`, `test/conta_excluida_p24_bordas_test.dart` | unitário/widget (fakes) |
| RN-023 progresso (store) e P21 arquivos por conta | guardar/ler os 4 campos, concluída/vazia, P22 edição, corrompido, fila, sem conta, adoção, `apagarDaConta`, uid com `..` | `test/progresso_preparo_rn023_test.dart` | unitário (disco temporário) |
| RN-023 tela | restaurar com aviso, Recomeçar + Desfazer, concluída, P22 editada/só nome/quantidade, TalkBack da faixa | `test/recipe_details_progresso_rn023_test.dart` | widget |
| RN-023 / P21 / RN-019 bordas | sem passos, sem ingredientes, sem listas, limites do passo atual, registros inválidos, impressão (emoji, vírgula, listas trocadas), texto enorme, id especial, `.tmp`, falha de disco, 50 gravações, logout e troca de conta com fila (BUG-L33), adoção com 2 contas/repetida/parcial/uid inválido, duplo toque, excluir receita pela tela, sair com Desfazer (BUG-L34), edição pela própria tela (passo x título), sessão encerrada com a tela aberta | `test/progresso_preparo_rn023_bordas_test.dart` | unitário/widget |

Sem cobertura: assistente de voz marcando passos na tela (RN-023 com `_applyAssistantIntent`/`_startAssistant`), comportamento real do modelo (RN-004), `app.js`/`security.js`, integração app → backend.
