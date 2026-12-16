# Decisões de produto — Livro de Receitas
Decisão técnica (stack, nuvem) = ADR em `../../../../.harness/memory/architecture-decisions/` e no `CLAUDE.md` do
projeto. Aqui ficam as decisões de produto (fonte entre parênteses). Perguntas abertas no fim.

| Data | Decisão | Motivo | Alternativas descartadas |
|---|---|---|---|
| 2026-12-07 | Assistente dá a referência geral da culinária, como sugestão, quando a receita não informa tempo, temperatura ou ponto; sem IA, só diz que a receita não informa (RN-003, RN-006) | Pedido do dono: "a receita não informa" não ajuda quem está cozinhando | Manter só "a receita não informa"; tabela fixa de tempos no app (cobertura pequena, manutenção); IA responder sem marcar que é sugestão (confunde com a receita) |
| 2026-12-07 | Pergunta só de informação nunca marca nem desmarca ingrediente ou passo (RN-005) | Passo era desmarcado quando a IA devolvia marcações junto de uma resposta informativa | Confiar na IA para não devolver marcações |
| 2026-12-13 | Segurança alimentar adotada como proposta: salvaguardas para carnes, aves, ovos, peixes e frutos do mar; recusa com indicação de fonte confiável para conservas, fermentação, sobras/validade, alergias, bebês e gestantes (RN-004) | Risco de dano ao usuário com orientação de cozimento insuficiente dita em voz alta; pré-requisito para publicar | Só a parte de "como conferir o ponto"; não adotar |
| 2026-12-13 | Pergunta de informação também não muda o passo atual nem o modo (extensão da RN-005) | Quem pergunta sobre o passo 2 estando no passo 4 não espera voltar ao passo 2 | Mudar o passo só se a pessoa pedir para ir até ele (exige separar "pergunta" de "pedido" em toda fala) |
| 2026-12-13 | Referência geral só para ingrediente, técnica ou etapa da receita aberta; o resto cai na RN-001 (RN-003) | Coerência com a RN-001 e menos exposição a conselho de culinária genérico | Qualquer dúvida de culinária |
| 2026-12-13 | Passo sem tempo: responder "a receita não informa um tempo para o passo N" + referência geral; nunca citar o tempo de outro passo (RN-003; bug M4 / T-201) | O tempo de outro passo não responde à pergunta e induz erro no preparo | Citar o tempo do outro passo, como o código fazia |
| 2026-12-13 | RN-001 (assunto) e RN-002 (a receita manda) confirmadas como regras do produto | Já estavam no código e funcionam como esperado | — |
| 2026-12-13 | Regras de conta, cadastro, categorias, limites e nuvem consolidadas em `REGRAS.md` a partir do código (RN-007 a RN-024, origem CÓDIGO, pendentes de confirmação) | Preparação para a publicação: regra só no código não é conferível | Consolidar depois da publicação |
| 2026-12-13 | **(P1)** Excluir conta pelo app: "Excluir conta" com confirmação e senha; apaga todas as receitas na nuvem, a conta e os dados do app no aparelho (fotos, rascunho, unidades, progresso). Mais uma página web com o mesmo pedido (RN-025) | Google Play exige exclusão pelo app e por link na web para app que cria conta; LGPD dá o direito de eliminação | Só pedido por e-mail (não atende a Play); adiar (bloqueia a publicação) |
| 2026-12-13 | **(P2)** RN-006 (incluindo a pausa de 5 minutos) e RN-007 a RN-024 confirmadas como regras do produto, com as alterações das decisões P3 a P14 | Já estavam no código e são coerentes com o produto | — |
| 2026-12-13 | **(P3)** RN-004: nunca citar temperatura interna em graus; só sinais de cozimento (sem parte rosada, suco claro) | Número errado dito em voz alta é risco de saúde; não há fonte oficial definida | Definir fonte oficial e tabela curta com o juridico (pode ser reaberto no futuro) |
| 2026-12-13 | **(P4)** RN-003: fogo ou temperatura de um passo que não informa segue a regra do tempo: "a receita não informa o fogo para o passo N" + referência; nunca o fogo/temperatura de outro passo | Coerência com a decisão do passo sem tempo | Citar o de outro passo, como hoje |
| 2026-12-13 | **(P5)** RN-005: pergunta de informação não muda o ingrediente atual | Mesma lógica do passo atual | A pergunta poder mudar o ingrediente atual |
| 2026-12-13 | **(P6)** RN-012: o assistente passa a receber até 200 ingredientes e 200 passos (igual ao cadastro) **se** o arquiteto-solucoes confirmar custo e tamanho do pedido; se não confirmar, o cadastro baixa para 60. Decisão condicional, aguardando o arquiteto | Receita grande não pode ter o fim "invisível" para o assistente | Manter os dois limites e avisar |
| 2026-12-13 | **(P7)** RN-013: quantidade aceita vírgula e ponto; texto que não é número mostra erro e não vira 0 | Era bug: "1,5" virava 0 na digitação | Aceitar só ponto |
| 2026-12-13 | **(P8)** RN-013: a tela mostra "a gosto" para quantidade 0 e esconde ".0" de número inteiro | Tela e assistente diziam coisas diferentes ("0.0 xícara de sal" × "sal a gosto") | Manter "0.0" |
| 2026-12-13 | **(P9)** (i) RN-020: receita nova aberta pelo "+" de uma página de categoria começa nessa categoria; (ii) RN-016: importação com categoria desconhecida mantém a categoria atual e avisa; (iii) RN-016: separar quantidade/unidade/nome pelo **primeiro** " de " | Evita receita salva na categoria errada sem a pessoa perceber; "farinha de trigo" virava "trigo" | Manter Bebidas como padrão; importar para Bebidas sem aviso; último " de " |
| 2026-12-13 | **(P10)** RN-017: ao abrir receita nova com rascunho guardado, perguntar "Continuar o rascunho?" | Rascunho abandonado aparecia sem explicação | Apagar ao sair sem salvar (perde o caso da câmera que fecha o app); manter |
| 2026-12-13 | **(P11)** RN-021: ordem alfabética sem diferenciar maiúsculas e acentos | "Bolo" antes de "abacaxi" e "Água" no fim confundem | Ordem do banco |
| 2026-12-13 | **(P12)** RN-023: progresso do preparo guardado no aparelho até concluir a receita ou tocar em "Recomeçar"; campo `feito` dos passos removido (sem uso) | Quem sai da receita no meio do preparo perdia as marcações | Guardar na nuvem (outro aparelho; mais escrita e custo); manter como está |
| 2026-12-13 | **(P13)** RN-026: exportação dos dados (portabilidade, LGPD) atendida por e-mail agora; botão "Exportar minhas receitas" vai para o backlog | Volume baixo de pedidos no lançamento; LGPD não exige botão | Botão no app já no lançamento |
| 2026-12-13 | **(P14)** RN-024: limite de uso da IA por conta, não por rede (detalhes técnicos com arquiteto-solucoes e revisor-seguranca) | Pessoas na mesma rede dividiam a franquia; abuso de um esgotava a de outros | Manter por rede |
| 2026-12-13 | **(P15)** RN-004 × RN-002: passo da receita que contraria a RN-004 é lido como está e, para aves, carne moída e porco, ganha um aviso curto de como conferir o cozimento; vale no modo local e na IA | Não altera a receita da pessoa (RN-002) e não endossa ponto inseguro | Ler sem comentário (orientação insegura dita em voz alta); contradizer/recusar o passo (quebra a confiança na receita) |
| 2026-12-13 | **(P16)** RN-005, exceção: durante o preparo, "qual o próximo (passo)?" e "o que faço agora/depois?" são pedido de avançar; fora do preparo, só leem o próximo passo. Parte "o que faço agora?": ver pergunta 18 (risco de pular passo) | Com as mãos ocupadas, quem pergunta "qual o próximo?" quer seguir | Só ler, sem mover; ler e perguntar "quer ir para ele?" |
| 2026-12-13 | **(P17)** RN-005: "explica o próximo" no último passo responde "Este é o último passo, não há próximo." e não move; "explica o anterior" no 1º passo, "Este é o primeiro passo, não há anterior." | Explicar o passo atual como se fosse o próximo faz a pessoa achar que há outro passo | Manter |
| 2026-12-13 | **(P18)** RN-005: "o que faço agora?" **não avança**: lê o passo atual. No preparo, só "qual o próximo (passo)?" e "o que faço depois?" avançam (P16) | Avançar no "agora" faz pular um passo ainda não feito | "Agora" avançar só com o passo atual marcado; sempre avançar |
| 2026-12-13 | **(P19)** RN-016: na importação, reconhecer primeiro uma lista fechada de unidades compostas (colher/colheres de sopa, de chá, de café, de sobremesa; xícara/xícaras de chá, de café); só depois separar pelo primeiro " de " | "2 colheres de sopa de açúcar" virava unidade "colheres" e nome "sopa de açúcar" | Só o primeiro " de " |
| 2026-12-13 | **(P20)** RN-020: receita nova pelo "+" da tela inicial abre **sem categoria pré-selecionada** | Evita salvar na categoria errada sem perceber; "Selecione uma categoria" já existe (RN-011) | Manter Bebidas; Salgados |
| 2026-12-13 | **(P21)** RN-013, RN-017, RN-023: rascunho, unidades salvas e progresso do preparo ficam **separados por conta** no aparelho | Dado de uma conta aparecia em outra no mesmo aparelho; simplifica a exclusão de conta (RN-025) | Manter do aparelho |
| 2026-12-13 | **(P22)** RN-023: guarda marcações de ingredientes, marcações de passos, passo atual e modo; se a lista de ingredientes ou de passos mudou desde que o progresso foi guardado, o progresso é descartado | Marcação pela posição pode apontar para outro passo depois da edição | Manter as marcações pela posição |
| 2026-12-13 | **(P23)** RN-013: na tela, decimal com vírgula ("1,5 xícara"); ingrediente sem unidade sem o "de" ("2 ovos"); quantidade negativa recusada | Formato brasileiro; "2 de ovos" é erro de texto; quantidade negativa não tem sentido | Só esconder ".0" e mostrar "a gosto" |
| 2026-12-13 | **(P24)** RN-025: em outro aparelho em que a conta excluída estava aberta, quando o app perceber que a conta não existe mais, sai da conta e apaga a cópia local (receitas e dados do app daquela conta) | Cópia dos dados de uma conta excluída não pode ficar no aparelho (LGPD, eliminação) | Só sair. Encaminhar ao juridico (Política de Privacidade) |
| 2026-12-13 | **(P25)** RN-005: "qual o próximo ingrediente?" e "o que falta pegar?" (`next_ingredient`, `missing_ingredients`) são navegação da separação e continuam mudando o ingrediente atual | Análogo à P16: quem pergunta isso separando ingredientes quer seguir | Não mudar o ingrediente atual |
| 2026-12-13 | **(P26)** RN-005: "repete/lê o anterior" e "repete/lê o próximo" **só leem**, sem mover; mover só com ordem ("volta", "vai para o anterior", "passo anterior" sozinho, "próximo"/"avança") e, no preparo, "qual o próximo?" (P16) | "Repete" é pedido de ouvir de novo | Mover, como hoje |
| 2026-12-13 | **S-02** (plano Blaze/Cloud Function) fica para depois | Escolha do dono; app segue no plano Spark | Migrar ao Blaze agora |
| 2026-12-13 | RN-025: **não haverá página web de exclusão de conta** (substitui a opção A do ADR-001). O link exigido pela Play vira, pela proposta do analista pendente de confirmação, uma seção da Política de Privacidade com os passos no app e pedido por e-mail | Escolha do dono (sem hospedar página com login) | Página com login no Firebase Hosting (ADR-001 A); Google Forms. Encaminhar: arquiteto-solucoes (novo ADR), juridico (texto, prazo, identidade) |
| 2026-12-13 | E-mail de contato **único para todos os apps**, a criar pelo dono | Escolha do dono | Um e-mail por app |
| 2026-12-13 | **(P27)** RN-012, condicional à P6: se o arquiteto não confirmar 200 itens para o assistente, o limite de 60 vale **só para receitas novas**; receitas já salvas com mais de 60 continuam abrindo e podendo ser editadas e salvas (até o limite antigo de 200) | Não barrar nem obrigar a cortar receita antiga | Ao editar, exigir reduzir para 60 |
| 2026-12-14 | **(T-310)** RN-004: na IA, resposta de informação (inclusive a referência geral) sobre cozimento ou tempo em receita de ave/moída/porco ganha o aviso de como conferir, mesmo sem citar a carne | Referência geral ("em geral leva 1 hora") é justamente onde a pessoa decide quando parar de cozinhar | Avisar só quando a fala cita a carne (deixava a referência geral sem aviso) |
| 2026-12-14 | **(T-311)** RN-004: recusa por tema (validade/conservação, saúde, bebês, gestantes) também no backend, antes da IA e sem gastar cota | Não depender do modelo obedecer ao prompt; mesmo comportamento com e sem IA | Só no prompt |
| 2026-12-14 | **(T-312)** RN-004: peixes, frutos do mar e ovos — o pós-filtro retira a frase em que a IA apresenta ponto cru/mal cozido como aceitável, sem aviso automático; o passo da receita lido como está continua (RN-002). "Menos cozimento que a receita" fica só no prompt (risco aceito) | Cobrir o pior caso (IA inventar ponto cru) sem avisar em sushi/ceviche/receitas legítimas | Aviso automático também para peixe/ovo (excesso de aviso); nada além do prompt |
| 2026-12-14 | **(T-313)** RN-004: ajustes do filtro (carne bovina/suína moída e lombinho na lista do app e do backend; "lombo de bacalhau" não é porco no backend; "miolo/núcleo" não contam em frase de forno; "salada/legumes crus" não é ponto da carne; negação com "medo/problema/preocupe" é permissão) | Achados BAIXO do analista e do revisor-seguranca | Manter as lacunas |

