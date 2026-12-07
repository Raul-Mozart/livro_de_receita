# Regras de negócio — Livro de Receitas
Criado em 2026-12-07. IDs fixos, nunca reaproveitados. Mudanças em `MUDANCAS.md`; decisões em `DECISOES.md`.
**Origem:** `DONO` = decidida pelo dono (data) · `CÓDIGO` = já existia no código, sem decisão registrada ·
`PROPOSTA` = sugestão do analista. `CÓDIGO` e `PROPOSTA` ficam **PENDENTE DE CONFIRMAÇÃO** até o dono responder.
Status: ativa, salvo indicação.

> Escopo atual deste arquivo: **assistente de voz** (tela de detalhes da receita). As demais regras do app (cadastro,
> categorias, limites de campo em `firebase/firestore.rules`, login, nuvem) ainda estão só no código e no `CLAUDE.md`
> do projeto; consolidá-las aqui é uma descoberta pendente (ver `DECISOES.md`, perguntas abertas).

## Assistente de voz

**RN-001 · Assunto.** O assistente fala só da receita aberta. Assunto de fora (notícias, outra receita, conversa
qualquer) é recusado com gentileza, trazendo a conversa de volta para a receita.
Ex.: receita "Bolo de cenoura", fala "quem ganhou o jogo ontem?" → recusa curta + oferta de seguir no preparo.
Origem: CÓDIGO (`backend/src/prompt.js`, regra 1); mantida na mudança de 2026-12-07. PENDENTE DE CONFIRMAÇÃO formal.

**RN-002 · A receita manda.** Quantidade, tempo, temperatura, fogo e passos informados pela receita são ditos como
estão, sem arredondar, converter por conta própria ou trocar por referência geral. Se a receita informa, a resposta
sai do aparelho na hora (interpretador local), sem consultar a IA.
Ex.: passo "Cozinhe o macarrão por 10 minutos", fala "quanto tempo demora o macarrão?" → "No passo 2: Cozinhe o
macarrão por 10 minutos." Nunca "em geral, 8 a 12 minutos".
Origem: CÓDIGO (`prompt.js`; `local_recipe_interpreter.dart`); reafirmada pelo DONO em 2026-12-07.

**RN-003 · Informação que a receita não traz** (alterada em 2026-12-07, ver `MUDANCAS.md`).
Quando a pergunta é sobre a receita, mas a receita não informa o dado (tempo de cozimento, temperatura do forno,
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
Casos de borda:
- a referência vale só para ingrediente, técnica ou etapa **da receita aberta**; pergunta de culinária sobre outra
  coisa ("quanto tempo cozinha feijão?" numa receita de bolo) cai na RN-001 (PROPOSTA, PENDENTE);
- a receita informa tempo em outro passo, mas não no passo perguntado: vale esta regra para o passo perguntado; o tempo
  de outro passo não responde à pergunta (PROPOSTA, PENDENTE; hoje o código diverge, ver conferência de 2026-12-07);
- dado de segurança alimentar: ver RN-004.
Origem: DONO (2026-12-07). Os casos de borda marcados são PROPOSTA.

**RN-004 · Segurança alimentar na referência geral.** Status: **PROPOSTA, PENDENTE DE CONFIRMAÇÃO** (não implementada).
Quando a referência geral (RN-003) envolver aves, carne moída, carne de porco, peixes, frutos do mar ou ovos:
- nunca dar só um tempo: sempre dizer como conferir que está cozido por inteiro (sem partes rosadas no centro, suco
  claro, clara e gema firmes quando for o caso);
- nunca sugerir menos cozimento do que a receita indica, nem ponto malpassado para aves, carne moída ou porco;
- se citar temperatura interna, usar só valores de referência de órgão oficial (a definir com o dono e o jurídico).
Não dar referência geral, e sim orientar a buscar fonte confiável, para: conservas caseiras, fermentação, validade e
armazenamento de sobras, alergias e restrições médicas, alimentação de bebês e gestantes.
Ex.: receita "Frango assado" sem tempo, "quanto tempo deixo no forno?" → "A receita não informa o tempo. Em geral, um
frango inteiro leva mais de uma hora em forno médio; confira se não há parte rosada perto do osso e se o suco sai
claro." Nunca "uns 30 minutos bastam".
Origem: PROPOSTA do analista (2026-12-07), por risco de dano ao usuário.

**RN-005 · Pergunta não muda o preparo.** Pergunta só de informação nunca marca nem desmarca ingrediente ou passo.
Ações de informação: `recipe_info`, `ingredient_info`, `explain_step`, `help`, `smalltalk`, `decline`, `general`,
`repeat_last`.
Ex.: passo 2 marcado, fala "quanto tempo demora o macarrão?" → responde; o passo 2 continua marcado, mesmo que a IA
devolva `uncheckSteps`.
Extensão PROPOSTA (PENDENTE): pergunta de informação também não muda o passo atual nem o modo
(ingredientes/passos). Hoje a IA pode mudar os dois (ver conferência de 2026-12-07).
Origem: DONO (2026-12-07, implementada em `backend/src/contract.js`).

**RN-006 · Quando a IA é consultada.** O interpretador local responde primeiro. Se a confiança local for menor que
0,75, a fala vai para a IA do backend. Pergunta de tempo ou temperatura que a receita não informa tem confiança 0,6
(vai para a IA, conforme RN-003). Se a IA não responder (sem backend, sem internet, erro, 401/403/429/503), vale a
resposta local; após 401/403/429/503 o app fica 5 minutos só no modo local.
Ex.: receita com "Cozinhe por 10 minutos" → local (0,9), sem IA. Receita sem tempo → local 0,6 → IA; IA fora do ar →
"A receita não informa um tempo específico."
Origem: CÓDIGO (`lib/assistant/recipe_assistant_service.dart`); limiar de tempo/temperatura pelo DONO (2026-12-07).
