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
| 2026-12-13 | RN-006 a RN-024 | CÓDIGO, PENDENTE DE CONFIRMAÇÃO | Confirmadas, salvo as alterações abaixo | Respostas P1 a P17 (todas na recomendação do analista) | DONO (P2) |
| 2026-12-13 | RN-003 | Fogo/temperatura de passo sem o dado: em aberto (código cita o de outro passo) | Mesma regra do tempo: "a receita não informa o fogo para o passo N" + referência | Coerência com o passo sem tempo | DONO (P4) |
| 2026-12-13 | RN-004 | Temperatura interna: não citar "enquanto" não houver fonte; receita contrária em aberto | Nunca citar temperatura interna; passo da receita lido como está + aviso de cozimento para aves, carne moída e porco (local e IA) | Risco de número errado; não alterar a receita (RN-002) sem endossar ponto inseguro | DONO (P3, P15) |
| 2026-12-13 | RN-005 | Ingrediente atual em aberto; "qual o próximo?" avançava sem regra; "explica o próximo" no último passo explicava o atual | Pergunta não muda o ingrediente atual; exceção: "qual o próximo?"/"o que faço depois?" avançam no preparo e só leem fora dele; "não há próximo/anterior" nos limites | Achados do testador e P5 | DONO (P5, P16, P17); "o que faço agora?" pendente (pergunta 18) |
| 2026-12-13 | RN-012 | Assistente recebe 60 itens; cadastro aceita 200 | Assistente 200, se o arquiteto confirmar; senão cadastro 60 | Fim da receita "invisível" para a IA | DONO (P6), condicional |
| 2026-12-13 | RN-013 | Vírgula e texto inválido viram 0; tela mostra "0.0" | Vírgula e ponto aceitos; texto inválido dá erro; tela mostra "a gosto" e esconde ".0" | Bug e incoerência tela × assistente | DONO (P7, P8) |
| 2026-12-13 | RN-016 | Categoria desconhecida → Bebidas sem aviso; separa pelo último " de " | Mantém a categoria atual e avisa; separa pelo primeiro " de " | "farinha de trigo" virava "trigo" | DONO (P9 ii, iii); unidades compostas pendentes (pergunta 19) |
| 2026-12-13 | RN-017 | Rascunho volta sem perguntar | Pergunta "Continuar o rascunho?" | Rascunho abandonado aparecia sem explicação | DONO (P10) |
| 2026-12-13 | RN-019 | Exclusão não tinha progresso a apagar | Apaga também o progresso guardado da receita | Consequência da P12 | DONO (P12) |
| 2026-12-13 | RN-020 | Receita nova começa em Bebidas | Começa na categoria da página de origem | Receita salva na categoria errada | DONO (P9 i); "+" da tela inicial pendente (pergunta 20) |
| 2026-12-13 | RN-021 | Ordem do banco (maiúsculas antes, acento no fim) | Alfabética sem diferenciar maiúsculas e acentos | Lista confusa | DONO (P11) |
| 2026-12-13 | RN-023 | Progresso não salvo; `feito` gravado sem uso | Progresso no aparelho até concluir/recomeçar; `feito` removido | Quem sai no meio perdia o progresso | DONO (P12) |
| 2026-12-13 | RN-024 | Limite por endereço de rede | Limite por conta; cota geral mantida | Rede compartilhada dividia a franquia | DONO (P14), técnica com arquiteto e revisor |
| 2026-12-13 | RN-025 (nova) | App não tinha como excluir a conta | Excluir conta pelo app (senha, ordem receitas → conta → aparelho) e por página web | Google Play e LGPD; bloqueante para publicar | DONO (P1) |
| 2026-12-13 | RN-026 (nova) | Sem regra de exportação | Cópia das receitas por pedido de e-mail; botão no backlog | LGPD (portabilidade) | DONO (P13) |
| 2026-12-13 | RN-005 | "O que faço agora?" pendente; navegação da separação em aberto; "repete o anterior/próximo" movia | "Agora" lê o atual; `next_ingredient`/`missing_ingredients` mudam o ingrediente atual; "repete/lê o anterior/próximo" só lê | Risco de pular passo; "repete" é pedido de ouvir | DONO (P18, P25, P26) |
| 2026-12-13 | RN-012 | Receitas antigas com mais de 60 itens, se o cadastro baixar para 60: em aberto | Limite de 60 só para receitas novas; antigas seguem até 200 | Não barrar receita antiga | DONO (P27), condicional à P6 |
| 2026-12-13 | RN-013 | Unidades salvas do aparelho; formato da tela só "a gosto" e sem ".0" | Unidades por conta; decimal com vírgula, "2 ovos" sem "de", negativa recusada | Dado de uma conta em outra; formato brasileiro | DONO (P21, P23) |
| 2026-12-13 | RN-016 | Unidades compostas em aberto | Lista fechada de unidades compostas antes do primeiro " de " | "colheres" / "sopa de açúcar" | DONO (P19) |
| 2026-12-13 | RN-017 | Rascunho do aparelho | Rascunho por conta | Dado de uma conta em outra | DONO (P21) |
| 2026-12-13 | RN-020 | "+" da tela inicial pendente (Bebidas) | Sem categoria pré-selecionada | Categoria errada sem perceber | DONO (P20) |
| 2026-12-13 | RN-023 | Conteúdo guardado e edição da receita em aberto | Guarda marcações, passo atual e modo, por conta; descarta se ingredientes ou passos mudaram | Marcação pela posição apontaria outro passo | DONO (P21, P22) |
| 2026-12-13 | RN-004 (texto do aviso P15) | "Confira se não há parte rosada no centro e se o suco sai claro." | "Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro." | Clareza na fala (designer-ux, M6); mesmo sentido, sem temperatura interna (P3) | designer-ux; commit `ce0b74c` (`local_recipe_interpreter.dart`, `prompt.js` l. 10) |
| 2026-12-13 | RN-005 (P16, fora do preparo) | Status parcial, sem definir qual passo é "o próximo" fora do preparo | Passo 1 se nenhum concluído, senão o atual; IA orientada só pelo prompt, sem trava no serviço | Reconferência de `ce0b74c` (voz não distingue pergunta de ordem no serviço) | analista; dedução da P16, PENDENTE DE CONFIRMAÇÃO junto com a P16 |
| 2026-12-13 | RN-005 (texto P17) | 1º passo: "Este é o primeiro passo, não há anterior." | "Você está no primeiro passo, não tem passo antes dele." + oferta de repetir o passo 1 | Clareza na fala; mesmo sentido | designer-ux (`TEXTOS.md`); código em ce0b74c |
| 2026-12-13 | RN-005 (P25 × P16) | "Próximo" sem a palavra, separando ingredientes: sem regra | Em aberto, 3 opções; recomendação: segue o modo (ingrediente) | Código fala do ingrediente em "qual o próximo?" e do passo em "lê o próximo" | analista, PENDENTE DE CONFIRMAÇÃO |
| 2026-12-13 | RN-025 (caso de borda) | "Alterações não enviadas são descartadas" | Efeito igual (se perdem), mas o app primeiro espera o envio e depois apaga tudo; sem internet, nada é apagado. P21 ainda não feita: exclusão apaga rascunho/unidades do aparelho inteiro (transitório aceito) | Evitar receita sem dono na nuvem; conferência de 1e63086 | analista (esclarecimento, sem mudar o resultado para a pessoa) |
| 2026-12-13 | RN-025 | Excluir pelo app e por página web | Só pelo app; link da Play = seção da Política com passos e pedido por e-mail único (proposta pendente) | Dono não quer página web de exclusão | DONO (2026-12-13) |
| 2026-12-13 | RN-023 / P21 | Detalhes não escritos | Vazio não guardado; sem passos nunca concluída; retomada do assistente; Recomeçar com Desfazer; arquivos antigos adotados pela 1ª conta | Conferência de 0273b5c | analista (complemento, sem mudar decisão do dono) |
| 2026-12-13 | RN-025 | Outro aparelho: cópia ficava | Ao perceber a conta excluída, sai e apaga a cópia local e os dados daquela conta | LGPD (eliminação) | DONO (P24); juridico na Política |
| 2026-12-14 | RN-004 (status de implementação, T-224) | Parcial; faltavam "quanto tempo dura" local, pós-filtro da IA (M1) e P15 | Ainda parcial. **Feito:** "dura" com contexto de conservação no filtro local; P15 (local a9ab196/ce0b74c); pós-filtro determinístico `backend/src/foodSafety.js` chamado em `contract.js` `normalizeModelOutput` (retira frase com graus + contexto interno; retira "malpassado/pode ficar rosado" inventado para ave/moída/porco, salvo trecho de passo; acrescenta o aviso P15; fala vazia vira o aviso ou FALLBACK_TEXT). **Falta:** (a) P3 retira passo da receita e forno ("palito no centro", "grade do meio" + graus), contra a RN-002; (b) passo de ave/moída/porco que já cita "rosado" fica sem aviso; (c) frase segura da própria IA ("não pode ficar rosado") é retirada; (d) referência geral de ave sem citar a carne na fala fica sem aviso; peixes/frutos do mar/ovos sem trava; "menos cozimento que a receita" sem trava; (e) recusa por tema (validade, saúde, bebês) na IA só pelo prompt; (f) lista de termos do backend (lombinho, carne bovina/suína moída) maior que a do app; (g) FALLBACK_TEXT sem revisão do designer-ux | Conferência de T-224 | analista; diff não commitado sobre `080f6a9`; decisões 1 a 4 do T-224 aprovadas com ressalvas, PENDENTE DE CONFIRMAÇÃO do dono para a 2 e a 4 |
| 2026-12-14 | RN-004 (pós-filtro da IA, reconferência T-224) | Itens (a), (b), (c) e (g) em aberto | **(a) resolvido:** frase inteira de passo (15+ caracteres) nunca sai; "centro/meio/por dentro" só ligados ao número e fora de frase com forno/grade/preaquecer; "interna/termômetro/miolo/núcleo" sempre contam; em receita de risco, 40 a 99 graus = temperatura interna (decisão técnica, coerente com P3). **(b) resolvido:** "até ficar rosado" não conta como conferência. **(c) resolvido**, mas a negação genérica ("não/sem" até 25 caracteres antes) também livra frases inseguras: "não tem problema ficar rosado", "não se preocupe se ficar rosado", "sem medo de deixar rosado" ficavam e calavam o aviso (achado ALTO da reconferência). **ALTO resolvido (2ª reconferência, mesmo dia):** a negação só livra a frase quando proíbe ("não/nunca/jamais" + pode/deve/deixe/sirva/coma/fique/tire, ou "evite"); "não tem problema", "sem problema", "sem medo", "não se preocupe" são permissão e retiram a frase; a conferência de ponto só conta com "não/nunca pode/deve/fique... rosado" ou "sem parte rosada/crua"; "não precisa lavar o frango cru" fica; "pré-aqueça" conta como forno (BAIXO resolvido). **(g) resolvido** (texto do designer-ux). Passos entram no contexto de risco. (d), (e), (f) seguem | Reconferência de T-224 | analista; diff não commitado sobre `080f6a9` |
| 2026-12-14 | RN-004 (pós-filtro e recusa, T-310 a T-313) | (d) referência geral sem citar a carne sem aviso; peixes/frutos do mar/ovos sem trava; (e) recusa por tema na IA só pelo prompt; (f) "carne bovina/suína moída" e "lombinho" só no backend | (d) resposta de informação em receita de risco que fala de cozimento ou tempo ganha o aviso; peixe/fruto do mar/ovo + ponto cru/mal cozido inventado pela IA sai, sem aviso automático ("menos cozimento que a receita" segue só no prompt, risco aceito); (e) recusa fixa no backend antes da IA, sem gastar cota; (f) mesmos termos no app e no backend; "lombo de bacalhau" não é porco (backend); "miolo/núcleo" fora de frase de forno; "salada/legumes crus" não é ponto da carne; negação com "medo/problema/preocupe" é permissão. Caso de borda "peixes, frutos do mar e ovos não recebem aviso automático" mantido | Aprovação do dono das recomendações do analista e do revisor-seguranca (SEC-T224-06) | DONO, 2026-12-14; diff não commitado sobre `415dfbd` |
| 2026-12-14 | RN-014 (T-238) | Só editar recusava texto vazio (sem mensagem definida) | Adicionar e editar com campo vazio/só espaços não salvam e mostram "Digite a descrição do passo." | Pedido do dono (T-238) | DONO, 2026-12-14; diff não commitado sobre `415dfbd` |
| 2026-12-14 | RN-027 (nova) | Sem regra de planos; IA ligada para todos sempre que o build tivesse `ASSISTANT_BACKEND_URL` | Gratuito (todos no lançamento) = só interpretador local, sem IA; IA só num plano pago futuro, sem divulgação até existir | Dono escolheu lançar sem IA (opção d do juridico, IA-06) e cobrar pelo Gemini | DONO (T-333); análise no fim, base `c390a3e` |
| 2026-12-14 | RN-006 | Confiança local < 0,75 → IA do backend, para todos | Só no plano pago; no gratuito nunca consulta a IA, qualquer que seja a confiança; URL configurada no build não liga a IA | Idem | DONO (T-333) |
| 2026-12-14 | RN-003 | Parte 3 (referência geral) "com IA"; "sem IA" = falha da IA | Parte 3 só no plano pago; "sem IA" = todo o gratuito; exemplos do gratuito | Idem | DONO (T-333) |
| 2026-12-14 | RN-003 (P28) | "1:30" sem unidade = 1 h 30 min sempre; pendente | Micro-ondas no próprio passo → minutos:segundos; unidade escrita manda; "micro" sozinho, fala e arredondamento da soma pendentes (proposta do analista) | Leitura errada do visor do micro-ondas | DONO (P28 b) |
| 2026-12-14 | RN-003 (P29) | Nome do alimento sozinho: recomendação pendente | Não aponta passo que não cozinha nem processa; aponta o que cozinha/processa; sem tempo → só "a receita não informa..." no gratuito | Confirmação da recomendação | DONO (P29 b) |
| 2026-12-14 | RN-004, RN-012, RN-024 | Partes da IA, limite de 60 itens do assistente e cotas valiam no uso normal | Sem efeito no lançamento; valem para o plano pago (RN-024 e P6/P27 revistas na descoberta do plano) | Consequência da RN-027 | DONO (T-333), redação do analista |
| 2026-12-15 | RN-004 (T-337) | Exclusões diferentes: lombo (de) peixes/cordeiro/carneiro/cabrito/boi/vitela/bovino; pernil de cordeiro/carneiro/cabrito; só o conector "de" | Lista única para lombo e pernil, com conector opcional de/do/da/dos/das: peixes da lista, cordeiro, carneiro, cabrito, boi, vaca, novilho, novilha, vitela, bovino | "lombo do boi", "lombo de vaca", "pernil bovino/de vitela/de boi" recebiam aviso de porco | Analista (decisão de baixo risco, DECISOES 2026-12-15). Impacto: `lib/assistant/local_recipe_interpreter.dart` (~l.2931) e `backend/src/foodSafety.js` (l.22) + testes dos dois |
| 2026-12-15 | RN-003 / RN-001 (T-338) | Sem caso de borda; "quanto tempo cozinha o arroz?" numa receita sem arroz respondia o tempo do macarrão | "A receita não fala de {X}. Os ingredientes são: {lista}." quando o alimento não aparece no título, ingredientes nem passos e não é genérico | Aplicar o exemplo da RN-001 e o "nunca citar o tempo de outro passo" | Analista (DECISOES 2026-12-15). Impacto: `lib/assistant/local_recipe_interpreter.dart` (intenção de tempo; reusar o critério da resposta "Não, essa receita não leva X", ~l.1640-1701) + testes do interpretador |
| 2026-12-15 | RN-003 (T-338, conferência) | Objeto pelo critério da "receita leva X?"; lista genérica só de termos culinários | Objeto pelo verbo de tempo ou "tempo/fogo/temperatura de X"; + nomes de prato, palavras não-alimento, infinitivo/gerúndio; comparação tolerante; exigidos: nomes de etapa (cozimento...), utensílios, "-mente"; objeto antes do verbo | Ajustes do implementador (BUG-M4-14) e falhas achadas na conferência | Analista (DECISOES 2026-12-15). Impacto: `_unknownFoodAnswer` / `_genericFoodWords` em `lib/assistant/local_recipe_interpreter.dart` (~l.1623-1687); `test/assistente_t338_alimento_fora_test.dart`; `test/assistente_reteste_m4_rn004_test.dart` (BUG-M4-13 só confere a ação) |
| 2026-12-15 | RN-003 (BUG-L50) | Sem regra para faixa; "20 a 30 minutos" já valia a ponta maior só no código | Faixa ligada por a/até/ou = um tempo; soma usa a ponta maior | Registro do comportamento (T-336) | Analista. Impacto: `_timeMentions` (~l.1975-2004); `test/testador_lote_t225_t322_bordas_test.dart` l.45-59 |
| 2026-12-15 | RN-004 (texto) | "Lacuna: plurais lombos/pernis não disparam" | Plurais disparam (BUG-L55) | Texto desatualizado | Analista |
| 2026-12-15 | RN-003 (T-338, alimento que a receita não cita) | Objeto = palavra depois do verbo de tempo + listas de palavras genéricas, processos, utensílios e advérbios que nunca disparam | Dispara só com palavra da lista fechada de alimentos comuns, em qualquer posição, e nenhum alimento da fala presente na receita; fora da lista segue o caminho normal; "quanto tempo leva X" não é pergunta de presença (BUG-L59); termos-família pendentes | Lista negra nunca fecha (BUG-L56..L58); lista fechada põe o erro no lado seguro | Analista (reconferência f533588). Impacto: `_commonFoods`, `_unknownFoodAnswer`, `_absentIngredientAnswer` (~l.1627-1673) |
| 2026-12-20 | RN-003 (T-357) | Opção (a): peixe, macarrão, porco, marisco, cogumelo, mandioca fora da lista de alimentos (nunca disparam) | Opção (b): mapa de famílias (termo geral + membros; geral presente se a receita cita membro; membro presente se cita o geral ou ele mesmo); novos gatilhos | "A receita não fala de peixe" no frango; tempo do salmão para "o peixe" | DONO ("pode seguir"). Impacto: lista abaixo |
| 2026-12-20 | RN-003 (T-284, P4) | Fogo de passo nomeado e temperatura do forno pendentes; "qual a temperatura?" sem "forno" respondia o forno de qualquer passo | Confirmados; sem "forno", no preparo, segue o passo atual (ou o passo nomeado) | Coerência com o fogo | DONO ("Pode corrigir") |
| 2026-12-20 | RN-004 (T-284) | Lista de termos pendente; bacon/toucinho/panceta lacuna; BUG-L25 em aberto | Lista confirmada; bacon/toucinho/panceta fora; "desligue o fogo" mantém o aviso | Recomendação do analista | DONO ("Pode corrigir") |
| 2026-12-20 | RN-004 (T-322) | Peixe/ovo: frase sai se nomeia o alimento (sem regra para "clara" cor) | Mesma regra, explícita; "clara(s)" só como substantivo | BAIXO 4 do analista | DONO ("Pode corrigir") |
| 2026-12-20 | RN-005 (T-283; P26) | "Próximo" sem a palavra, separando ingredientes, em aberto; "lê o passo N" pendente | Opção A: segue o modo ("lê o próximo" lê o ingrediente sem mover); "lê o passo N" só lê, confirmado | Recomendação do analista | DONO ("Pode corrigir") |
| 2026-12-20 | RN-013 (T-284, MÉDIO 6) | Quantidade inválida na importação virava "a gosto" sem aviso | Linha inteira como nome, com 0, + aviso de quantas | P7: nunca vira 0 em silêncio | DONO ("Pode corrigir") |
| 2026-12-20 | RN-017, RN-020 (T-284, P10, P20) | Casos de borda pendentes | Confirmados como no código | Recomendação do analista | DONO ("Pode corrigir") |
| 2026-12-20 | RN-025 (T-307) | Link web: proposta pendente | Seção "Como excluir sua conta" da Política, pedido pelo e-mail único do e-mail da conta | Exigência da Play | DONO ("Pode fazer") |
| 2026-12-20 | RN-028 (nova; T-237, T-239) | Diálogos do cadastro só fecham pelos botões (voltar mudo); demais fecham com toque fora | Toque fora nunca fecha; voltar fecha sem alteração; com alteração, "Descartar o que digitou?" | Voltar sem retorno; incoerência entre diálogos | DONO ("Pode corrigir"), recomendação do designer-ux |
| 2026-12-20 | RN-003 (T-357, conferência) | Mapa: peixe com "dourado" e "pintado"; bacon e linguiça só presença; "fruto do mar" sem regra na fala | "Dourado"/"pintado" fora do mapa (adjetivos); bacon e linguiça disparam (lista do T-338) e contam como porco; "fruto(s) do mar" na fala dispara como marisco | Evitar "peixe presente" em receita dourada; alinhar ao código | Analista (refinamento, sem mudar o sentido) |
| 2026-12-20 | RN-025 (T-307, juridico) | Prazo e identidade "com o juridico" | Pedido do e-mail da conta; confirmação a esse e-mail; até 15 dias da confirmação; sem resposta em 30 dias, encerra | Parecer do juridico de 2026-12-20; e-mail de contato criado (T-282) | DONO (e-mail), juridico (procedimento) |
| 2026-12-20 | RN-025 (P24, T-280) | "Outro aparelho": implementação pendente, sem prazo | Implementar antes da Play (opção a). Feito (base c5073b8 + diff): só com resposta user-not-found do servidor, ao entrar e ao voltar ao app; aviso no login; sai; apaga fotos, `contas/<uid>/` e o banco local do Firestore (único no aparelho: gravações não enviadas de outras contas também se perdem) | Eliminação (LGPD) antes do lançamento | DONO (opção a) |
| 2026-12-20 | RN-025 (P24, lacuna) | Sem regra para o SDK desconectar sozinho antes da verificação | Lacuna aceita (BAIXO): vai ao login sem limpar; cópia fica no aparelho (área privada do app) até a pessoa entrar de novo com conta que exista ou desinstalar | Firebase não informa o motivo da desconexão (excluída x senha trocada) | Analista (baixo risco); juridico confere a Política |
| 2026-12-20 | RN-003 (P28 miúdos) | "micro" sozinho, fala e arredondamento da soma: PENDENTE | "micro" sozinho conta; fala "1 minuto e 30 segundos"/"45 segundos"/"2 minutos"; soma: abaixo de 10 min em minutos e segundos (R-07), de 10 min para cima arredondada ao minuto (30 s para cima) | Recomendações do analista e do designer-ux | DONO ("ok") |
| 2026-12-20 | RN-005 (T-367 / BUG-L65) | PENDENTE: "lê o próximo ingrediente" seguia a P25 e movia o indicador; "lê o próximo, por favor" não era reconhecido | Separando ingredientes, só lê, sem mover; no modo passos, não vira "próximo passo". Código em 99b2fda. Lacunas no modo passos (move o indicador; "repete o próximo ingrediente" lê o passo) pendentes, recomendação: só ler | Recomendação do analista; coerência com P26 e T-283 | DONO |
| 2026-12-20 | RN-013 (T-369) | Ponto sempre decimal: "1.000 g" virava 1 g; "1.000,5" na importação virava nome inteiro com 0 | Ponto de milhar: ponto + grupos de 3 dígitos (parte inteira 1-3 dígitos sem 0 inicial) = milhar; com vírgula, ponto = milhar; demais pontos = decimal; formas mistas inválidas | Receita brasileira escreve "1.000 g" | Analista, implementado sob "fazer tudo"; CONFIRMADO PELO DONO em 2026-12-20. Impacto: `lib/models/quantidade.dart` `lerQuantidade` (regex e conversão); `lib/pages/cadastro_page.dart` `parseIngredienteLinha` (regex l.701 precisa aceitar "1.000,5" e "100.000"); testes de quantidade e de importação |
| 2026-12-20 | RN-005 (T-378) | "Repete/lê o ingrediente anterior" lia o passo anterior (sem regra) | Lê o ingrediente de índice atual - 1, sem mover indicador nem passo; no 1º, "Você está no primeiro ingrediente, não tem ingrediente antes dele."; todos separados → último | Espelho da T-367 | Analista, implementado sob "fazer tudo"; CONFIRMADO PELO DONO em 2026-12-20. Impacto: `lib/assistant/local_recipe_interpreter.dart` `_repeatIntent`/`_wantsReadOther`; testes do assistente (texto da fala com o designer-ux) |
| 2026-12-20 | RN-005 (T-387 / BUG-L72) | Sem regra: "repete o ingrediente do passo anterior" caía na T-378 e lia o ingrediente anterior da lista ("O ingrediente anterior é açúcar.") | "Passo/etapa" + "anterior" = passo anterior, mesmo com "ingrediente": lista os ingredientes usados no passo atual - 1 ("O passo 2 usa 3 ovos e 1 xícara de leite."), sem mover nada; passo sem ingrediente reconhecido → lê o passo; no 1º passo → texto da P17. Alternativas: (B) ler/explicar o passo anterior inteiro (P26, já traz "Para isso, use ..."), mais longa; (C) manter (descartada: resposta errada) | O "anterior" refere-se ao passo | Analista, PENDENTE DE CONFIRMAÇÃO do dono. Impacto: `lib/assistant/local_recipe_interpreter.dart` `_repeatIntent` (excluir "passo/etapa anterior" do `asksPreviousIngredient`; ramo novo antes da T-378) e `_explainStep` (extrair a lista de ingredientes do passo); `test/testador_lote_2026_12_20_baixos_test.dart` (tirar o skip do BUG-L72, testes das 3 falas e do passo 1) |
| 2026-12-20 | RN-003 (T-366 / BUG-L64) | Sem regra: "a manteiga é em temperatura ambiente?" respondia "A receita não informa a temperatura" mesmo com a linha "manteiga em temperatura ambiente" | Responde pelo ingrediente ("Sim: a receita pede ..."); outro ingrediente segue P4 | Parte 1 da RN-003: a receita traz o dado | Analista (esclarecimento). Conferência: "Sim:" em pergunta de alternativa/troca, recomendação sem "Sim:" (BAIXO, texto com designer-ux) |
| 2026-12-20 | RN-013 (T-368 / BUG-L66) | "leite \| 2" (sem unidade) não era lido como quantidade | Unidade opcional no formato com "\|"; qtd inválida preenchida conta no aviso; vazia = a gosto | P7 (nunca 0 em silêncio) e P23 (sem unidade) | Analista (esclarecimento). Bordas BAIXO (nome vazio; 4+ partes) com recomendação PENDENTE |
| 2026-12-20 | RN-025 (P24, T-372) | Sem regra para a resposta "A excluída" chegar com B já conectada | Não limpa nem avisa; cópia de A fica no aparelho (lacuna aceita BAIXO) | Limpar sairia de B e apagaria o banco local dela (P21) | Analista (lacuna aceita). Recomendação PENDENTE: limpar os arquivos por conta de A ou concluir a limpeza no próximo "Sair"; juridico confere a Política |
| 2026-12-20 | RN-005 (T-387 / BUG-L72) | "Ingrediente(s) do passo anterior": opção A PENDENTE; "passo N" fora do escopo | Opção A confirmada (código em d54110b); estendida ao passo N (formas (a) "ingrediente(s)" + passo N e (b) "o que vai/entra/usa/leva/precisa no passo N"), sem mover; bordas: fora do intervalo usa "Essa receita tem só N passos. Quer que eu leia o passo atual?"; ordem de ir ao passo continua movendo | Pergunta de informação não move (RN-005) | DONO; formas e bordas: analista. PENDENTE: "mostra/abre os ingredientes do passo N" e "ingredientes do próximo passo" (recomendações) |
| 2026-12-20 | RN-025 (Q-P24-01, T-409) | Sessão inválida chegava como `unknown` = "outro erro" = nada muda: home vazia sem aviso (PENDENTE) | `user-token-expired`, `invalid-user-token` e `unknown` com `INVALID_REFRESH_TOKEN`/`TOKEN_EXPIRED` na mensagem → sai e vai ao login com aviso de sessão expirada (texto: TEXTOS.md), sem limpar nada e sem o diálogo da RN-010; demais códigos, sem internet e tempo esgotado → nada muda; outra conta conectada, ninguém conectado ou novo login depois da conferência → ignora (T-372); mesma conta volta com tudo; outra conta segue RN-010 + P21 | Não deixar a pessoa numa home vazia; não apagar dados por falso positivo | DONO (opção b); sinais definidos pelo dono; bordas: analista |
| 2026-12-20 | RN-005 (T-387 / BUG-L77) | "Ingredientes do próximo passo": recomendação PENDENTE; código avançava ao passo seguinte e o lia | Passo atual + 1, sem mover ("O passo N usa X e Y." / "não usa ingrediente da lista. Ele diz: ..."); no último passo, "Este é o último passo, não há próximo."; vale também para "o que vai no próximo passo"; "qual o próximo passo?" sem "ingrediente" segue a P16 | Pergunta de informação não move | DONO |
| 2026-12-20 | RN-005 (T-387) | "Mostra/abre os ingredientes do passo N": recomendação PENDENTE; código movia ao passo | Lista sem mover; "mostra o passo N" sem "ingrediente" continua indo ao passo | "Ingrediente" marca pedido de informação | DONO |
| 2026-12-20 | RN-005 (T-410) | "O que vai/leva pro passo N" ia ao passo (PENDENTE) | Lista os ingredientes sem mover (também "pro próximo passo") | "O que ..." é pergunta | DONO (recomendação do analista) |
| 2026-12-20 | RN-005 (P17, texto) | "Este é o último passo, não há próximo." | "Você está no último passo, não tem passo depois dele. Quer que eu repita o passo N?" (explica/repete/lê o próximo; ingredientes do próximo passo; todos concluídos fora do preparo) | Padrão da fala do 1º passo | designer-ux; regra inalterada |
| 2026-12-20 | RN-005 (T-410 BUG-L78/L79/L81) | "Passo zero" não reconhecido; duas referências → valia a de certa forma; "o que leva a próxima etapa" não listava | "Passo zero" = fora do intervalo; vale a primeira citada (lacuna BAIXO da RN-005 cumprida); "o que leva/usa a próxima etapa" lista | Bordas já previstas na regra | Implementação, sem decisão nova |
| 2026-12-20 | RN-025 (SEC-LB-07) | Sem registro | Risco: conta excluída como token recusado não limpa; PENDENTE, decidir após T-411 | Revisor-seguranca | DONO (adiar até o teste real) |
| 2026-12-20 | RN-025 (T-409) / T-388 | E-mail vazio no login após sessão recusada; `device_*` fora das regras de backup | E-mail preenchido (`emailInicial`, só memória); `device_*` excluídos | designer-ux; BAIXO do analista | Implementação |
| 2026-12-20 | RN-018, RN-025, "Arquivos do aparelho por conta" (T-388) | Sem regra; manifesto sem `allowBackup` (backup do Android ligado por padrão) | Backup e transferência entre aparelhos desligados; troca de celular/reinstalação não traz fotos, rascunho, unidades, progresso; receitas voltam pela nuvem | Dado de conta excluída não pode voltar (LGPD); Política exata | DONO |
| 2026-12-22 | RN-025 (T-389) | Resposta "A excluída" com B conectada: nada é apagado (lacuna T-372); recomendação PENDENTE | Apaga `contas/<uid A>/` e fotos de A (antigas da pasta comum lidas do banco local); banco local, sessão de B e fila intactos; sem aviso | Eliminar o que é de A sem ferir a P21 | DONO ("pode seguir com todas as recomendações") |
| 2026-12-22 | RN-013 (T-390) | Nome vazio contava no aviso de quantidade; 4ª parte em diante descartada em silêncio | Linha só com "\|" ignorada; nome vazio = linha inteira, 0, sem aviso; partes 4+ não vazias vão ao nome com ", " | Não perder texto | DONO |
| 2026-12-22 | RN-005 (P18) | Receita só aberta: "o que faço agora?" lia o passo 1 e mudava para o modo passos; separando ingredientes, PENDENTE | Receita só aberta: lê o passo atual (1 sem nada concluído) sem mudar o modo; separando ingredientes: fala atual mantida | Pergunta não começa o preparo | DONO |
| 2026-12-22 | RN-003 (T-225), RN-005 ("em seguida", T-367), RN-013 (fala), RN-016, RN-027 (PP-08) | PENDENTE DE CONFIRMAÇÃO | Confirmados como no código | Recomendações do analista | DONO |
| 2026-12-22 | RN-025 (T-281/S-02, SEC-LB-09, SEC-LB-10, T-411, TCC) | Restrição "Firebase intocável até o TCC"; S-02 adiado sem registro de risco; SEC-LB-09/10 sem decisão | TCC concluído (restrição acabou; projeto real só com OK do dono); sem Cloud Function no lançamento (risco aceito, rever com o T-041); SEC-LB-09/10 aceitos; T-411 antes de publicar | Decisões do dono | DONO |