Fonte das quatro linhas acima: dono, 2026-12-14, "pode fazer o T-238 e os demais pontos" (aprovação das recomendações
do analista e do revisor-seguranca, repassada pelo agente principal).

| Data | Decisão | Motivo | Alternativas descartadas |
|---|---|---|---|
| 2026-12-14 | **(B2, T-285; decisão do analista, sem mudar regra)** Fala local do passo sem fogo/tempo fica como na RN-003 (P4) e no código: "A receita não informa o fogo para o passo {N}. Ele diz: {texto}." e "A receita não informa um tempo para o passo {N}. Ele diz: {texto}." (+ aviso P15 quando couber). O `docs/design/TEXTOS.md` deve ser alinhado pelo designer-ux. Divisão: o **sentido** (dizer que é a receita que não traz o dado, número do passo, texto do passo, nunca dado de outro passo) é regra (RN-003); a **redação** é do designer-ux, que pode propor outra sem mudar o sentido (como na M6 da RN-004), desde que mude a família inteira | Mesma família de todas as falas "A receita não informa..." (tempo específico, temperatura, preaquecer, "esse tempo") e da instrução da IA (`prompt.js`); "A receita" deixa claro que a falta é da receita, não do assistente (RN-003, item 1); o texto do TEXTOS.md não cobre a variante da temperatura, o que deixaria a família incoerente | Texto do TEXTOS.md ("O passo {N} não diz se o fogo é baixo, médio ou alto. O passo diz: {texto}"): bom, mas só para fogo e tempo; adotá-lo exigiria reescrever também temperatura e preaquecer |

