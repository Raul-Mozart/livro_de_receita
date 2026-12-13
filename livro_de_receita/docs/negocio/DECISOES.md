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

## Perguntas abertas (para o dono)
Abertas em 2026-12-13, depois das respostas P1 a P17. Recomendação do analista entre colchetes. As de 1 a 17 foram
respondidas (tabela acima). Bloqueantes primeiro: cada uma bloqueia só o item citado.

18. **"O que faço agora?" durante o preparo** (bloqueia a parte "agora" da P16). Hoje essa fala lê o passo atual
    (`current_step`), no app e no prompt da IA. Se passar a avançar, quem ainda não fez o passo atual pula esse passo
    sem ouvir. Opções: (a) "o que faço agora?" continua lendo o passo atual; avançam só "qual o próximo?" e "o que faço
    depois?"; (b) "agora" avança só se o passo atual já estiver marcado como feito, senão lê o atual; (c) sempre
    avança, como ficou na P16. [Recomendo (a): menor risco de pular passo; (b) é quase igual na prática, porque
    marcar o passo já leva ao seguinte.]
19. **Unidades compostas na importação** (bloqueia a P9 iii). Com o primeiro " de ", "2 colheres de sopa de açúcar"
    vira unidade "colheres" e nome "sopa de açúcar". Opções: (a) reconhecer primeiro uma lista fechada de unidades
    compostas (colher/colheres de sopa, de chá, de café, de sobremesa; xícara/xícaras de chá, de café) e só depois usar
    o primeiro " de "; (b) só o primeiro " de ". [Recomendo (a).]
20. **Categoria da receita nova pelo "+" da tela inicial** (sem página de origem; bloqueia parte da P9 i). Opções:
    (a) nenhuma categoria pré-selecionada (a mensagem "Selecione uma categoria" já existe); (b) manter Bebidas;
    (c) Salgados. [Recomendo (a): evita salvar na categoria errada sem perceber.]
21. **Rascunho, unidades e progresso por conta** (bloqueia P10 e P12). Hoje `rascunho_receita.json` e
    `unidades_salvas.json` são do aparelho: quem entra com outra conta no mesmo aparelho vê o rascunho e as unidades
    da conta anterior. Opções: (a) guardar rascunho, unidades e progresso separados por conta; (b) manter do aparelho.
    [Recomendo (a): é dado de uma conta aparecendo em outra, e a exclusão de conta (P1) fica mais simples.]
22. **Progresso quando a receita é editada** (bloqueia a P12). Opções: (a) se a lista de ingredientes ou de passos
    mudou, o progresso guardado é descartado; (b) manter as marcações pela posição. [Recomendo (a): marcação pela
    posição pode apontar para outro passo.] Confirmar também o que é guardado: marcações de ingredientes e passos,
    passo atual e modo. [Recomendo os quatro.]
23. **Formato da quantidade na tela** (complementa a P8; não bloqueia). (a) decimal com vírgula ("1,5 xícara"),
    ingrediente sem unidade sem o "de" ("2 ovos", não "2 de ovos"), quantidade negativa recusada no cadastro;
    (b) só esconder ".0" e mostrar "a gosto". [Recomendo (a).]
24. **Outros aparelhos depois da exclusão de conta** (não bloqueia; encaminhar ao juridico). A cópia local das receitas
    continua no outro aparelho em que a conta estava aberta. Opções: (a) quando o app perceber que a conta não existe
    mais, sair e apagar a cópia local; (b) só sair. [Recomendo (a).]
25. **`next_ingredient` e `missing_ingredients`** ("qual o próximo ingrediente?", "o que falta pegar?") apontam o
    próximo ingrediente a pegar. Pela P5, isso seria pergunta? Opções: (a) são pedido de navegação na separação dos
    ingredientes e continuam apontando; (b) não mudam o ingrediente atual. [Recomendo (a), análogo à P16.]
26. **"Repete o anterior" / "repete o próximo"** (a pergunta 16 citava, a resposta não cobriu). Hoje movem o passo.
    Opções: (a) "repete/lê o anterior (ou o próximo)" só lê, sem mover; mover só com "volta", "vai para o anterior",
    "passo anterior" sozinho (e, pela P16, "qual o próximo?" no preparo); (b) movem, como hoje. [Recomendo (a):
    "repete" é pedido de ouvir de novo (RN-005).]
27. **Se o arquiteto não confirmar a P6** (só nesse caso): receitas já salvas com mais de 60 ingredientes ou passos.
    Opções: (a) continuam abrindo, mas ao editar a pessoa precisa reduzir para 60; (b) só receitas novas seguem o
    limite de 60. [Recomendo (b); (a) exige mudar a regra do servidor de um jeito que não barre receita antiga.]