### Impacto — lote do dono de 2026-12-22 (base `4574793`)
Código e testes (implementar agora):
- **T-389** · `lib/widgets/auth_gate.dart` (~l. 96, ramo T-372: hoje ignora) → chamar uma limpeza parcial nova em
  `lib/data/exclusao_conta.dart` (sem `signOut`, sem `esvaziarFila`, sem `apagarBancoLocal`): fotos citadas pelas
  receitas de A lidas só do cache (`apagarFotosDaConta(uid: A)`) + `ArquivosDaConta.apagarDaConta(A)`. Testes: B
  conectada mantém `contas/B/`, receitas e sessão; `contas/A/` e foto antiga de A somem; nenhum aviso. Borda "ninguém
  conectado": recomendação do analista igual (sem decisão do dono).
- **T-390** · `lib/pages/cadastro_page.dart` `_importarReceitaTexto` (~l. 721, `split('|')`): ordem dos itens 1 a 4 da
  RN-013; testes com os exemplos da regra ("| 2 | xícara", "| abc | g", "|  |", "leite | 2 | xícara | morno",
  "ovos | 3 | | grandes", "leite | abc | xícara | morno" conta 1 no aviso).
- **P18** · `lib/assistant/local_recipe_interpreter.dart` (`current_step`, ~l. 467; fala de l. 2939 fica): com a
  receita só aberta, ler o passo sem trocar o modo (como o `explain_step` da P16); conferir onde a página troca o modo
  ao receber `current_step`. Teste: receita aberta, "o que faço agora?" → passo 1 lido, modo inalterado.
