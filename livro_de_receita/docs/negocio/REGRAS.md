# Regras de negócio — Livro de Receitas
Criado em 2026-12-07. IDs fixos, nunca reaproveitados. Mudanças em `MUDANCAS.md`; decisões em `DECISOES.md`.
**Origem:** `DONO` = decidida pelo dono (data) · `CÓDIGO` = já existia no código, sem decisão registrada ·
`PROPOSTA` = sugestão do analista. `CÓDIGO` e `PROPOSTA` ficam **PENDENTE DE CONFIRMAÇÃO** até o dono responder.
Status: ativa, salvo indicação. "Implementação" indica se o código já cumpre a regra (ver `MUDANCAS.md`).

> Escopo: assistente de voz (RN-001 a RN-006) e regras do app consolidadas do código em 2026-12-13 (RN-007 a RN-024:
> conta, cadastro, categorias, limites, nuvem). Fonte do código: `lib/`, `firebase/firestore.rules`, `backend/src/`.

## Assistente de voz

**RN-001 · Assunto.** O assistente fala só da receita aberta. Assunto de fora (notícias, outra receita, conversa
qualquer, dúvida de culinária sobre alimento que não está na receita) é recusado com gentileza, trazendo a conversa de
volta para a receita.
Ex.: receita "Bolo de cenoura", fala "quem ganhou o jogo ontem?" → recusa curta + oferta de seguir no preparo.
Ex.: receita "Bolo de cenoura", fala "quanto tempo cozinha feijão?" → recusa (feijão não está na receita), ver RN-003.
Origem: CÓDIGO (`backend/src/prompt.js`, regra 1; `_otherDishIntent` no interpretador local); confirmada pelo DONO
em 2026-12-13.

**RN-002 · A receita manda.** Quantidade, tempo, temperatura, fogo e passos informados pela receita são ditos como
estão, sem arredondar, converter por conta própria ou trocar por referência geral. Se a receita informa, a resposta
sai do aparelho na hora (interpretador local), sem consultar a IA.
Ex.: passo "Cozinhe o macarrão por 10 minutos", fala "quanto tempo demora o macarrão?" → "No passo 3: Cozinhe o
macarrão por 10 minutos." Nunca "em geral, 8 a 12 minutos".
Origem: CÓDIGO (`prompt.js`; `local_recipe_interpreter.dart`); reafirmada pelo DONO em 2026-12-07 e confirmada em
2026-12-13.

**RN-003 · Informação que a receita não traz** (alterada em 2026-12-07 e 2026-12-13, ver `MUDANCAS.md`).
Quando a pergunta é sobre a receita aberta, mas a receita não informa o dado (tempo de cozimento, temperatura do forno,
ponto), a resposta faz, nesta ordem:
1. diz que a receita não informa;
2. se a receita tiver um sinal de ponto ("até dourar", "teste do palito"), cita esse passo;
3. dá a **referência geral da culinária**, marcada como sugestão ("em geral...", "costuma...") e nunca atribuída à
   receita, de preferência como **faixa** e com **como conferir** (embalagem, ponto, palito).