| Data | Decisão | Motivo | Alternativas descartadas |
|---|---|---|---|
| 2026-12-14 | **(T-333 / T-200, IA-06 opção d)** O lançamento sai **sem IA**: o assistente usa só o interpretador local, para todos. A IA (Gemini, via backend) vira recurso de um **plano pago**, que ainda não existe e terá descoberta própria (RN-027; RN-003 parte 3 e RN-006 passam a valer só no pago; RN-024 sem efeito no lançamento). Palavras do dono: "da IA, ele vai ter só a local, para usar o GEMINI aí teria que pagar um plano" | Tira do lançamento os bloqueios do jurídico ligados à IA (relato no app IA-02, idade 18+ do Gemini IA-06, backend hospedado para o revisor da Play IA-04, plano do Gemini IA-07, trechos de IA na Política); custo do Gemini passa a ser coberto por quem paga | (a) app todo 18+; (b) outro provedor/contrato; (c) IA só para quem confirmou 18+ (todas mantinham a IA grátis no lançamento e os bloqueios acima) |
| 2026-12-14 | **(P28)** RN-003: "N:NN" sem unidade é horas:minutos, salvo quando o próprio passo cita micro-ondas: minutos:segundos ("1:30" no micro-ondas = 1 minuto e 30 segundos). Unidade escrita depois do número manda. Detalhes (palavra "micro" sozinha, fala e arredondamento da soma) são proposta do analista, PENDENTE DE CONFIRMAÇÃO. Palavra do dono: "sim" (à recomendação b) | Em micro-ondas "1:30" é o visor do aparelho; ler 1 hora e meia faz a pessoa errar | (a) sempre horas:minutos; (c) não somar "N:NN" sem unidade |
| 2026-12-14 | **(P29)** RN-003: nome do alimento sozinho não aponta passo que não cozinha nem processa, mas aponta passo que cozinha ou processa; se o passo traz o tempo, o modo local responde; se não traz, no gratuito só "A receita não informa um tempo para o passo N..."; a referência geral pela IA só no plano pago. Palavras do dono: "se tiver na receita para a IA local usar sim, se não só no pago" | Responder o tempo de "Lave o feijão" com o do cozimento é certo; responder "quanto a cebola leva?" com o tempo do macarrão é erro | (a) alimento nunca aponta sozinho; (c) comportamento anterior ao T-225 |