Fora do código (dono/agentes): Política (juridico confere textos (a)/(b)/(c) do T-391 e T-373; publicação ADR-004);
"Mozart Labs" na ficha da Play; T-411 no celular real antes de publicar (fecha a SEC-LB-07); pré-Play (passo 8).
TCC concluído: deixam de valer o roteiro do dia do TCC (backend local, `adb reverse`, `scrcpy`) e o T-227 (e2e com IA
para a demonstração; volta só na descoberta do plano pago); T-197 vira revogar a chave do Gemini no AI Studio
(manual, dono; não é regra). Voltam para a fila: T-198 (restringir chaves do Firebase no GCP; mexe no projeto real →
OK do dono) e T-042 (App Check; registrar em modo monitoramento pode ser preparado, bloqueio ligado só com OK do dono).

### Impacto — T-387 (passo N) e T-388 (2026-12-20)
- T-387: `lib/assistant/local_recipe_interpreter.dart` `_asksPreviousStepIngredients`/`_previousStepIngredientsIntent`
  (l. 650-666) generalizados com `_findStepReference` (l. 501); ordem em l. 99-100 mantida (antes do
  `_stepReferenceIntent`); conferir que a lista geral de ingredientes não captura antes. Testes novos por forma e borda;
  `test/testador_lote_2026_12_20_baixos_test.dart` (BUG-L72). Sem mudança no `backend/src/prompt.js` (sem IA no
  lançamento, RN-006). Sem tela nova.
