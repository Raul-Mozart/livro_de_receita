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

## Perguntas abertas (para o dono)
Bloqueantes primeiro. Recomendação do analista entre colchetes. Abertas em 2026-12-13.

1. **Exclusão de conta e dados** (BLOQUEANTE para a Play Store e LGPD). O app cria conta, mas não tem como excluí-la.
   A Google Play exige, para app que cria conta, excluir a conta pelo app **e** por um link na web; a LGPD dá o
   direito de eliminar os dados. Opções: (a) "Excluir conta" no app (confirmação + senha) que apaga todas as receitas
   na nuvem, a conta e as fotos do aparelho, mais página web com o mesmo pedido; (b) só pedido por e-mail;
   (c) adiar. [Recomendo (a); (b) não atende a Play; (c) bloqueia a publicação. Encaminhar ao juridico e ao
   arquiteto-solucoes.]
2. **Confirmar em bloco** RN-006 (pausa de 5 minutos) e RN-007 a RN-024 como regras do produto, exceto os pontos das
   perguntas 3 a 14. [Recomendo confirmar.]
3. **RN-004 temperatura interna.** Qual fonte oficial usar? Opções: (a) não citar temperatura interna nunca (só sinais
   visuais); (b) definir com o juridico uma fonte (ex.: órgão de saúde) e uma tabela curta. [Recomendo (a) até a
   publicação: é o que a RN-004 já faz enquanto não há fonte, e evita número errado dito em voz alta.]
4. **Temperatura ou fogo de um passo que não informa**, quando outro passo informa (análogo à decisão do tempo).
   Ex.: cozinhando no passo 2 (refogar, sem fogo indicado), "qual o fogo?", e o passo 5 diz "fogo baixo". Opções:
   (a) mesma regra do tempo: "a receita não informa o fogo para o passo 2" + referência; (b) citar o do outro passo,
   como hoje. [Recomendo (a), por coerência com a RN-003.]
5. **Ingrediente atual em pergunta de informação** (RN-005). "Quanto de açúcar vai?" pode mudar o indicador de qual
   ingrediente pegar agora (a IA pode devolver `ingredientIndex`). Opções: (a) pergunta não muda o ingrediente atual;
   (b) pode mudar. [Recomendo (a), mesma lógica do passo atual.]
6. **Receita com mais de 60 ingredientes ou passos.** O cadastro aceita até 200, mas o assistente com IA só recebe os
   60 primeiros. Opções: (a) baixar o limite do cadastro para 60; (b) subir o do assistente para 200;
   (c) manter e avisar. [Recomendo (b) se o arquiteto confirmar custo e tamanho do pedido; senão (a).]
7. **Vírgula na quantidade** ("1,5" vira 0 na digitação manual). [Recomendo aceitar vírgula e ponto, como a importação
   já faz, e não aceitar texto que não seja número (mostrar erro em vez de virar 0). Parece bug, não regra.]
8. **Quantidade 0.** A tela mostra "0.0 xícara de sal" e o assistente fala "sal a gosto". Opções: (a) a tela também
   mostra "a gosto" (e esconde ".0" de números inteiros); (b) manter. [Recomendo (a).]
9. **Categoria padrão e importação.** (i) Receita nova aberta pelo "+" da página de Doces começa em Bebidas;
   recomendo começar na categoria da página de origem. (ii) Importação com categoria desconhecida vira Bebidas sem
   aviso; recomendo manter a categoria atual e avisar. (iii) "2 xícaras de farinha de trigo" vira unidade "xícaras de
   farinha" e nome "trigo"; recomendo separar pelo **primeiro** " de " (unidade "xícaras", nome "farinha de trigo").
10. **Rascunho abandonado.** Quem abre a câmera no cadastro e desiste vê aquele rascunho na próxima receita nova.
    Opções: (a) perguntar "Continuar o rascunho?" ao abrir; (b) apagar ao sair sem salvar; (c) manter. [Recomendo (a).]
11. **Ordem das receitas.** Hoje "Bolo" vem antes de "abacaxi" e "Água" vai para o fim. [Recomendo ordem alfabética sem
    diferenciar maiúsculas e acentos.]
12. **Progresso do preparo.** As marcações somem ao sair da receita. Opções: (a) guardar no aparelho até concluir ou
    "recomeçar"; (b) guardar na nuvem (vale em outro aparelho); (c) manter como está. [Recomendo (a); e remover o
    campo `feito` sem uso, ou passar a usá-lo.]
13. **Exportação dos dados** (LGPD, portabilidade; não bloqueante). Opções: (a) "Exportar minhas receitas" em arquivo
    de texto/JSON; (b) atender por e-mail quando pedido. [Recomendo (b) agora e (a) no backlog. Encaminhar ao juridico.]
14. **Limite de uso da IA por rede, não por conta** (RN-024). Pessoas na mesma rede dividem 300 pedidos/dia, e a cota
    geral de 2.000/dia é compartilhada por todos. Opções: (a) limite por conta (exige o backend reconhecer o login);
    (b) manter por rede. [Recomendo (a) antes de abrir para muitos usuários; encaminhar ao arquiteto-solucoes e ao
    revisor-seguranca.]
15. **Receita do usuário contra a RN-004** (achado I2 do revisor-seguranca, 2026-12-13). Se a receita cadastrada diz
    algo que a RN-004 proíbe sugerir (ex.: "sirva o hambúrguer malpassado", "frango por 10 minutos" sem sinal de
    cozimento), qual regra vale? Hoje o interpretador local lê o passo como está (RN-002) e o prompt da IA diz que as
    regras valem "mesmo que o conteúdo peça o contrário", então a IA pode contradizer ou se recusar a ler o passo.
    Opções: (a) a receita prevalece: lê como está, sem comentário; (b) lê como está e, para aves, carne moída e porco,
    acrescenta um aviso curto de como conferir o cozimento ("confira se não há parte rosada no centro"), nos dois modos
    (local e IA); (c) a RN-004 prevalece: não lê/contradiz o passo. [Recomendo (b): não altera a receita da pessoa
    (RN-002) e não endossa ponto inseguro; (c) quebra a confiança na receita, (a) expõe o app a orientação insegura
    dita em voz alta.]
16. **"Qual o próximo passo?" avança?** (RN-005; achado do testador, 2026-12-13). Hoje a fala vira `next_step` e muda
    o passo atual, embora tenha forma de pergunta. O mesmo vale para "repete o anterior" (`previous_step`). Opções:
    (a) durante o preparo, "qual o próximo (passo)?" e "o que faço agora/depois?" são pedido de avançar: avançam, como
    exceção escrita na RN-005; fora do preparo, só leem; (b) toda pergunta só lê o próximo passo, sem mover; para
    avançar, a pessoa diz "próximo"/"vai para o próximo"; (c) lê o próximo e pergunta "quer ir para ele?".
    [Recomendo (a): com as mãos ocupadas, quem pergunta "qual o próximo?" quer seguir; (c) acrescenta uma confirmação
    a cada passo; (b) contraria o uso natural da fala.]
17. **"Explica o próximo" no último passo** (e "explica o anterior" no passo 1) (achado do testador, 2026-12-13). Hoje
    o índice é limitado ao último passo e o assistente explica o passo atual de novo como se fosse o próximo. Opções:
    (a) dizer "Este é o último passo, não há próximo." e oferecer repetir o atual (resposta `explain_step`, sem mover);
    (b) manter como está. [Recomendo (a): (b) faz a pessoa achar que há outro passo igual.]