| Data | Decisão | Motivo | Alternativas descartadas |
|---|---|---|---|
| 2026-12-15 | **(T-337; decisão do analista, baixo risco)** RN-004: "lombo"/"pernil" seguidos de "de/do/da/dos/das" (opcional) + bacalhau, salmão, atum, peixe, tilápia, merluza, pescada, cordeiro, carneiro, cabrito, boi, vaca, novilho, novilha, vitela ou bovino não disparam o aviso de porco; lista única para lombo e pernil, no app e no backend | Boi, vitela e cordeiro não estão na P15 (aves, moída, porco); aviso em "lombo de vaca" é ruído que ensina a ignorar o aviso; a P15 do dono não muda, só a detecção | Manter as listas atuais (aviso indevido em "lombo do boi", "pernil de vitela"); excluir qualquer "lombo de X" que não seja porco (calaria o aviso em formas não previstas, lado inseguro) |
| 2026-12-15 | **(T-338; decisão do analista, aplica a RN-001 já decidida pelo dono)** RN-003: pergunta de tempo sobre alimento que não aparece no título, nos ingredientes nem nos passos, e não é palavra genérica, responde "A receita não fala de {X}. Os ingredientes são: {lista}."; nunca o tempo de um passo | O exemplo do dono na RN-001 ("quanto tempo cozinha feijão?" numa receita de bolo → recusa) já pede isso; a resposta atual cita o tempo de outro alimento, o que a RN-003 proíbe ("nunca citar o tempo de outro passo") | Prefixar "A receita não fala de arroz." e manter "No passo 2: ..." (ainda cita o tempo de outro passo, contra a RN-003); não fazer (deixa a violação da RN-001); só com dicionário de sinônimos (custo alto para risco BAIXO) |