- T-388: `android/app/src/main/AndroidManifest.xml` (`android:allowBackup="false"`, `android:fullBackupContent` e
  `android:dataExtractionRules` com `res/xml/` novos excluindo `cloud-backup` e `device-transfer`). Política
  (`docs/juridico/POLITICA-PRIVACIDADE.md` item 2, l. 95): incluir a frase do parecer (c) "Desligar" (juridico,
  PARECERES 2026-12-20); `DADOS-PESSOAIS.md` D6/D7 e CHECKLIST J-29 (juridico). Tela de login
  (`lib/pages/login_page.dart` l. 145, "Entre para ver suas receitas em qualquer aparelho.") é verdadeira para as
  receitas, mas as fotos não vão; tela de exclusão (`excluir_conta_page.dart`) coerente. Sem texto de ajuda no app que
  prometa backup.

### Conferência — T-387 (passo N) e T-388 (2026-12-20, diff sobre `d54110b`)
- T-388: implementado conforme a regra (manifesto + `res/xml/backup_rules.xml` + `res/xml/data_extraction_rules.xml`).
  BAIXO: domínios `device_*` (armazenamento protegido do aparelho) não listados no `device-transfer`; o app não usa
  esse armazenamento hoje.
- T-387 passo N: implementado; "mostra/abre" e "próximo passo" ficam como hoje (pendentes). MÉDIO: `_findStepReference`
  também devolve passo 1 para "do começo/do início/desde o começo/do zero/começar de novo/recomeçar", então "lê os
  ingredientes do começo" passa a responder "O passo 1 usa ..."; MÉDIO (anterior ao diff, agora com outra resposta
  errada): cozinhando, "repete/lê o segundo ingrediente" casa com o `withArticle` e vira passo 2. BAIXO: testes sem
  "passo três"/"terceiro passo", N = passo atual, "passo zero", 1 passo (singular) e "vai para o passo 3 e lê os
  ingredientes"; comentário "PENDENTE DE CONFIRMAÇÃO" desatualizado na l. 650 do interpretador e l. 143 do teste.