Ex. (com IA): receita sem tempo, "quanto tempo em média demora para cozinhar o macarrão?" → "A receita não informa
o tempo. Em geral, o macarrão seco leva de 8 a 12 minutos; confira a embalagem e prove antes de escorrer."
Ex. (com IA): "qual a temperatura do forno?" numa receita que só diz "leve ao forno" → "A receita não informa a
temperatura. Em geral, bolos e assados assam em forno médio, por volta de 180 graus."
**Sem IA** (backend não configurado, sem internet, cota esgotada, pausa após erro): fica só a parte 1 (e a 2, se
houver): "A receita não informa um tempo específico." / "A receita não informa a temperatura." O app nunca inventa
referência no modo local.
**Escopo** (DONO, 2026-12-13): a referência geral vale só para ingrediente, técnica ou etapa **da receita aberta**.
Pergunta de culinária sobre outra coisa ("quanto tempo cozinha feijão?" numa receita de bolo) cai na RN-001.
**Passo sem tempo** (DONO, 2026-12-13; corrige o bug M4 / T-201): se a pergunta é sobre um passo (pelo número, pelo
ingrediente ou técnica que ele cita, ou o passo atual durante o preparo) e esse passo não informa tempo, a resposta é
"a receita não informa um tempo para o passo N" + referência geral (com IA). **Nunca** citar o tempo de outro passo,
nem como complemento.
Ex.: passos 1 "Refogue a cebola no azeite." e 3 "Cozinhe o macarrão por 10 minutos."; fala "quanto tempo refogo a
cebola?" → "A receita não informa um tempo para o passo 1. Em geral, a cebola refoga em 3 a 5 minutos, até ficar
transparente." (com IA); sem IA, só a primeira frase. Nunca "No passo 3: Cozinhe o macarrão por 10 minutos."
Ex.: cozinhando no passo 2 (sem tempo), fala "quanto tempo leva?" → "A receita não informa um tempo para o passo 2..."
sem "os tempos da receita são 10 minutos no passo 3".
Casos de borda:
- pergunta sobre a receita inteira ("quanto tempo leva a receita toda?", "quanto falta?") continua somando os tempos
  informados (RN-002); a regra do passo sem tempo vale quando a pergunta aponta um passo;
- temperatura/fogo de um passo sem esse dado: ver pergunta aberta 4 em `DECISOES.md`;
- dado de segurança alimentar: ver RN-004.
Origem: DONO (2026-12-07; escopo e passo sem tempo em 2026-12-13). Implementação: parcial (ver `MUDANCAS.md`).

**RN-004 · Segurança alimentar na referência geral.** (DONO, 2026-12-13; implementação: parcial, ver `MUDANCAS.md`.)
Quando a referência geral (RN-003) envolver aves, carne moída, carne de porco, peixes, frutos do mar ou ovos:
- nunca dar só um tempo: sempre dizer como conferir que está cozido por inteiro (sem partes rosadas no centro, suco
  claro, clara e gema firmes quando for o caso);
- nunca sugerir menos cozimento do que a receita indica, nem ponto malpassado para aves, carne moída ou porco;
- temperatura interna: só valores de referência de órgão oficial. Enquanto a fonte não for definida com o dono e o
  jurídico (pergunta aberta 3 em `DECISOES.md`), **não citar temperatura interna em graus**.