## Perguntas abertas (para o dono)
Nenhuma aberta em 2026-12-13. As perguntas 1 a 27 foram respondidas (tabela acima: P1 a P27, todas na recomendação
do analista). Pendências que não dependem do dono: P6/P27 (arquiteto-solucoes), P14 (arquiteto-solucoes,
revisor-seguranca), página web da P1 e P24 (arquiteto-solucoes, juridico).

P28 e P29 (abertas em 2026-12-14) foram respondidas no mesmo dia (tabela acima). Restam, de baixo risco e sem
bloquear: na P28, contar "micro" sozinho como micro-ondas (recomendação: sim), a redação da fala ("1 minuto e 30
segundos", "45 segundos") e o arredondamento da soma (minuto mais próximo).

### Plano pago com IA (módulo futuro; abertas em 2026-12-14, T-333)
Exige descoberta própria antes de qualquer código (analista → arquiteto-solucoes → juridico). Não bloqueiam o
lançamento sem IA. Bloqueantes **do plano** primeiro.
- **PP-01 · Forma de cobrança** (bloqueante). (a) assinatura mensal; (b) mensal + anual com desconto; (c) compra única
  vitalícia; (d) pacotes de perguntas. Recomendação: (b). IA tem custo recorrente por uso; compra única não se paga.
- **PP-02 · Preço** (bloqueante). Depende da estimativa de custo do Gemini por usuário (arquiteto-solucoes) e da taxa
  da Google Play (15% em assinaturas, a confirmar pelo arquiteto/juridico). Recomendação: o arquiteto estima o custo
  por assinante com a franquia da PP-05; o dono escolhe um preço com margem (ordem de grandeza: alguns reais por mês).
- **PP-03 · Teste grátis** (bloqueante). (a) sem teste; (b) 7 dias; (c) algumas perguntas à IA de amostra no
  gratuito. Recomendação: (b), recurso nativo da Play.
- **PP-04 · O que o plano inclui** (bloqueante). (a) só a IA no assistente (referência geral e falas que o modo local
  não entende); (b) IA + fotos na nuvem (T-041, exige plano Blaze do Firebase); (c) outro. Recomendação: (a) para
  começar; somar recursos depois.
- **PP-05 · Franquia de uso da IA no plano** (bloqueante). Hoje a RN-024 dá 300 pedidos a cada 24 h e 20 por minuto
  (por rede; P14 decidiu por conta). Opções: (a) manter 300/24 h e 20/min por conta; (b) franquia mensal; (c)
  "ilimitado" com limite técnico oculto (desaconselhado: promessa enganosa, CDC). Recomendação: (a), por conta.
- **PP-06 · Idade (Termos do Gemini, 18+; IA-06)** (bloqueante). (a) plano pago só para quem confirma 18+; (b) app
  todo 18+; (c) outro provedor/contrato sem a cláusula. Recomendação: decidir com o juridico; (a) só se o Google ou um
  advogado confirmar que a confirmação no recurso basta.
- **PP-07 · Quem assina e onde vale** (bloqueante). Assinatura ligada à **conta** do app (vale em todos os aparelhos
  logados) ou à conta Google da loja (só onde comprou)? Recomendação: à conta do app, verificada pelo servidor
  (arquiteto define como).
- **PP-08 · Divulgação no gratuito.** Quando a receita não informa, o assistente oferece o plano? (a) nunca na fala;
  aviso discreto na tela (ex.: "Referências gerais com IA no plano X"); (b) também na fala; (c) nada. Recomendação: (a),
  e só depois que o plano existir (antes disso, nada: RN-027).
- **PP-09 · Fim da assinatura** (bloqueante). Cancelou, venceu ou pagamento falhou: o assistente volta ao modo local
  na hora ou ao fim do período pago? Receitas nunca são afetadas. Recomendação: ao fim do período pago (regra padrão
  da Play), com período de carência da Play para falha de pagamento.
- **PP-10 · Quem recebe o dinheiro** (bloqueante, juridico). Perfil de pagamentos da Play Console como pessoa física,
  MEI ou empresa; impostos; reembolso e arrependimento (CDC art. 49). Recomendação: juridico antes do arquiteto.
- **PP-11 · Anúncios no gratuito.** (a) não; (b) sim, identificados. Recomendação: (a) por ora (anúncio exige SDK,
  consentimento e revisão do juridico); não bloqueia o plano.