- Registrada a questão Q-P24-01 (RN-025/P24, sessão inválida = `unknown`), PENDENTE do dono.

### Impacto — Q-P24-01 (T-409) e T-387 "próximo passo"/"mostra" (2026-12-20, decisões do dono)
- T-409: `lib/data/auth_service.dart` `contaExcluida` (l. 162-177) devolve só bool (`user-not-found`); passar a
  devolver 3 resultados (existe / excluída / sessão inválida) pelos sinais da RN-025 "Sessão expirada"; log só do
  código. `lib/widgets/auth_gate.dart` `_verificarConta` (l. 77-106): ramo novo que sai sem `aoContaExcluida`, sem
  limpar e sem o diálogo da RN-010, com o aviso no login (`avisoDoLogin`) e anúncio ao TalkBack; guarda da T-372
  (l. 85) também para `_uid == null` e para novo login depois do início da conferência. `FakeAuthService`
  (`test/fakes.dart`) e testes do auth_gate: os 3 sinais, `unknown` sem o texto, sem internet, timeout, outra conta,
  nova entrada na mesma conta (arquivos e progresso intactos). Texto: `docs/design/TEXTOS.md` (designer-ux).
  Juridico: sem dado novo; Política sem mudança (nada é apagado nem retido além do já descrito).
- T-387: `lib/assistant/local_recipe_interpreter.dart` `_findStepReference` (l. 501; tratar "próximo/seguinte" +
  passo/etapa como atual + 1, ou P16 fora do preparo) e `_asksStepIngredients`/`_previousStepIngredientsIntent`
  (l. 669-700; tirar "mostra/abre" do bloqueio quando há "ingrediente"; l. 625 mantém "mostra" sem "ingrediente"
  movendo); conferir a ordem com a P16 (`next_step`) e a T-367. Testes: tirar o skip do teste do BUG-L77 (testador; o ID não
  aparece em `test/`, procurar "próximo passo" nos testes do lote) e incluir em `test/assistente_lote_2026_12_20_test.dart` os casos "mostra os ingredientes do passo 3" (não move), "mostra o passo
  3" (move), "qual o próximo passo?" no preparo (avança, P16), último passo.

## Análise de impacto — 2026-12-20 (lote do dono: T-357, T-283, T-284, T-307, T-322, T-237, T-239)
Base: código lido em 2026-12-20 (`main` do Livro). Detalhe de cada item na lista de implementação devolvida ao agente
principal; resumo:
- `lib/assistant/local_recipe_interpreter.dart`: `_commonFoods` + mapa de famílias em `_unknownFoodAnswer`
  (~l.1631-1677; reaproveitar a lista da T-337 para lombo/pernil); `_temperatureAnswer` (~l.2334-2383, fala sem
  "forno" no preparo); `_repeatIntent`/`_wantsReadOther` (~l.645-661, "lê o próximo" separando ingredientes).
- `lib/pages/cadastro_page.dart`: `_importarReceitaTexto` (~l.699-733 e aviso ~l.819) contar quantidades inválidas;
  `_abrirDialogo` (~l.986-1005) e os 5 diálogos (voltar com/sem alteração).
- `lib/main.dart` `_sair` (l.225) e `lib/pages/recipe_details_page.dart` `_mostrarInfoAssistente` (l.465):
  `barrierDismissible: false`.
- `backend/src/foodSafety.js` `RISKY_OTHER` (l.58-59): "clara(s)" só substantivo; membros novos da família peixe/marisco.
- Testes: `test/assistente_t338_alimento_fora_test.dart`, `test/assistente_bordas_p4_p15_p16_p26_test.dart` (BUG-L25
  sem skip, exigindo o aviso), `test/dialogo_so_fecha_pelos_botoes_test.dart` (voltar muda de comportamento),
  testes de importação do cadastro e do backend (`foodSafety`).
- Sem código: T-307 (Política já tem a seção; faltam e-mail T-282, aceite do ADR-004, publicação), T-359.
- Textos com o designer-ux: "Descartar o que digitou?" e botões (RN-028); aviso de quantidade inválida (RN-013);
  "O próximo ingrediente é ..." (RN-005).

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

## Análise de impacto — 2026-12-13 tarde (decisões P1 a P17)
Base: commit `2918101`. Linhas aproximadas (conferir antes de editar). Nada foi alterado no código por esta análise.
Tamanho: P (até ~1 h, 1 arquivo), M (2 a 4 arquivos ou lógica nova), G (fluxo novo, várias camadas).
Todo item: testador depois; analista em conferência quando a RN mudar.