Não dar referência geral, e sim dizer que não consegue orientar com segurança e indicar fonte confiável (rótulo,
profissional de saúde), para: conservas caseiras, fermentação, validade e armazenamento de sobras, alergias e
restrições médicas, alimentação de bebês e gestantes. Vale com e sem IA. Se a **receita** informa o dado (ex.: "deixe
a massa fermentar por 1 hora"), a RN-002 continua valendo: diz-se o que a receita diz.
Ex.: receita "Frango assado" sem tempo, "quanto tempo deixo no forno?" → "A receita não informa o tempo. Em geral, um
frango inteiro leva mais de uma hora em forno médio; confira se não há parte rosada perto do osso e se o suco sai
claro." Nunca "uns 30 minutos bastam".
Ex.: "quantos dias essa torta dura na geladeira?" → "Sobre validade e conservação de sobras, não consigo orientar com
segurança. Siga o rótulo dos ingredientes ou uma fonte confiável." Nunca citar um tempo da receita ("leve à geladeira
por 2 horas") como resposta.
Ex.: "posso dar esse bolo para o meu bebê?" → não orienta; sugere conversar com o pediatra.
Caso de borda: a própria receita indica ponto inseguro ("malpassado" para aves, carne moída ou porco) — ver pergunta
aberta 15 em `DECISOES.md`.
Origem: PROPOSTA do analista (2026-12-07), adotada como está pelo DONO em 2026-12-13.

**RN-005 · Pergunta não muda o preparo.** Pergunta só de informação nunca marca nem desmarca ingrediente ou passo, e
**não muda o passo atual nem o modo** (ingredientes/passos).
Ações de informação: `recipe_info`, `ingredient_info`, `explain_step`, `help`, `smalltalk`, `decline`, `general`,
`repeat_last`.
Ex.: passo 2 marcado, fala "quanto tempo demora o macarrão?" → responde; o passo 2 continua marcado, mesmo que a IA
devolva `uncheckSteps`.
Ex.: no passo 4, fala "quanto tempo leva o macarrão do passo 2?" ou "explica o passo 2" → responde sobre o passo 2;
o passo atual continua o 4 e o modo não muda. Para ir ao passo, a pessoa pede ("vai para o passo 2").
Caso de borda: "ingrediente atual" (indicador de qual ingrediente pegar) — ver pergunta aberta 5 em `DECISOES.md`.
Caso de borda: "qual o próximo passo?" durante o preparo (hoje avança) e "explica o próximo" no último passo — ver
perguntas abertas 16 e 17 em `DECISOES.md` (PENDENTE DE CONFIRMAÇÃO).
Origem: DONO (marcações em 2026-12-07; passo atual e modo em 2026-12-13). Implementação: parcial (ver `MUDANCAS.md`).

**RN-006 · Quando a IA é consultada.** O interpretador local responde primeiro. Se a confiança local for menor que
0,75, a fala vai para a IA do backend. Pergunta de tempo ou temperatura que a receita não informa tem confiança 0,6
(vai para a IA, conforme RN-003). Se a IA não responder (sem backend, sem internet, erro, 401/403/429/503), vale a
resposta local; após 401/403/429/503 o app fica 5 minutos só no modo local.
Ex.: receita com "Cozinhe por 10 minutos" → local (0,9), sem IA. Receita sem tempo → local 0,6 → IA; IA fora do ar →
"A receita não informa um tempo específico."
Origem: CÓDIGO (`lib/assistant/recipe_assistant_service.dart`); limiar de tempo/temperatura pelo DONO (2026-12-07).
Pausa de 5 minutos: PENDENTE DE CONFIRMAÇÃO.

## Conta e acesso
Todas as regras desta seção e das seguintes: Origem CÓDIGO (consolidadas em 2026-12-13), PENDENTE DE CONFIRMAÇÃO,
salvo indicação.

**RN-007 · Conta obrigatória.** O app só abre as receitas com login por e-mail e senha (Firebase Auth). Criar conta:
e-mail em formato válido e senha com pelo menos 6 caracteres. Entrar: e-mail e senha preenchidos.
Depois do 1º login a sessão fica salva no aparelho e o app abre direto, mesmo sem internet. O 1º login precisa de
internet ("Sem conexão. Entrar na conta pela primeira vez precisa de internet.").
Ex.: senha "abc12" ao criar conta → "Use pelo menos 6 caracteres".
Fonte: `lib/pages/login_page.dart` (`_validarEmail`, `_validarSenha`), `lib/widgets/auth_gate.dart`,
`lib/data/auth_service.dart`.

**RN-008 · Mensagens de login e senha.** E-mail ou senha errados → "E-mail ou senha incorretos." (não diz qual dos
dois). Esqueci a senha → sempre "Se existir uma conta com este e-mail, enviamos um link para criar uma nova senha."
(não revela se a conta existe). Muitas tentativas → "Aguarde alguns minutos".
Caso de borda: ao **criar** conta com e-mail já usado, a mensagem "Já existe uma conta com este e-mail. Use
'Entrar'." revela que o e-mail tem conta (comportamento padrão do Firebase; aceitável, mas registrado).
Fonte: `auth_service.dart` (tabela de códigos de erro), `login_page.dart` (`_esqueciSenha`).

**RN-009 · Cada um vê só as próprias receitas.** Receitas ficam em `users/{uid}/receitas/{id}`. Só o dono da conta lê,
cria, altera e exclui as suas; não há compartilhamento entre contas. Qualquer outro acesso é negado pelo servidor.
Ex.: usuário A não consegue ler nem gravar receita no caminho do usuário B, nem com o app modificado.
Fonte: `firebase/firestore.rules` (`isOwner`), `lib/data/receita_repository.dart`.

**RN-010 · Sair da conta.** Ao sair, o app espera até 5 segundos o envio do que está pendente. Se não terminou (ex.: sem
internet), avisa "Alterações ainda não enviadas" com "Cancelar" e "Sair mesmo assim". Trocar de conta recarrega a
tela inicial com os dados da nova conta.
Caso de borda: "Sair mesmo assim" pode perder as alterações não enviadas (o aviso diz isso).
Fonte: `lib/main.dart` (`_sair`), `receita_repository.dart` (`waitForPendingWrites`), `auth_gate.dart`.

## Receitas: cadastro e edição

**RN-011 · Campos obrigatórios.** Para salvar: categoria, nome (não vazio depois de tirar os espaços), pelo menos 1
ingrediente e pelo menos 1 passo. Mensagens: "Nome é obrigatório", "Adicione pelo menos um ingrediente", "Adicione
pelo menos um passo de preparo", "Selecione uma categoria".
Fonte: `lib/pages/cadastro_page.dart` (`_salvarReceita`, validadores), `receita_repository.dart` (`problemaNaReceita`).

**RN-012 · Limites da receita.** Iguais no app e no servidor (mudar os dois juntos):

| Campo | Limite | Mensagem ao passar |
|---|---|---|
| nome | 1 a 200 caracteres (o campo para de aceitar no 200º) | "O nome da receita pode ter no máximo 200 caracteres." |
| descrição | até 2.000 caracteres | "A descrição pode ter no máximo 2000 caracteres." |
| caminho da imagem | até 2.048 caracteres | "Caminho da imagem longo demais." |
| ingredientes | até 200 por receita | "A receita pode ter no máximo 200 ingredientes." |
| passos | até 200 por receita | "A receita pode ter no máximo 200 passos." |
| categoria | 1, 2 ou 3 (RN-020) | "Selecione uma categoria válida." |

Ex.: receita com 201 passos → não salva; mostra "A receita pode ter no máximo 200 passos."
Casos de borda: não há limite de tamanho para o nome de um ingrediente nem para o texto de um passo (o servidor só
limita o documento inteiro, 1 MiB por receita no Firestore). O assistente de voz só recebe os **60 primeiros**
ingredientes e passos, e corta cada passo em 2.000 caracteres (`backend/src/contract.js`, `sanitizeRequest`): ver
pergunta aberta 6 em `DECISOES.md`.
Fonte: `receita_repository.dart` (constantes e `problemaNaReceita`), `firebase/firestore.rules` (`isValidRecipe`).

**RN-013 · Ingrediente.** Nome obrigatório (botão "Adicionar"/"Salvar" não faz nada com nome vazio). Quantidade é
número; vazia ou inválida vira 0. Unidade é texto livre; cada unidade digitada fica salva **só no aparelho** para
reaproveitar e pode ser excluída da lista.
Ex.: nome "sal", quantidade vazia, unidade vazia → ingrediente "sal" com quantidade 0; o assistente fala "sal a gosto".
Casos de borda (ver perguntas abertas 7 e 8): na digitação manual, "1,5" (vírgula) vira 0 (só o ponto é aceito; na
importação por texto a vírgula funciona); a tela de detalhes mostra a quantidade 0 como "0.0", enquanto o assistente
fala "a gosto".
Fonte: `cadastro_page.dart` (diálogos de ingrediente, `_salvarUnidade`), `recipe_language.dart` (`spoken`),
`recipe_details_page.dart` (`_loadRecipeDetails`).

**RN-014 · Passos.** Cada linha digitada vira um passo; linhas vazias são ignoradas. Ao remover um passo, os outros são
renumerados (1, 2, 3...). Editar um passo não aceita texto vazio.
Ex.: colar "Bata os ovos\n\nJunte a farinha" → 2 passos.
Fonte: `cadastro_page.dart` (`_adicionarPasso`, `_removerPasso`, `_editarPasso`).

**RN-015 · Campos automáticos.** A pessoa não preenche: descrição = "Receita de " + nome em minúsculas; tempo de
preparo, porções e dificuldade = 0 (campos existem no banco, sem uso na tela); data de cadastro = momento da criação,
mantida ao editar; data de atualização = horário do servidor a cada gravação.
Ex.: nome "Bolo de Cenoura" → descrição "Receita de bolo de cenoura".
Fonte: `cadastro_page.dart` (`_salvarReceita`), `receita_repository.dart` (`receitaToFirestore`).

**RN-016 · Importar receita por texto.** O texto colado é lido por linhas:
- "Receita:", "Titulo:" ou "Título:" → nome; "Categoria:" → categoria pelo nome (sem diferenciar maiúsculas);
- após "Ingredientes:", cada linha é um ingrediente; marcadores "*", "-" e "•" são removidos;
  formato "<quantidade> <unidade> de <nome>" (quantidade com ponto ou vírgula), ou "nome | quantidade | unidade";
  fora desses formatos, a linha inteira vira o nome, com quantidade 0;
- após "Modo de preparo:", cada linha é um passo; numeração "1." ou "1)" no início é removida.
Se o texto trouxer ingredientes, eles **substituem** os já digitados (o mesmo para passos); se não trouxer, os atuais
ficam. Categoria com nome desconhecido → primeira categoria da lista (Bebidas), sem aviso (pergunta aberta 9).
Ex.: "2,5 xícaras de açúcar" → quantidade 2,5; unidade "xícaras"; nome "açúcar".
Casos de borda: "2 xícaras de farinha de trigo" → unidade "xícaras de farinha", nome "trigo" (a separação usa o
**último** " de " da linha; pergunta aberta 9). "1/2 xícara de açúcar" → não reconhece a fração: nome = linha
inteira, quantidade 0.
Fonte: `cadastro_page.dart` (`_importarReceitaTexto`).

**RN-017 · Rascunho de receita nova.** Só para receita nova (não na edição). Ao abrir a câmera ou a galeria, o app
guarda no aparelho nome, categoria, ingredientes e passos (não a foto). Ao abrir de novo o cadastro de receita nova, o
rascunho volta. É apagado ao salvar a receita. Falha de disco no rascunho não trava o cadastro.
Caso de borda: quem abre a câmera e desiste do cadastro vê o rascunho na próxima receita nova (pergunta aberta 10).
Fonte: `cadastro_page.dart` (`_salvarRascunho`, `_recuperarRascunho`, `_apagarRascunho`).

**RN-018 · Foto da receita.** Opções: câmera (até 1200 × 1200, qualidade 70), galeria (qualidade 70) ou uma das 13
imagens prontas do app; a foto pode ser removida. A foto é copiada para a pasta do app e fica **só no aparelho** (não
vai para a nuvem; T-041). Em outro aparelho, ou se o arquivo sumir, a receita aparece com a imagem de reserva (ícone
da categoria). Se o sistema fechar o app durante a foto, ela é recuperada na volta ("Foto recuperada com sucesso!").
Fonte: `cadastro_page.dart` (`_tirarFoto`, `_selecionarGaleria`, `_recuperarDeLostData`), `recipe_image_widget.dart`.

**RN-019 · Excluir receita.** Pede confirmação ("Tem certeza que deseja excluir a receita "X"? Esta ação não pode ser
desfeita."). A receita some do aparelho na hora e da nuvem quando houver conexão. A foto tirada no aparelho também é
apagada (imagens prontas e endereços da web não). Falha ao apagar o arquivo da foto não impede a exclusão.
Fonte: `recipe_details_page.dart` (`_mostrarDialogoConfirmacao`, `_excluirReceita`), `receita_repository.dart`
(`delete`, `isFotoLocal`).

## Categorias e listagem

**RN-020 · Categorias fixas.** Três categorias, definidas no app: 1 Salgados, 2 Doces, 3 Bebidas. A pessoa não cria,
renomeia nem exclui categoria. Toda receita tem exatamente uma. No cadastro, a lista aparece em ordem alfabética
(Bebidas, Doces, Salgados) e a receita nova começa em **Bebidas** (a primeira da lista), mesmo quando aberta pelo "+"
da página de outra categoria (pergunta aberta 9). Receita lida do banco com categoria fora do catálogo é tratada como
Salgados na leitura.
Fonte: `lib/models/categoria.dart`, `cadastro_page.dart` (`_carregarCategorias`), `categoria_page.dart`,
`receita_repository.dart` (`receitaFromFirestore`), `firestore.rules`.

**RN-021 · Tela inicial e listas.** A tela inicial mostra as seções Salgados, Doces e Bebidas, cada uma com todas as
receitas da categoria em lista horizontal e o botão "Ver Todos" (página da categoria, em grade de 2 colunas, com
"puxar para atualizar"). Sem receitas: "Nenhuma receita cadastrada" (tela inicial) e "Nenhuma receita de <categoria>
cadastrada" (página da categoria). Ordem: por nome, na ordem do banco (Firestore), que **diferencia maiúsculas e
acentos** (pergunta aberta 11).
Ex.: "abacaxi", "Bolo", "Água" → ordem do banco: "Bolo", "abacaxi", "Água" (maiúsculas antes, acento no fim).
Fonte: `lib/main.dart` (`_carregarReceitas`, `_buildRecipeCards`), `categoria_page.dart`, `receita_repository.dart`
(`getAll`, `orderBy('titulo')`).

## Nuvem e uso sem internet

**RN-022 · Funciona sem internet.** Gravar e excluir valem na hora no aparelho e vão para a nuvem quando houver
conexão. Ler tenta o servidor por até 10 segundos; sem resposta, usa o que já está no aparelho (guardado sem limite de
tamanho). Receita que nunca chegou ao aparelho, sem internet: na edição, "Receita não encontrada para edição"; na tela
de detalhes, abre sem ingredientes e sem passos.
Casos de borda: se o servidor recusar uma gravação já aceita no aparelho, o erro só vai para o log (o usuário não é
avisado); isso só ocorre se as validações do app e do servidor divergirem (RN-012). Falha ao carregar a lista → "Não
foi possível carregar as receitas. Puxe a tela para tentar de novo."
Fonte: `lib/data/firebase_setup.dart`, `receita_repository.dart` (`getAll`, `getById`, `save`, `_registrarFalha`).

**RN-023 · Progresso do preparo não é salvo.** As marcações de ingredientes separados e passos feitos valem só
enquanto a tela da receita está aberta; ao abrir de novo, tudo começa desmarcado. O campo `feito` dos passos é gravado
no banco, mas a tela não o usa (pergunta aberta 12).
Fonte: `recipe_details_page.dart` (`_loadRecipeDetails`).

## Limites de uso do assistente

**RN-024 · Limites da IA.** Por aparelho (endereço de rede): até 20 pedidos por minuto e 300 a cada 24 horas (janela
contada a partir do 1º pedido). Cota geral do serviço: 2.000 chamadas à IA por dia, zerada à meia-noite UTC (21h em
Brasília; 22h no horário de verão, se voltar). Ao estourar: resposta 429 e o app segue 5 minutos no modo local
(RN-006). Os números são configuráveis no servidor.
Ex.: 21º pedido no mesmo minuto → 429 → assistente responde pelo modo local.
Casos de borda: o limite por aparelho é por endereço de rede, então pessoas na mesma rede (Wi-Fi, operadora) dividem
a mesma franquia; a cota geral é de todos os usuários juntos (um uso abusivo esgota a IA de todos até 21h). Ver
pergunta aberta 14.
Fonte: `backend/src/config.js`, `backend/src/security.js` (`rateLimit`, `consumeAiQuota`).