| Dec. | RN | Arquivo / função | O que muda | Tam. | Quem mais entra |
|---|---|---|---|---|---|
| P1 | RN-025 | `lib/data/auth_service.dart`: `AuthService` (l. 43-55) + `FirebaseAuthService` (l. 58-85); `test/fakes.dart` `FakeAuthService` | `deleteAccount(senha)`: reautenticar com e-mail/senha (`reauthenticateWithCredential`), depois `user.delete()`; mapear `wrong-password`/`invalid-credential`, `too-many-requests`, `network-request-failed`, `requires-recent-login` | G (conjunto) | revisor-seguranca (auth), designer-ux, juridico (textos, retenção, Política), testador (emuladores) |
| P1 | RN-025 | `lib/data/receita_repository.dart`: novo `deleteAll()` (perto de `delete`, l. 169) | Ler todas as receitas **do servidor** (não do cache), guardar os caminhos de foto local (`isFotoLocal`, l. 89), apagar em lote e **esperar a confirmação** (exceção consciente à convenção "gravar sem await": aqui o servidor precisa confirmar antes de apagar a conta) | M | idem |
| P1 | RN-025 | `lib/widgets/appbar_customizado.dart` (menu, l. 65-87, hoje só "Sair") e `lib/main.dart` (`_sair`, l. 178; passar `aoExcluirConta` como `aoSair`, l. 262); tela/diálogo novo de confirmação com senha | Item "Excluir conta"; checar internet antes; orquestrar a ordem da RN-025 (senha → receitas → conta → arquivos locais → login) | M | designer-ux (fluxo e textos) |
| P1 | RN-025 | `lib/pages/cadastro_page.dart` (`rascunho_receita.json` l. 77, `unidades_salvas.json` l. 185) e o arquivo de progresso da P12 | Apagar os arquivos locais na exclusão (centralizar os nomes num lugar só para a exclusão achar todos) | P | — |
| P1 | RN-025 | Página web de exclusão (fora do app) | Formato e hospedagem (plano Spark, sem Cloud Functions), link na ficha da Play e na Política | M | **arquiteto-solucoes** (decide), **juridico** (texto, prazo) |
| P2 | RN-006..024 | — | Só confirmação; sem código | — | — |
| P3 | RN-004 | `backend/src/prompt.js` | Já cumpre ("não cite temperatura interna em graus", testado em `backend/test/prompt.test.js` l. 42-45); só tirar do prompt qualquer "enquanto" que sugira temporário, se houver | P | — |
| P4 | RN-003 | `lib/assistant/local_recipe_interpreter.dart` `_temperatureAnswer(u, {onlyStep})` (l. 2117); `backend/src/prompt.js` regra 3 | Passo-alvo sem fogo/temperatura → "A receita não informa o fogo (a temperatura) para o passo N." com `confidence: medium` (vai à IA); nunca citar o de outro passo. Mesma estrutura da correção M4 de `_timeAnswer` | M | revisor-seguranca (prompt da IA; revisão curta, junto com P15-P17) |
| P5 | RN-005 | `backend/src/contract.js` `normalizeModelOutput` (l. 138-149); `lib/assistant/recipe_assistant_service.dart` `_intentFromBackendJson` (l. 365 e l. 396-422: o *fallback* `firstPending` também não pode valer para ação de informação); interpretador: `ingredient_info` (l. 899, l. 1496) e `explain_step` na separação (l. 686) | Ação de informação → `ingredientIndex` nulo. `recipe_details_page.dart` `_applyAssistantIntent` (l. 668-672) já ignora nulo | P | testes em `backend/test/contract-rn005.test.js` e no serviço |
| P6 | RN-012 | Se (b): `backend/src/contract.js` l. 65-66 (60 → 200) e `backend/src/app.js` l. 14 (`limit: '64kb'`, insuficiente para 200 × 2.000). Se (a): `receita_repository.dart` (constantes, `problemaNaReceita`) + `firebase/firestore.rules` (l. 29 e ingredientes) + testes das regras | Depende do arquiteto | P | **arquiteto-solucoes** (custo de tokens, tamanho do pedido); publicar regras do Firestore = deploy, perguntar ao dono |
| P7 | RN-013 | `lib/pages/cadastro_page.dart`: editar ingrediente l. 497, adicionar l. 1321, formato "\|" da importação l. 662 | Função única de leitura da quantidade: `replaceAll(',', '.')`, vazio → 0, inválido → erro no campo (validador), sem salvar | P | designer-ux (texto do erro) |
| P8 | RN-013 | `lib/pages/recipe_details_page.dart` `_loadRecipeDetails` (l. 189-192, monta `'${quantidade} ${unidade} de ${nome}'`); `cadastro_page.dart` (texto do campo na edição, l. 368, e a lista de ingredientes) | Função única de formatação (0 → "nome a gosto"; inteiro sem ".0"). **Atenção:** essas mesmas strings alimentam o assistente; testar que ele continua falando "a gosto" e lendo as quantidades | P/M | designer-ux (revisão da tela); testador (assistente) |
| P9 i | RN-020 | `cadastro_page.dart` `Cadastro` (l. 15-18: novo parâmetro de categoria inicial) e `_carregarCategorias` (l. 176); `lib/pages/categoria_page.dart` l. 117 (passar `widget.categoriaId`) | "+" da categoria abre com ela. "+" da tela inicial (`appbar_customizado.dart` l. 53, rota `/cadastro` em `main.dart` l. 68) espera a pergunta 20 | P | — |
| P9 ii | RN-016 | `cadastro_page.dart` `_importarReceitaTexto` (l. 720-728, `orElse: () => _categorias.first`) | Desconhecida → manter `_categoriaId` atual + aviso (SnackBar) | P | designer-ux (texto) |
| P9 iii | RN-016 | `cadastro_page.dart` `parseIngredienteLinha` (l. 644, `lastIndexOf(' de ')`) | `indexOf(' de ')`; unidades compostas conforme pergunta 19 | P | — |
| P10 | RN-017 | `cadastro_page.dart` `initState` (l. 59-64) → `_recuperarRascunho` (l. 90) e `_apagarRascunho` (l. 119) | Se houver rascunho, diálogo "Continuar o rascunho?" (Continuar / Descartar) antes de restaurar. Cuidado: hoje o restauro também serve à volta da câmera quando o sistema mata o app (`_recuperarDeLostData`); nesse caso **não** perguntar, restaurar direto | P/M | designer-ux (diálogo) |
| P11 | RN-021 | `lib/data/receita_repository.dart` `getAll` (l. 127-128, `orderBy('titulo')`) | Ordenar no app depois de ler: chave = nome sem acento e em minúsculas; empate pelo nome original. (O Firestore não ordena assim) | P | — |
| P12 | RN-023 | `recipe_details_page.dart` (`_loadRecipeDetails` l. 206-214, que hoje zera tudo; pontos que mudam `_ingredientChecked`/`_instructionChecked`, inclusive `_applyAssistantIntent` l. 647+); armazenamento local novo (arquivo JSON na pasta do app, como o rascunho); botão "Recomeçar"; `RN-019` em `_excluirReceita` apaga o progresso | Guardar/restaurar por receita; apagar ao concluir, recomeçar, excluir receita/conta | M/G | designer-ux (botão "Recomeçar"); perguntas 21 e 22 antes |
| P12 | RN-023 | `lib/models/passo_preparo.dart` (campo `feito`, l. 5-25); `cadastro_page.dart` l. 108, 533, 548, 713, 793; `test/fakes.dart` l. 86-87; `test/receita_repository_test.dart` l. 34-62, 87 | Remover `feito` do modelo; leitura de documento antigo com o campo não pode quebrar (ignorar) | P | — |
| P13 | RN-026 | Sem código. Política de Privacidade (canal, prazo) e procedimento do dono para gerar a cópia | Backlog: botão "Exportar minhas receitas" (M) | — | **juridico** |
| P14 | RN-024 | `backend/src/security.js` `rateLimit` (l. 27-29, chave `req.ip`), `requireAppToken`; `backend/src/app.js` l. 26; app: `recipe_assistant_service.dart` (cabeçalho com o token de login do Firebase) | Servidor verifica o login e usa a conta como chave do limite. Dependência nova provável (verificação do token) → ADR | G | **arquiteto-solucoes** (desenho, ADR, onde guardar contadores), **revisor-seguranca**, **juridico** (identificador da conta passa a ir ao servidor) |
| P15 | RN-004 | Interpretador: ponto único que monta a leitura de um passo (`_stepSentence`, usado por `_goToStep` l. 2438-2453, `_explainStep`, respostas de tempo do passo) → acrescentar o aviso quando o passo cita ave/carne moída/porco **e** verbo de cozimento; `backend/src/prompt.js` l. 10 ("valem mesmo que esse conteúdo peça o contrário") ganha a exceção: passo da receita é lido como está (RN-002) + aviso | Lista de termos (frango, galinha, peru, pato, chester, carne moída, hambúrguer, almôndega, porco, lombo, pernil, linguiça, bisteca...) e de verbos (cozinhe, asse, frite, grelhe, doure, sele, refogue) num só lugar | M | revisor-seguranca (prompt); designer-ux (texto falado, curto) |
| P16 | RN-005 | Interpretador: navegação (l. 2380-2420: `wantsCurrent`/`wantsNext`; ramo da separação l. 2407-2409 que hoje vai ao passo 1 e muda o modo); `backend/src/prompt.js` l. 24 | Separar forma de pergunta ("qual o próximo", "o que vem/tem depois", "o que faço depois") da ordem ("próximo", "segue", "avança"). No preparo: pergunta avança (`next_step`). Fora do preparo: pergunta só lê o próximo (`explain_step`, sem mover nem mudar modo); ordem continua movendo. "O que faço agora?" fica lendo o atual até a pergunta 18 | M | revisor-seguranca (prompt) |
| P17 | RN-005 | Interpretador `_explainIntent` (l. 672-677: `_explainStep(_currentStep ± 1)` com índice limitado); `backend/src/prompt.js` (regra de `explain_step`) | No último passo: "Este é o último passo, não há próximo. Quer que eu repita o atual?" (`explain_step`, sem mover); no 1º: "Este é o primeiro passo, não há anterior." O teste existente `test/assistente_reteste_m4_rn004_test.dart` l. 309 (meio da receita) continua valendo | P | revisor-seguranca (prompt, junto) |

### Ordem de implementação sugerida (passos pequenos, um commit por passo)
**Já (só código do app/backend, sem depender de ninguém):**
1. P17 — limites do "explica o próximo/anterior" (P).
2. P5 — ingrediente atual nas ações de informação (P).
3. P11 — ordem alfabética (P).
4. P7 — vírgula e erro na quantidade (P).
5. P8 — "a gosto" e sem ".0" na tela (P/M), com teste do assistente lendo as novas strings.
6. P9 ii e P9 iii sem unidades compostas (P); unidades compostas depois da pergunta 19.
7. P9 i para o "+" da página da categoria (P); "+" da tela inicial depois da pergunta 20.
8. P10 — "Continuar o rascunho?" (P/M), sem perguntar na volta da câmera.
9. P4 — fogo/temperatura do passo sem o dado (M).
10. P16 — "qual o próximo?" (M), sem a parte "agora" até a pergunta 18.
11. P15 — aviso de cozimento na leitura do passo + exceção no prompt (M).
    Passos 1, 2, 9, 10 e 11 tocam o prompt/contrato da IA: uma revisão do revisor-seguranca para o lote.
12. P1, parte do app — exclusão de conta no app (G), em 3 passos: (a) `deleteAccount` + `deleteAll` + testes com
    emuladores; (b) tela/menu com o designer-ux; (c) limpeza dos arquivos locais. Pode começar já; textos finais e
    publicação dependem do juridico.
13. P12 — progresso no aparelho (M/G), depois das perguntas 21 e 22; remoção do `feito` pode ir antes (P).
**Depende de outro agente:**
14. P6 — arquiteto-solucoes confirma custo/tamanho → passo P no backend (ou nas regras do Firestore + deploy com o dono).
15. P14 — limite por conta: arquiteto-solucoes (ADR) → revisor-seguranca → juridico → código (G).
16. P1, página web de exclusão: arquiteto-solucoes (formato/hospedagem) + juridico (texto, prazo) → link na ficha da
    Play e na Política de Privacidade.
17. P13 — juridico (canal e prazo na Política); botão de exportação no backlog.
**Bloqueante para publicar na Play Store:** 12 e 16 (exclusão de conta), 17 (canal LGPD na Política). P15 é
segurança alimentar: recomendado antes de publicar.

### Riscos sinalizados
- **Firebase intocável até o TCC:** a exclusão de conta acrescenta código e não remove login nem configuração. Riscos:
  (1) testar contra o projeto real `livro-de-receitas-97927` e apagar a conta usada na apresentação — testar só nos
  emuladores (`USE_FIREBASE_EMULATOR=true`) ou com conta de teste; (2) não alterar `firebase_options`, `google-services`
  nem as regras publicadas para essa funcionalidade (as regras atuais já permitem o dono apagar as receitas, l. 35);
  (3) nenhum deploy de regras sem perguntar.
- **Ordem da exclusão:** apagar a conta antes das receitas deixa dados órfãos na nuvem que ninguém consegue apagar
  pelo app (violação da LGPD). O teste precisa cobrir a falha entre os dois passos.
- **Rascunho e unidades não são por conta** (pergunta 21): dado de uma conta aparece em outra no mesmo aparelho.
- **P16 "o que faço agora?"** pode fazer pular passo (pergunta 18).
- **P8** muda as strings que o assistente lê; regressão possível nas falas de quantidade.

## Análise de impacto — 2026-12-13 noite (decisões P18 a P27; só o que muda em relação à análise da tarde)
Base: commit `4b49702`. Linhas aproximadas. Nada foi alterado no código por esta análise.

| Dec. | RN | Arquivo / função | O que muda em relação à tarde | Tam. | Quem mais entra |
|---|---|---|---|---|---|
| P18 | RN-005 | `local_recipe_interpreter.dart` (navegação, l. 2380-2420); `backend/src/prompt.js` l. 24 | Nada a implementar: "o que faço agora?" continua em `current_step`. No passo 10 da ordem (P16), teste garantindo que "agora" não avança e que o prompt não o lista entre as falas que avançam | — | — |
| P19 | RN-016 | `cadastro_page.dart` `parseIngredienteLinha` (l. 644) | Antes do `indexOf(' de ')`: casar a lista fechada logo após a quantidade, sem acento/maiúsculas, e exigir " de <nome>" depois; senão, primeiro " de ". Testes com os 3 exemplos da RN-016 | P | — |
| P20 | RN-020 | `cadastro_page.dart` `_carregarCategorias` (l. 176) e `_importarReceitaTexto` (l. 720-728); rota `/cadastro` (`main.dart` l. 68, `appbar_customizado.dart` l. 53) | Sem categoria de origem → `_categoriaId` nulo (deixa de cair em Bebidas). Aviso da P9 ii com nenhuma categoria selecionada usa "Selecione uma categoria" | P | designer-ux (texto do aviso) |
| P21 | RN-013, RN-017, RN-023, RN-025 | `cadastro_page.dart` (`rascunho_receita.json` l. 77, `unidades_salvas.json` l. 185) e o arquivo de progresso da P12 | Arquivos por conta (ex.: subpasta por `uid`), centralizando os nomes num lugar só (já pedido na P1). Arquivos antigos sem conta: **proposta** do analista, atribuí-los à conta logada na 1ª abertura após a atualização (hoje há 1 conta por aparelho); se o dono preferir, descartar | M | testador (troca de conta no mesmo aparelho) |
| P22 | RN-023 | Dentro do item P12 (`recipe_details_page.dart`, `_loadRecipeDetails` l. 206-214, `_applyAssistantIntent` l. 647+) | Registro guarda 4 campos (marcações de ingredientes e de passos, passo atual, modo) + uma "impressão" das listas (nome/quantidade/unidade dos ingredientes e texto dos passos, na ordem); ao abrir, impressão diferente → descarta. Passo atual e modo também mudam pelo assistente: gravar nesses pontos | +P sobre o M/G da P12 | — |
| P23 | RN-013 | Mesma função de formatação da P8 e mesma função de leitura da P7 | Vírgula decimal na saída; sem unidade → "<qtd> <nome>"; negativo = inválido. Conferir se o interpretador lê números dessas strings (ex.: perguntas de quantidade) e continua certo com "1,5" | P (dentro de P7/P8) | testador (falas de quantidade); designer-ux (texto do erro) |
| P24 | RN-025 | `auth_gate.dart` / `auth_service.dart` (renovação do login: conta inexistente, ex. `user-not-found`/`user-token-expired`), `firebase_setup.dart` (cópia local do Firestore), arquivos por conta (P21) | Novo: ao detectar conta inexistente, sair, apagar cópia local e arquivos da conta, voltar ao login com "Sua conta foi excluída.". Testar nos emuladores | M | revisor-seguranca (auth), juridico (Política), designer-ux (texto); arquiteto se a limpeza do cache exigir decisão (ver risco) |
| P25 | RN-005 | `backend/src/contract.js` (`INFO_ONLY_ACTIONS`, `normalizeModelOutput` l. 138-149); `recipe_assistant_service.dart` (l. 365, 396-422) | Nada novo; na P5, **não** incluir `next_ingredient`/`missing_ingredients` entre as ações que zeram `ingredientIndex`. Teste das duas falas mudando o indicador | — | — |
| P26 | RN-005 | `local_recipe_interpreter.dart`: ramo do "repete" (l. 618-632; l. 631-632 hoje faz `_goToStep(previous_step)`), referência de passo no preparo (l. 512-527: "repete/lê/leia/fala o N" e "... para o N"); `backend/src/prompt.js` (regra do repeat/explain) | "Repete/lê o anterior/próximo/o N" → `explain_step` sem mover, com os limites da P17; "vai/volta/pula" continuam movendo | P/M | revisor-seguranca (prompt; entra no lote dos passos 1, 2, 9, 10, 11) |
| P27 | RN-012 | Só se o arquiteto não confirmar a P6: `firebase/firestore.rules` (na atualização, aceitar até 200 se o documento salvo já tem mais de 60) e `receita_repository.dart` `problemaNaReceita` (receber o tamanho original) | Regra de servidor diferente para criação e atualização + testes das regras. Publicar regras = deploy, perguntar ao dono | M | arquiteto-solucoes |

**Ordem (ajuste da lista da tarde):** passos 6 e 7 ficam completos (P19 e P20 entram neles); passo 10 sem pendência
(P18 = só teste); P26 entra no passo 10 (mesma área do interpretador); passo 13 (P12) desbloqueado, já com P21 e P22;
P24 vira o passo 12(d), depois de 12(c) e da separação por conta (P21); P23 vai junto dos passos 4 e 5.

**Riscos novos:**
- **Cópia local do Firestore é única no aparelho** (não por conta). Apagá-la (exclusão da conta, P1 e P24) também
  apaga a cópia de outras contas do mesmo aparelho e possíveis alterações não enviadas delas (caso "Sair mesmo
  assim", RN-010). As receitas voltam da nuvem no próximo login; o risco é só o pendente não enviado. Decisão técnica
  (apagar tudo × apagar só os documentos da conta) com o arquiteto-solucoes; não muda a regra.
- **P22 apaga progresso em edição pequena** (corrigir uma vírgula no passo zera o preparo): comportamento decidido;
  registrar no teste para não virar "bug" depois.

## Análise de impacto — 2026-12-14 (RN-027 lançamento sem IA; P28; P29)
Base: commit `c390a3e`. Linhas aproximadas. Nada foi alterado no código por esta análise.

### Código para o lançamento (agora)
| # | RN | Arquivo / função | O que muda | Sev. | Quem mais entra |
|---|---|---|---|---|---|
| L1 | RN-006, RN-027 | `lib/assistant/recipe_assistant_service.dart` `interpretWithContext` (l. 206-241), `resolveBackendUrl` (l. 105) | Trava de produto: IA desligada por padrão (ex.: `const bool.fromEnvironment('ASSISTANT_AI_ENABLED', defaultValue: false)` ou futura verificação do plano). Desligada → devolve sempre a resposta local e **nunca** chama `_callBackend`, mesmo com URL no `app.env` ou `--dart-define`. Teste: URL configurada + trava desligada → nenhuma chamada HTTP (o `_client` estático precisa ser injetável no teste) | BLOQUEANTE | testador; revisor-seguranca |
| L2 | RN-027 | `pubspec.yaml` l. 39 (`assets/config/`) e `lib/main.dart` l. 24-25 (`dotenv.load`) | O `app.env` do PC de quem compila entra no APK/AAB se existir (com `ASSISTANT_APP_TOKEN`). Build de lançamento não pode empacotar URL nem token: tirar `assets/config/` dos assets (dev passa a usar `--dart-define`) ou checagem no build que falha se o arquivo existir | ALTO | revisor-seguranca; arquiteto (decisão técnica) |
| L3 | RN-006 | `recipe_assistant_service.dart` `interpretAlternatives` (l. 169-186) | Sem IA, hoje usa a 1ª transcrição mesmo que outra alternativa tenha confiança local maior (até 0,6). Recomendação técnica: sem IA, escolher a alternativa de maior confiança local (empate → a 1ª). Não muda regra | BAIXO | testador |
| L4 | RN-003, RN-006 | `local_recipe_interpreter.dart` (confiança `medium` em l. 1935-1946, 2062-2068, 2132-2141, 2218, 2284-2289) | **Nada a mudar**: o texto local de confiança média ("A receita não informa...") já é a resposta final sem IA. Limiar 0,75 e confianças ficam para o plano pago. Opcional: comentários "vai para a IA" → "plano pago (RN-027)" | — | — |
| L5 | RN-027 | `local_recipe_interpreter.dart` `_contextHint` l. 2776 ("Pode me perguntar o que quiser sobre a receita.") | Sem IA, promete mais do que o modo local cobre. Não cita IA. Designer-ux decide se troca (ex.: "Pode me perguntar sobre os ingredientes, as quantidades e os passos.") | BAIXO | designer-ux |
| L6 | RN-003 (P28) | `local_recipe_interpreter.dart` `_timeMentions` l. 1903-1909; `_formatMinutes` l. 2237-2244 | Já existe `\bmicro ?ondas\b` no texto do passo. Falta/conferir: (a) "micro" sozinho (se o dono confirmar); (b) a troca gera "1 minutos e 30 segundos", "0 minutos e 45 segundos", "2 minutos e 00 segundos", que aparecem na fala ("Neste passo são ...", "A receita indica ...") → singular e zeros omitidos; (c) unidade escrita manda: "1:30 h" no passo de micro-ondas hoje vira minutos e segundos; "1:30 min" fora do micro-ondas vira "1h30 min" (conferir como o `_timePattern` lê); (d) `_formatMinutes`: "1 minutos" (singular) e total < 1 min → segundos | MÉDIO | testador (casos da RN-003); designer-ux (redação) |
| L7 | RN-003 (P29) | `local_recipe_interpreter.dart` l. 2171-2176 e 2199-2209 (`_processes`, `foodOnly`) | **Já implementado** como a opção (b) no T-225. Só confirmar testes dos dois exemplos da RN-003 e atualizar comentários (P29 decidida) | — | testador |
| L8 | RN-003, RN-006 | `test/assistente_sem_info_vai_para_ia_test.dart` | Continua válido (limiar do plano pago). Acrescentar teste do gratuito: receita sem tempo → resposta final "A receita não informa um tempo específico." sem backend. Renomear descrições "consulta a IA" → "plano pago" | BAIXO | testador |
| L9 | — | `docs/ASSISTENTE_DE_VOZ.md` l. 39-47, `README.md` l. 86, `CLAUDE.md` do projeto ("IA opcional via `backend/`"), `docs/testes/PLANO.md` l. 8 | Dizer que a IA está desligada no lançamento (RN-027) e só volta com o plano pago | BAIXO | gestor-progresso / dev |

Telas: nenhuma string de interface em `lib/` cita IA, Gemini ou plano (grep de 2026-12-14); não há aviso de IA nem
"Relatar resposta" a remover. Backend (`backend/`) fica no repositório, sem hospedagem nem uso no lançamento.

### Jurídico, Play e arquitetura (encaminhar)
- **juridico**: `docs/juridico/POLITICA-PRIVACIDADE.md` l. 35-48 (envio ao Gemini, respostas de IA, idade), l. 59
  (relatos), l. 64 e 66 (Google Gemini, OpenAI), l. 70 e 79 (transferência e retenção ligadas à IA) saem da versão
  do lançamento; `CHECKLIST.md` J-09, J-10, J-11, J-18, J-19, J-20 e a parte de IA de J-14/J-15/J-21 passam a "não se
  aplica no lançamento (opção d)"; `AVALIACAO-T200-IA.md`: registrar a opção (d) e mover IA-02..IA-07, IA-10, IA-13 e
  textos T1-T6 para o plano pago; `DADOS-PESSOAIS.md` D9 e D13 inativos. Conferir se a Política ainda cobre o
  reconhecimento de voz do aparelho (o áudio pode ir ao serviço do Google/fabricante, sem relação com o backend).
- **Ficha da Play / Play Console**: não citar IA nem plano pago (o T6 não é usado); "Compras no app: não"; no
  questionário de conteúdo/IA, o app não gera conteúdo com IA; Segurança dos dados sem "texto enviado à IA".
  Conferência final no passo 8 (revisão pré-Play).
- **arquiteto-solucoes**: backend não precisa de hospedagem no lançamento (`ARQUITETURA.md`, `CUSTOS.md`, `OPERACAO.md`;
  ADR-002 e ADR-003 ficam para o plano pago); P6/P27 (RN-012) e P14 (RN-024) suspensas até a descoberta do plano;
  escolha técnica da trava L1/L2.

### Plano pago (módulo futuro)
Não tem regra além da RN-027. Perguntas PP-01 a PP-11 em `DECISOES.md`. Pré-requisitos já conhecidos quando o plano
for ligado: tudo do "O que fazer antes de lançar (com a IA ligada)" do `AVALIACAO-T200-IA.md` (relato no app, aviso de
IA, `safetySettings`, backend hospedado com HTTPS e conta de teste para a Play, Política e Termos), mais a cobrança pela
Google Play Billing com verificação no servidor.
