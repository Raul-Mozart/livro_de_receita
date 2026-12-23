# Regras de negócio — Livro de Receitas
Criado em 2026-12-07. IDs fixos, nunca reaproveitados. Mudanças em `MUDANCAS.md`; decisões em `DECISOES.md`.
**Origem:** `DONO` = decidida pelo dono (data) · `CÓDIGO` = já existia no código, sem decisão registrada ·
`PROPOSTA` = sugestão do analista. `CÓDIGO` e `PROPOSTA` ficam **PENDENTE DE CONFIRMAÇÃO** até o dono responder.
Status: ativa, salvo indicação. "Implementação" indica se o código já cumpre a regra (ver `MUDANCAS.md`).

> Escopo: assistente de voz (RN-001 a RN-006 e RN-027, planos) e regras do app consolidadas do código em 2026-12-13 (RN-007 a RN-024:
> conta, cadastro, categorias, limites, nuvem). Fonte do código: `lib/`, `firebase/firestore.rules`, `backend/src/`.
> Em 2026-12-13 o dono confirmou RN-006 a RN-024 e decidiu P1 a P27 (`DECISOES.md`); RN-025 e RN-026 são novas.
> Regra com "Implementação: pendente" ainda não está no código (ordem em `MUDANCAS.md`, análise de 2026-12-13 tarde).
> **2026-12-14 (DONO, T-333):** o lançamento sai **sem IA**: o assistente usa só o interpretador local. A IA (Gemini,
> via backend) passa a ser recurso de um **plano pago que ainda não existe** (RN-027). Onde uma regra diz "com IA",
> leia "no plano pago (futuro)"; o comportamento "sem IA" é o de todo usuário no lançamento.
> **2026-12-20 (DONO):** recomendações adotadas em T-283, T-284, T-307, T-322, T-357 e T-237/T-239 (RN-028, nova).
> Também em 2026-12-20: P28 miúdos confirmados ("ok") e P24 implementada antes da Play (T-280, opção a).
> Seguem pendentes os itens não listados nesses lotes.
> **2026-12-22 (DONO, "pode seguir com todas as recomendações"; TCC apresentado e aprovado):** confirmadas as
> pendências de baixo risco (T-225, "em seguida", P18, RN-013 fala, RN-016, RN-027/PP-08); decididos T-389 (RN-025),
> T-390 (RN-013) e P18 com a receita só aberta (RN-005). A restrição "Firebase intocável até o TCC" acabou; mudança no
> projeto real, plano pago (Blaze), deploy e App Check com bloqueio ligado seguem só com o OK do dono. Detalhe em
> `DECISOES.md` (2026-12-22).

## Assistente de voz

**RN-001 · Assunto.** O assistente fala só da receita aberta. Assunto de fora (notícias, outra receita, conversa
qualquer, dúvida de culinária sobre alimento que não está na receita) é recusado com gentileza, trazendo a conversa de
volta para a receita.
Ex.: receita "Bolo de cenoura", fala "quem ganhou o jogo ontem?" → recusa curta + oferta de seguir no preparo.
Ex.: receita "Bolo de cenoura", fala "quanto tempo cozinha feijão?" → recusa (feijão não está na receita), ver RN-003
(texto: "A receita não fala de feijão. Os ingredientes são: ...", caso de borda "alimento que a receita não cita").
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
3. **só no plano pago (RN-027; alterado em 2026-12-14, T-333):** dá a **referência geral da culinária**, gerada pela
   IA, marcada como sugestão ("em geral...", "costuma...") e nunca atribuída à receita, de preferência como **faixa**
   e com **como conferir** (embalagem, ponto, palito).
Ex. (plano pago, com IA): receita sem tempo, "quanto tempo em média demora para cozinhar o macarrão?" → "A receita não
informa o tempo. Em geral, o macarrão seco leva de 8 a 12 minutos; confira a embalagem e prove antes de escorrer."
Ex. (plano pago, com IA): "qual a temperatura do forno?" numa receita que só diz "leve ao forno" → "A receita não
informa a temperatura. Em geral, bolos e assados assam em forno médio, por volta de 180 graus."
**Sem IA** (**todo o uso gratuito, que é o único no lançamento**; no plano pago: backend fora, sem internet, cota
esgotada, pausa após erro, resposta da IA bloqueada pelo filtro de segurança do provedor, T-200): fica só a parte 1
(e a 2, se houver): "A receita não informa um tempo específico." / "A receita não informa a temperatura." O app nunca
inventa referência no modo local e **não consulta IA nenhuma** no gratuito.
Ex. (gratuito): receita sem tempo, "quanto tempo em média demora para cozinhar o macarrão?" → "A receita não informa um
tempo específico." Nunca "em geral, 8 a 12 minutos" (não há tabela de tempos no app; DECISOES 2026-12-07).
**Escopo** (DONO, 2026-12-13): a referência geral vale só para ingrediente, técnica ou etapa **da receita aberta**.
Pergunta de culinária sobre outra coisa ("quanto tempo cozinha feijão?" numa receita de bolo) cai na RN-001.
**Passo sem tempo** (DONO, 2026-12-13; corrige o bug M4 / T-201): se a pergunta é sobre um passo (pelo número, pelo
ingrediente ou técnica que ele cita, ou o passo atual durante o preparo) e esse passo não informa tempo, a resposta é
"a receita não informa um tempo para o passo N" + referência geral (só no plano pago). **Nunca** citar o tempo de outro passo,
nem como complemento.
Ex.: passos 1 "Refogue a cebola no azeite." e 3 "Cozinhe o macarrão por 10 minutos."; fala "quanto tempo refogo a
cebola?" → "A receita não informa um tempo para o passo 1. Em geral, a cebola refoga em 3 a 5 minutos, até ficar
transparente." (plano pago); no gratuito, só a primeira frase. Nunca "No passo 3: Cozinhe o macarrão por 10 minutos."
Ex.: cozinhando no passo 2 (sem tempo), fala "quanto tempo leva?" → "A receita não informa um tempo para o passo 2..."
sem "os tempos da receita são 10 minutos no passo 3".
**Temperatura do ingrediente** (T-366 / BUG-L64, 2026-12-20; esclarecimento do analista, consequência direta da
parte 1: a receita traz o dado). Pergunta com "ambiente" sobre um ingrediente cuja linha diz "temperatura ambiente"
responde pelo ingrediente, não pelo forno nem pelo fogo, e não diz "a receita não informa". Ex.: ingrediente "manteiga
em temperatura ambiente"; "a manteiga é em temperatura ambiente?" → "Sim: a receita pede manteiga em temperatura
ambiente." Pergunta sobre outro ingrediente cuja linha não diz isso ("o ovo é em temperatura ambiente?") segue as
regras de temperatura (P4) e nunca responde pelo ingrediente errado. Conferência 2026-12-20 (BAIXO): o "Sim:" soa
errado em pergunta de alternativa ou troca ("é gelada ou em temperatura ambiente?", "posso usar derretida em vez de
temperatura ambiente?"); recomendação: falar só "A receita pede <ingrediente>." (texto final com o designer-ux). Aplicado em 2026-12-20:
a fala é "A receita pede <ingrediente>." (sem "Sim:"; TEXTOS.md atualizado).
Casos de borda:
- pergunta sobre a receita inteira ("quanto tempo leva a receita toda?", "quanto falta?") continua somando os tempos
  informados (RN-002); a regra do passo sem tempo vale quando a pergunta aponta um passo;
  - **um tempo só** (T-225, BUG-M4-12): "1h30", "1h 30min", "1 hora e 30 minutos", "uma hora e meia" e "1:30" = 90
    minutos, somados uma vez. Horário do relógio ("às 10:30", "pelas 10:30", "até as 10:30") não é tempo e não entra
    na soma;
  - **faixa de tempo** (BUG-L50/T-336; decisão do analista, 2026-12-15): dois tempos ligados só por "a", "até" ou
    "ou" no mesmo passo ("20 a 30 minutos", "1:30 a 2:00", "1h a 1h30", "30 minutos ou 1 hora") são **um tempo só**
    e, na soma da receita inteira, vale a **ponta maior** (quem planeja precisa do tempo suficiente). Ao ler o passo,
    a faixa é dita como está (RN-002). Ex.: passos "Asse por 1:30 a 2:00." e outro com 10 minutos → total 2 horas e
    10 minutos, nunca 3 horas e 40. "Asse por 1h a 1h30." + 10 minutos → 1 hora e 40 minutos. Faixa escrita ao
    contrário ("1h30 a 1h"): vale a maior (1h30); hoje o código pega a segunda ponta (BAIXO, raro). Tempos separados
    por outra palavra ou pontuação ("Asse por 20 minutos. Depois, 10 minutos") continuam sendo dois tempos;
  - **"N:NN" sem unidade e micro-ondas** (DONO, P28, 2026-12-14, opção b): "1:30" escrito sem unidade é **horas e
    minutos**, salvo quando o **próprio passo** cita micro-ondas: aí é **minutos e segundos**.
    Passo "cita micro-ondas" = o texto do passo, sem diferenciar maiúsculas e acentos, tem "micro-ondas",
    "microondas" ou "micro ondas"; ou a palavra "micro" sozinha ("leve ao micro por 1:30"; DONO, 2026-12-20). Não contam: "micro" dentro de outra palavra
    ("microverdes"), micro-ondas citado só em **outro** passo ou só no título.
    Unidade escrita depois do número manda, com ou sem micro-ondas: "1:30 h"/"1:30h" = 1 hora e 30 minutos;
    "1:30 min" = 1 minuto e 30 segundos.
    Fala (DONO, 2026-12-20): singular e zeros omitidos: "1:30" → "1 minuto e 30
    segundos"; "0:45" → "45 segundos"; "2:00" → "2 minutos"; "10:00" → "10 minutos".
    Soma da receita inteira (DONO, 2026-12-20): somam-se os segundos. Total **abaixo de 10 minutos**: dito em
    minutos e segundos, sem arredondar (designer-ux, R-07; abaixo de 1 minuto, só segundos). Total **de 10 minutos
    para cima**: arredondado ao minuto mais próximo (30 segundos para cima), em horas e minutos a partir de 60.
    Ex.: passos "micro-ondas por 1:30" e "micro-ondas por 2:00" → "3 minutos e 30 segundos". Passos "micro por
    0:45" só → "45 segundos". Passos "micro-ondas por 9:30" e "por 0:40" (micro-ondas) → 10 min 10 s → "10 minutos".
    Ex.: passos 1 "Aqueça o leite no micro-ondas por 1:30." e 2 "Asse por 40 minutos." → passo 1 = 1 minuto e 30
    segundos; total ≈ 42 minutos (41,5 arredondado). Passo "Deixe crescer por 1:30." (sem micro-ondas) = 1 hora e 30
    minutos. Passo 1 "Derreta o chocolate no micro-ondas." e passo 2 "Deixe gelar por 1:30." → passo 2 = 1 hora e 30
    minutos (o micro-ondas é de outro passo);
  - **nome do alimento sozinho** (DONO, P29, 2026-12-14, opção b): o nome do alimento sozinho **não** aponta passo que
    não cozinha nem processa (lavar, cortar, picar, separar, abrir), mas aponta passo que cozinha ou processa
    (refogar, assar, cozinhar, deixar crescer, gelar etc.). Se o passo apontado traz o tempo, o modo local responde
    (RN-002); se não traz, no gratuito a resposta é só "A receita não informa um tempo para o passo N..." (sem
    consultar IA); a referência geral da parte 3 só existe no plano pago.
    Ex.: "quanto tempo o feijão leva?" com "Lave o feijão." e "Cozinhe na pressão por 30 minutos." → o passo com 30
    minutos. "quanto tempo a cebola leva?" com "Refogue a cebola." e "Cozinhe o macarrão por 10 minutos." → "A
    receita não informa um tempo para o passo 1...". Nunca o tempo do macarrão;
  - **empate** (T-225, CONFIRMADO PELO DONO em 2026-12-22, como no código): a pergunta combina igualmente com dois passos
    (ex.: "a massa descansa quanto tempo?" com "Sove a massa." e "Deixe a massa crescer por 1 hora.") → responde o que
    tem tempo; sinônimos de processo contam (fermentar = crescer, gelar = geladeira);
  - **preaquecer** (BUG-M4-09): receita sem passo que mande preaquecer, só "forno preaquecido ... por 40 minutos" →
    "A receita não informa um tempo para preaquecer o forno. Ela só pede o forno já quente no passo N." (no plano pago, vai à IA);
    nunca os 40 minutos, que são do assar;
- **fogo ou temperatura de um passo sem esse dado** (DONO, P4, 2026-12-13): mesma regra do passo sem tempo. Ex.:
  passos 2 "Refogue a cebola." e 5 "Cozinhe em fogo baixo por 20 minutos."; cozinhando no passo 2, "qual o fogo?" →
  "A receita não informa o fogo para o passo 2. Em geral, refoga-se em fogo médio." (plano pago); no gratuito, só a
  primeira frase. Nunca "fogo baixo" (é do passo 5). Passo de forno com graus e sem fogo (ex.: "Leve ao forno a 180 graus"):
  "qual o fogo?" responde só os graus do próprio passo ("O passo 2 não usa fogo: o forno deve estar a 180 graus.").
  Implementação: feita (a9ab196; passo de forno em ce0b74c, reconferência de 2026-12-13);
  - **fogo de passo nomeado** (DONO, 2026-12-20, T-284, recomendação do analista; implementado em a9ab196): se a
    fala cita outro passo pelo que ele faz ("qual o fogo da cobertura?"), responde sobre esse passo, não sobre o atual
    (mesma lógica do "pelo ingrediente ou técnica que ele cita" acima);
  - **temperatura do forno** (DONO, 2026-12-20, T-284, recomendação do analista): "qual a temperatura do forno?" (fala
    que cita "forno" ou "preaquecer/pré-aquecer") responde a temperatura do forno informada na receita em qualquer
    passo, sempre dizendo de qual passo ela vem ("O forno deve estar a 180 graus, no passo 3"), porque o forno é
    preaquecido antes do passo que o usa; dentro e fora do preparo. Já "qual a temperatura?" **sem citar forno**,
    **durante o preparo**, segue o passo atual, como o fogo: graus do passo, ou fogo do passo, ou "A receita não
    informa a temperatura para o passo N. Ele diz: {texto}."; se a fala cita outro passo pelo que ele faz ("qual a
    temperatura para assar?", "da cobertura"), vale esse passo (fogo de passo nomeado). Fora do preparo, sem citar
    forno, continua respondendo pela receita inteira (como hoje).
    Ex.: passos 2 "Refogue a cebola." e 5 "Asse a 180 graus por 30 minutos."; no preparo, passo 2: "qual a
    temperatura?" → "A receita não informa a temperatura para o passo 2. Ele diz: Refogue a cebola."; "qual a
    temperatura do forno?" → "O forno deve estar a 180 graus, no passo 5: ..."; "qual a temperatura para assar?" → a
    do passo 5. Na lista de ingredientes, "qual a temperatura?" → "O forno deve estar a 180 graus, no passo 5: ...".
    Implementação: feita (da26359/a5a33ed, `_temperatureAnswer`; conferência de 2026-12-20);
- dado de segurança alimentar: ver RN-004;
- **alimento que a receita não cita** (T-338, item (c) do T-225; decisão do analista, 2026-12-15; aplica a RN-001 e
  o "nunca citar o tempo de outro passo"): pergunta de tempo ("quanto tempo cozinha/leva/demora/assa o X?") cujo
  objeto é um alimento que **não aparece** no título, nos ingredientes nem em nenhum passo (comparação em singular e
  plural, sem acentos) e que **não é palavra genérica** → "A receita não fala de {X}. Os ingredientes são: {lista}."
  (confiança média; receita sem ingredientes: só a primeira frase). Nunca o tempo de um passo.
  Ex.: "Macarrão ao sugo" (macarrão, molho de tomate, sal; passo 2 "Cozinhe o macarrão por 10 minutos."): "quanto
  tempo cozinha o arroz?" → "A receita não fala de arroz. Os ingredientes são: macarrão, molho de tomate e sal."
  Nunca "No passo 2: Cozinhe o macarrão por 10 minutos.". Idem "quanto tempo cozinha o frango?".
  **Como achar o alimento (lista fechada; decisão do analista na reconferência de 2026-12-15, commit f533588,
  substitui o critério "palavra depois do verbo" e as listas de palavras genéricas de 108b7b5):** a resposta só
  dispara em pergunta de tempo, fogo ou temperatura cuja fala contém, **em qualquer posição** ("quanto tempo cozinha
  o arroz?", "quanto tempo o arroz leva?", "o arroz cozinha quanto tempo?"), uma palavra da **lista de alimentos
  comuns** (singular ou plural, sem acentos: arroz, feijão, carnes e cortes, peixes e frutos do mar, ovo, legumes,
  verduras, grãos, laticínios, frutas, castanhas etc.; a lista vive no código, `_commonFoods`) e **nenhum** alimento
  da lista citado na fala aparece no título, nos ingredientes ou nos passos (comparação tolerante, palavra parecida
  conta como presente). O {X} da resposta é o primeiro alimento ausente. Ex.: "quanto tempo dura o cozimento do
  arroz?" no macarrão → "A receita não fala de arroz. ..."; "o arroz e o frango, quanto tempo?" numa receita de
  frango → caminho normal (um deles está na receita).
  A lista **não pode conter**: nomes de prato ou tipo de preparo (bolo, pão, torta, pudim, sopa, manjar, hambúrguer,
  almôndega etc.: a pessoa fala do que está fazendo, mesmo que o título não diga, BUG-M4-14); genéricos (massa,
  carne, molho, caldo, creme, recheio, legume, verdura etc.); palavras de uso comum fora da cozinha na fala falada
  ("pera", de "pera aí"). Termos-família (peixe, macarrão, porco, marisco, cogumelo, mandioca, frango) entram na
  lista **com o mapa de famílias** abaixo (DONO, 2026-12-20, T-357). Palavra fora da lista (processo: cozimento, fervura, descanso; utensílio; advérbio;
  alimento raro) **nunca dispara** e segue o caminho normal, que já é proibido de citar o tempo de outro passo (P29).
  Risco aceito (BAIXO): alimento fora da lista numa receita que não o cita segue o caminho normal.
  Pergunta de presença "quanto tempo leva o X?" é pergunta de duração, não "a receita leva X?" (BUG-L59).
  **Mapa de famílias** (DONO, 2026-12-20, T-357, opção (b): "pode seguir"; substitui a opção (a) aplicada em
  f533588, que tirava esses termos da lista). Cada família tem um **termo geral** e **membros**:

  | Termo geral (dispara) | Membros (contam como presença do termo geral) |
  |---|---|
  | peixe | salmão, tilápia, bacalhau, atum, sardinha, merluza, pescada, pescadinha, truta, robalo, linguado, cação, tambaqui |
  | marisco (e "fruto(s) do mar") | camarão, lula, polvo, mexilhão, lagosta, caranguejo, siri, ostra, vieira, sururu |
  | macarrão | espaguete, spaghetti, penne, talharim, fettuccine, linguine, fusilli, parafuso, rigatoni, farfalle, gravatinha, lasanha, canelone, nhoque, miojo |
  | porco | lombo, lombinho, pernil, costelinha, bisteca, suíno, suína, leitão, bacon, toucinho, panceta, linguiça, calabresa |
  | frango (já feito) | galinha, peito, coxa, sobrecoxa, asa, asinha, coxinha |
  | cogumelo | champignon, shimeji, shiitake, portobello, funghi |
  | mandioca = aipim = macaxeira | (sinônimos: qualquer um vale pelos três) |

  Regras do mapa (singular/plural e acentos como no resto da lista; comparação tolerante igual):
  1. **Termo geral na fala**: conta como presente se a receita (título, ingredientes ou passos) cita o termo geral
     **ou qualquer membro**. Ex.: "quanto tempo assa o peixe?" em "Salmão assado" → caminho normal.
  2. **Membro na fala**: conta como presente se a receita cita o **próprio membro** ou o **termo geral** (o "peixe"
     da receita pode ser o salmão da pessoa). Membro diferente **não** conta: são alimentos diferentes. Ex.: "quanto
     tempo assa o salmão?" em "Tilápia grelhada" → "A receita não fala de salmão. Os ingredientes são: ...".
     Exceção: sinônimos (mandioca/aipim/macaxeira; espaguete/spaghetti; frango/galinha) valem um pelo outro.
  3. **Membros que disparam sozinhos** (entram em `_commonFoods`, além dos que já estão): espaguete, spaghetti,
     penne, talharim, fusilli, champignon, shimeji, shiitake, aipim, macaxeira, truta, robalo, ostra. Membros que são
     **nome de prato ou palavra ambígua** (lasanha, canelone, nhoque, miojo, calabresa, suíno/suína,
     leitão, peito, asa, coxinha, parafuso, gravatinha) **só contam para presença**, nunca disparam (BUG-M4-14 e lado
     seguro). Bacon e linguiça **disparam** como alimento próprio (já estavam na lista do T-338; não são ambíguos) e
     também contam como presença de porco (decisão do analista na conferência de 2026-12-20).
  3a. **"Dourado" e "pintado" fora do mapa** (decisão do analista na conferência de 2026-12-20): são adjetivos comuns
     em receita ("até ficar dourado"); como membro de peixe, fariam "peixe" contar como presente em qualquer receita
     dourada. Ex.: "Frango assado" com passo "asse até ficar dourado": "quanto tempo assa o peixe?" → "A receita não
     fala de peixe. ...". Peixe dourado/pintado só é reconhecido se a receita disser "peixe".
  3b. "Fruto(s) do mar" **na fala** dispara como o termo geral marisco (igual a "marisco").
  4. **Fora do mapa de propósito**: "filé" (filé mignon é boi) e "massa" (massa de bolo, de pão) não são membros de
     peixe, frango nem macarrão.
  5. **Lombo e pernil que não são de porco** (mesma lista da T-337, RN-004): "lombo/pernil (de/do/da) bacalhau,
     salmão, boi, cordeiro..." **não** contam como membro de porco. Ex.: "quanto tempo cozinha o porco?" em "Lombo de
     bacalhau" → "A receita não fala de porco. ..."; em "Lombo assado" → caminho normal.
  Exemplos (resposta de tempo do caminho normal = formato atual, "No passo N: {texto}."):
  - "Salmão assado" (salmão, limão, sal; passo 2 "Asse o salmão por 25 minutos."), "quanto tempo assa o peixe?" →
    "No passo 2: Asse o salmão por 25 minutos.".
  - "Frango assado" (frango, alho, sal), "quanto tempo cozinha o peixe?" → "A receita não fala de peixe. Os
    ingredientes são: frango, alho e sal." Nunca o tempo do frango.
  - "Peixe ao forno" (filé de peixe; "Asse o peixe por 20 minutos."), "quanto tempo assa a tilápia?" → caminho
    normal (passo com 20 minutos).
  - "Espaguete à carbonara" ("Cozinhe o espaguete por 8 minutos."), "quanto tempo cozinha o macarrão?" → o passo
    com 8 minutos. "Bolo de cenoura" ("Despeje a massa na forma."), "quanto tempo cozinha o macarrão?" → "A receita
    não fala de macarrão. ...".
  - "Escondidinho de aipim", "quanto tempo cozinha a mandioca?" → caminho normal. "Strogonoff" com champignon,
    "quanto tempo refoga o cogumelo?" → caminho normal. "Moqueca de camarão", "e o marisco, quanto tempo?" → caminho
    normal. Receita com bacon e sem outro porco, "quanto tempo frita o porco?" → caminho normal (bacon é porco).
  Risco aceito (BAIXO): membro fora do mapa (peixe regional, formato de massa raro) segue o caminho normal ou, se o
  termo geral for perguntado e a receita só citar esse membro raro, responde "A receita não fala de peixe..."; o
  mapa pode crescer sem decisão do dono (ajuste de lista, mesma regra).
  Implementação: pendente (T-357).
**Texto exato da fala local** (B2, 2026-12-14, ver `DECISOES.md`): "A receita não informa um tempo para o passo {N}.
Ele diz: {texto}." e "A receita não informa o fogo para o passo {N}. Ele diz: {texto}." (+ aviso da RN-004 P15 quando
couber). A redação é do designer-ux, que pode trocá-la sem mudar o sentido, para a família toda.
Origem: DONO (2026-12-07; escopo e passo sem tempo em 2026-12-13; fogo/temperatura em 2026-12-13, P4).
Implementação: parcial (ver `MUDANCAS.md`).

**RN-004 · Segurança alimentar na referência geral.** (DONO, 2026-12-13; implementação: parcial, ver `MUDANCAS.md`.)
No lançamento (só modo local, RN-027) valem a recusa local por tema e o aviso P15 na leitura do passo; as partes sobre
a fala da IA (referência geral, pós-filtro, recusa no backend) ficam valendo para o plano pago e devem ser
reconferidas antes de ligá-lo.
Quando a referência geral (RN-003) envolver aves, carne moída, carne de porco, peixes, frutos do mar ou ovos:
- nunca dar só um tempo: sempre dizer como conferir que está cozido por inteiro (sem partes rosadas no centro, suco
  claro, clara e gema firmes quando for o caso);
- nunca sugerir menos cozimento do que a receita indica, nem ponto malpassado para aves, carne moída ou porco;
- **nunca citar temperatura interna em graus** (DONO, P3, 2026-12-13): só sinais de cozimento. Reabrir só com fonte
  oficial definida com o juridico.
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
**Receita que contraria esta regra** (DONO, P15, 2026-12-13). O passo da receita é lido como está (RN-002) e,
quando cita **aves, carne moída ou carne de porco** num passo de cozimento, a resposta ganha um aviso curto de como
conferir (texto abaixo). Vale no modo local e na IA, sempre que o
passo for lido (passo atual, próximo, explicação, tempo do passo). A tela não muda.
Texto do aviso (alterado em 2026-12-13 pelo designer-ux, M6, sem mudar o sentido; ver `MUDANCAS.md`): "Antes de
servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro." (interpretador local e
`backend/src/prompt.js`). Antes: "Confira se não há parte rosada no centro e se o suco sai claro."
Ex.: passo "Grelhe o hambúrguer por 2 minutos de cada lado e sirva malpassado." → lê o passo + o aviso. Nunca omitir
o passo, trocar o tempo ou dizer "não faça isso".
Ex.: passo "Frite o frango por 10 minutos." → lê o passo + o aviso. Passo "Corte o frango em cubos." (sem cozimento)
→ sem aviso.
Casos de borda: peixes, frutos do mar e ovos não recebem aviso automático na leitura do passo (seguem só as
salvaguardas acima, na referência geral); o aviso não marca, desmarca nem muda o passo (RN-005).
Termos e verbos usados no código (ce0b74c; lista do analista na conferência de 2026-12-13, confirmada pelo DONO em
2026-12-20, T-284): carne = frango, galinha, peru, pato, chester, coxa, sobrecoxa, asa/asinha, codorna, "<carne | frango |
peru | porco | patinho | acém | músculo | alcatra | fraldinha> moído/moída", hambúrguer, almôndega, porco,
suíno/suína, lombo, pernil, linguiça, bisteca, costelinha de porco; cozimento = cozinhar/cozido, assar, fritar,
frigideira, grelhar, dourar, selar, refogar, ferver/fervente, forno, panela, fogo, chapa, brasa, churrasqueira,
airfryer, micro-ondas. "Moído" só conta depois de carne ou corte da lista, para não avisar em "pimenta moída". O aviso
é dito **uma vez** por leitura de passo, inclusive nas respostas de ingrediente ("o frango entra no passo 2: ..." +
aviso).
Implementação desta parte: feita (a9ab196; termos novos e aviso uma vez em ce0b74c, reconferência de 2026-12-13).
Fora da lista por decisão (DONO, 2026-12-20, T-284, com a lista): "bacon", "toucinho" e "panceta" não disparam o
aviso (são curados/defumados e ficam rosados mesmo prontos: o aviso "por dentro não pode ficar rosado" seria errado).
"Carne bovina/suína moída" e "lombinho" passaram a disparar no app e no backend (T-313, 2026-12-14). No backend,
"lombo de bacalhau/salmão/atum/peixe/tilápia/merluza/pescada" não conta como porco. Desde o T-322 (parcial,
2026-12-14), no app e no backend: "lombo de cordeiro/carneiro/cabrito/boi/vitela" e "lombo bovino", "pernil de
cordeiro/carneiro/cabrito" também não (não são porco nem estão na P15); "lombo" e "pernil" sozinhos continuam
disparando. Plurais "lombos"/"pernis" passaram a disparar (BUG-L55, conferido em 108b7b5).
**Lombo e pernil que não são de porco** (T-337, decisão do analista, 2026-12-15; substitui as listas acima, que
eram diferentes para lombo e pernil): "lombo"/"lombos" e "pernil"/"pernis" **não** disparam o aviso quando vêm
seguidos de: conector opcional "de", "do", "da", "dos" ou "das" + uma palavra (singular ou plural) desta lista
única, igual para lombo e pernil, no app e no backend: bacalhau, salmão, atum, peixe, tilápia, merluza, pescada,
cordeiro, carneiro, cabrito, boi, vaca, novilho, novilha, vitela, bovino. Sem diferenciar maiúsculas e acentos.
Ex.: sem aviso: "lombo do boi", "lombo de vaca", "lombo da vaca", "lombo de novilho", "lombo bovino", "pernil
bovino", "pernil de vitela", "pernil de boi", "pernil do cordeiro", "lombo do bacalhau". Com aviso: "lombo", "lombo
de porco", "lombo suíno", "pernil", "pernil suíno", "pernil de porco", "lombo à mineira" (palavra seguinte fora da
lista). A exclusão vale só para aquela ocorrência: "Asse o lombo de boi com linguiça por 1 hora." continua com aviso
(linguiça). Fora da lista (lado seguro, recebe aviso; BAIXO): "lombo de carne bovina", "lombo de bezerro", "lombo
de búfalo".
**Fogo desligado** (BUG-L25; DONO, 2026-12-20, T-284, recomendação do analista): passo que só cita o fogo para
desligá-lo ("Desligue o fogo e junte o frango desfiado") **recebe o aviso**, como hoje (o frango vai a uma panela
quente e o aviso é inofensivo; tirar exigiria reconhecer negação de cozimento, com risco de calar o aviso em passo que
cozinha). Descartada: não avisar quando o único termo de cozimento for "desligue/apague o fogo". Código já cumpre;
o teste do BUG-L25 passa a exigir o aviso.
Pós-filtro da IA (T-224; ampliado em T-310 a T-313 com aprovação do DONO em 2026-12-14): a fala da IA passa por um
filtro no backend (`backend/src/foodSafety.js`). Receita "de risco" = ave, moída ou porco no título, nos ingredientes,
nos passos ou na própria fala. (0) Frase da fala com 15+ caracteres que está inteira dentro de um passo (sem contar "Passo N:")
nunca sai, mesmo com graus ou "malpassado" (RN-002; o aviso P15 ainda é acrescentado). (i) Retira a frase com graus
quando há contexto de temperatura interna: "interna", "termômetro", "miolo", "núcleo" sempre; "centro / meio / por
dentro / perto do osso" ou "atinge/chega a N graus" (receita de risco) só ligados ao número e se a frase não cita
forno, grade ou preaquecer/pré-aqueça; e, em receita de risco, qualquer número de 40 a 99 graus (decisão técnica do T-224: forno
doméstico não trabalha nessa faixa). Ex.: "asse na grade do meio a 180 graus" fica; "o frango está pronto aos 74
graus" sai. (ii) Em receita de risco, retira frase que apresenta como aceitável malpassado, mal cozido, ao ponto, cru,
rosado (inclusive "levemente rosado"), sangrando ou vermelho; só a negação que proíbe livra a frase ("não/nunca/
jamais" + pode/deve/deixe/sirva/coma/fique/tire, ou "evite": "não pode ficar rosado", "nunca sirva malpassado"
ficam); "não tem problema", "sem problema", "sem medo", "não se preocupe" são permissão e a frase sai, inclusive com a
negação no meio ("não pode ter medo de deixar rosado" sai). "Não precisa lavar o frango cru" fica (não fala de ponto);
"salada/legumes/verduras/frutas/cebola/tomate crus" e "molho/sal rosado" falam de outro alimento e ficam.
(ii-b) Peixes, frutos do mar e ovos (T-312): a frase da IA que cita peixe/fruto do mar/ovo (gema, clara) **e** um ponto
da lista do item (ii) como aceitável sai ("pode servir o salmão cru", "pode usar as gemas cruas"), sem aviso automático;
o passo da receita lido como está continua valendo (item 0; sushi, ceviche, mousse). "Menos cozimento que a receita"
(ex.: IA sugerir tirar o peixe antes do tempo do passo) segue só no prompt (risco aceito pelo DONO).
**Afinação** (T-322, BAIXO 4; DONO, 2026-12-20, recomendação do analista): para peixe, fruto do mar e ovo, a frase
só sai quando **ela mesma nomeia** o alimento (peixe, membro da família da RN-003, fruto do mar, ovo, gema, clara de
ovo); frase com "rosado/ao ponto/malpassado" que **não nomeia** o alimento fica. "Clara(s)" só conta como ovo quando
é substantivo ("a clara", "as claras", "clara(s) de ovo", "claras em neve"), não como cor ("calda clara", "o caldo
sai claro"). Ex. (receita "Salmão grelhado", plano pago): "Pode servir o salmão ao ponto." sai; "Pode servir
levemente rosado por dentro." fica (não nomeia o peixe); "A calda fica clara; pode servir ao ponto." fica ("clara" é
cor); "Pode usar as gemas cruas." sai. Não muda: em receita de ave/moída/porco vale o item (ii), com qualquer frase. A repetição do aviso em falas de
tempo sem carne (T-310) continua aceita (caso aceito acima).
(iii) Acrescenta o aviso, em receita de risco, quando uma frase foi retirada, ou a fala cita ave/moída/porco +
cozimento, ou (T-310) a resposta é de informação (`general` = referência geral, `recipe_info`, `explain_step`,
`ingredient_info`) e fala de cozimento ou de tempo, mesmo sem citar a carne ("em geral leva mais de uma hora").
Nunca nas listas de ingredientes. Não acrescenta se a fala já diz como conferir: "não/nunca pode/deve/fique ...
rosado", "sem parte rosada/crua", caldo/suco claro, "cozido por inteiro" ("até ficar rosado" não conta).
Ex.: receita "Frango assado", "quanto tempo em média leva?" → "Em geral, de 1 hora a 1 hora e 30 minutos. Antes de
servir, corte um pedaço: ...". Caso aceito: na mesma receita, explicar um passo sem carne ("cozinhe o arroz por 15
minutos") também ganha o aviso (inofensivo; no modo local, não).
(iv) Fala que ficou vazia vira o aviso (receita de risco) ou "Esse detalhe eu não consigo te passar com
segurança. Para conferir, corte no meio e veja se está cozido por inteiro, sem parte crua. Posso continuar te ajudando
com a receita." (designer-ux, 2026-12-14).
(v) Recusa por tema no backend (T-311): validade/conservação/sobras e saúde (alergia, intolerância, celíaco,
diabético, gestante, amamentação, bebê) recebem a recusa fixa **antes** de chamar a IA e sem gastar a cota da RN-024,
com os mesmos gatilhos do interpretador local (inclusive a exceção do gatilho que está num passo, RN-002): "Sobre
<validade e conservação de comida | saúde e restrições alimentares> eu não dou orientação: é melhor seguir uma fonte
confiável ou um profissional de saúde. Posso continuar te ajudando com a receita." (`action: general`). Conservas e
fermentação seguem só no prompt. Status: ver `MUDANCAS.md` (2026-12-14).
Origem: PROPOSTA do analista (2026-12-07), adotada como está pelo DONO em 2026-12-13; temperatura interna e receita
contrária pelo DONO em 2026-12-13 (P3, P15).

**RN-005 · Pergunta não muda o preparo.** Pergunta só de informação nunca marca nem desmarca ingrediente ou passo, e
**não muda o passo atual nem o modo** (ingredientes/passos).
Ações de informação: `recipe_info`, `ingredient_info`, `explain_step`, `help`, `smalltalk`, `decline`, `general`,
`repeat_last`.
Ex.: passo 2 marcado, fala "quanto tempo demora o macarrão?" → responde; o passo 2 continua marcado, mesmo que a IA
devolva `uncheckSteps`.
Ex.: no passo 4, fala "quanto tempo leva o macarrão do passo 2?" ou "explica o passo 2" → responde sobre o passo 2;
o passo atual continua o 4 e o modo não muda. Para ir ao passo, a pessoa pede ("vai para o passo 2").
**Ingrediente atual** (DONO, P5, 2026-12-13): pergunta de informação também não muda o indicador de qual
ingrediente pegar agora. Ex.: separando ingredientes, indicador no leite; "quanto de açúcar vai?" → responde; o
indicador continua no leite, mesmo que a IA devolva `ingredientIndex` do açúcar. Implementação: feita (833744d).
**Navegação da separação** (DONO, P25, 2026-12-13): "qual o próximo ingrediente?" e "o que falta pegar?"
(`next_ingredient`, `missing_ingredients`) não são ações de informação: continuam mudando o indicador para o próximo
ingrediente a pegar. Ex.: indicador no leite (já separado), "qual o próximo ingrediente?" → responde com o açúcar e o
indicador vai para ele.
"Próximo" **sem dizer passo nem ingrediente**, separando ingredientes (DONO, 2026-12-20, T-283, opção A,
recomendação do analista; descartadas: (B) manter o código, (C) as duas falas leem o próximo passo): "próximo" segue
o modo. Separando ingredientes, "qual o próximo?" fala do ingrediente e move o indicador (P25, como hoje);
"lê/repete/fala o próximo" lê o próximo ingrediente a pegar **sem mover** o indicador (ação de informação). Com a
palavra "passo" ou "ingrediente", a palavra manda ("lê o próximo passo" → P16, passo 1 se nenhum concluído).
Vale só para falas com "próximo/próxima/seguinte"; "o que faço depois?", "o que vem depois?" e "anterior" não mudam
(seguem a P16 e a P26: falam do passo).
"Próximo ingrediente a pegar" = o mesmo cálculo da P25: o primeiro não separado a partir do indicador (se o
indicador está num ingrediente ainda não separado, é ele mesmo). Todos separados → a mesma fala de "todos separados"
da P25, sem mover.
Ex.: indicador no leite (já separado), açúcar ainda não: "qual o próximo?" → "Próximo ingrediente: 2 xícaras de
açúcar." e o indicador vai ao açúcar; "lê o próximo" → "O próximo ingrediente é 2 xícaras de açúcar." e o indicador
fica no leite; "lê o próximo passo" → "O passo 1 é: ...". Texto da fala nova com o designer-ux (pode trocar sem
mudar o sentido). Implementação: feita (da26359/a5a33ed, `_repeatIntent`; conferência de 2026-12-20).
**"Lê o próximo ingrediente" só lê** (DONO, 2026-12-20, T-367 / BUG-L65, recomendação do analista): separando
ingredientes, "lê o próximo ingrediente" e as variações ("lê o próximo, por favor", "lê o próximo ingrediente, por
favor") leem o próximo ingrediente a pegar **sem mover** o indicador (mesmo cálculo e fala de "lê o próximo"),
coerente com "lê o próximo passo" (P26). "Qual o próximo ingrediente?" continua movendo (P25).
Fora da separação (modo passos), "lê o próximo ingrediente" **não** vira "próximo passo": não lê nem move o passo.
Ex.: indicador no leite (separado), açúcar não: "lê o próximo ingrediente, por favor" → "O próximo ingrediente é 2
xícaras de açúcar." e o indicador fica no leite. Cozinhando no passo 1: "lê o próximo ingrediente" → não lê o passo 2.
Modo passos (DONO, 2026-12-20, "só lê, sem mover o marcador", vale em qualquer modo): "lê/repete o próximo
ingrediente" só lê o próximo ingrediente (`ingredient_info`, sem `ingredientIndex`), sem ler nem mover o passo.
Implementação: feita (99b2fda e commit seguinte, `_wantsReadOther`/`_repeatIntent`); lacunas (a) e (b) da
conferência de 2026-12-20 fechadas.
**"Lê/repete o ingrediente anterior" só lê** (T-378, 2026-12-20; recomendação do analista, implementada por
autorização "fazer tudo"; **CONFIRMADA PELO DONO em 2026-12-20**). Espelho do "lê o próximo ingrediente" (T-367), em
qualquer modo: "repete/lê/fala o ingrediente anterior" lê o ingrediente **imediatamente antes do indicador na ordem da
lista** (índice atual - 1), separado ou não, **sem mover** o indicador e sem ler nem mover o passo
(`ingredient_info`, sem `ingredientIndex`). Fala: "O ingrediente anterior é <ingrediente no formato da RN-013>."
Indicador no 1º ingrediente (ou separação ainda sem indicador) → "Você está no primeiro ingrediente, não tem
ingrediente antes dele." (espelho da P17; texto final com o designer-ux). Todos separados (indicador além do fim) →
lê o último da lista. "Repete o anterior" **sem** a palavra "ingrediente" continua falando do passo (P26, linha da
T-283). Ex.: lista farinha, ovos, leite; indicador no leite: "repete o ingrediente anterior" → "O ingrediente anterior
é 3 ovos." e o indicador fica no leite; cozinhando no passo 4, a mesma fala → lê os ovos e continua no passo 4.
Indicador na farinha → "Você está no primeiro ingrediente, não tem ingrediente antes dele.".
**"Ingrediente(s) do passo anterior" fala do passo** (T-387 / BUG-L72, 2026-12-20; recomendação do analista,
**CONFIRMADA PELO DONO em 2026-12-20**, opção A). Quando a fala tem "passo/etapa" junto de "anterior" ("do passo anterior", "no
passo anterior", "da etapa anterior"), o "anterior" é do **passo**, mesmo com a palavra "ingrediente": a fala não cai na
T-378. O assistente lista os ingredientes usados no passo antes do passo atual (passo atual - 1), **sem mover** passo,
indicador nem modo (`ingredient_info`, sem `step` nem `ingredientIndex`). Singular ou plural, a resposta lista todos.
Fala: "O passo <N> usa <ingredientes no formato da RN-013, unidos por "e">." Passo sem ingrediente reconhecido →
lê o passo: "O passo <N> não usa ingrediente da lista. Ele diz: <texto do passo>." (texto do designer-ux) No 1º passo (ou sem passo iniciado, ex.:
separando ingredientes) → "Você está no primeiro passo, não tem passo antes dele." (texto da P17). Receita sem passos →
fala de "sem passos de preparo" já usada. Textos finais com o designer-ux.
Ex.: passos 1 "peneire a farinha", 2 "bata os ovos com o leite", 3 "junte o açúcar"; no passo 3: "repete o ingrediente
do passo anterior", "os ingredientes do passo anterior" e "que ingrediente vai no passo anterior?" → "O passo 2 usa 3
ovos e 1 xícara de leite."; o passo continua o 3. No passo 1 → "Você está no primeiro passo, não tem passo antes dele.".
"Repete o ingrediente anterior" (sem "passo") segue a T-378; "repete o anterior" (sem "ingrediente") segue a P26.
Implementação: feita em `d54110b` (`_previousStepIngredientsIntent`, `_ingredientsOfStep`).
**"Ingredientes do passo N" lista sem mover** (DONO, 2026-12-20, T-387: "vale para passo N"; formas e bordas
definidas pelo analista no mesmo dia). Mesma resposta do "passo anterior", para o passo citado, em qualquer modo, **sem
mover** passo, indicador nem modo (`ingredient_info`, sem `step` nem `ingredientIndex`).
Formas que entram (N = número, por extenso, ordinal, "último" ou "primeiro", como já lidos em `_findStepReference`):
(a) a palavra "ingrediente(s)" + passo N: "quais os ingredientes do passo 3?", "qual ingrediente vai no passo 3?",
"repete/lê/fala os ingredientes do passo 3", "ingredientes do terceiro passo", "do passo três", "do último passo";
(b) sem a palavra "ingrediente", "o que vai/entra/usa/leva/uso/eu uso/precisa no passo N?" e "o que o passo N
usa/leva?". **Não entram** (seguem como hoje): "o que faço/faz/é para fazer no passo N" e "explica o passo N" (leem o
passo, P26); "quanto de açúcar vai no passo 3" (pergunta de ingrediente nomeado); tempo/temperatura do passo N.
Fala: "O passo <N> usa <ingredientes, RN-013, unidos por "e">."; passo sem ingrediente reconhecido → "O passo <N> não
usa ingrediente da lista. Ele diz: <texto do passo>." N sempre em algarismo na fala ("terceiro passo" → "O passo 3 usa ...").
Bordas:
- N fora do intervalo (ex.: "ingredientes do passo 9" numa receita de 4; "passo zero") → fala já usada no
  `_stepReferenceIntent`: "Essa receita tem só 4 passos. Quer que eu leia o passo atual?" (1 passo: "tem só 1 passo.");
  sem mover;
- N = passo atual → a mesma fala ("O passo 3 usa ..."), sem texto especial;
- receita sem passos → "Essa receita ainda não tem passos de preparo cadastrados.";
- ordem de mover vence: com "vai/vamos/ir/volta/pula/avança/segue/leva (para/pro/ao) passo N" ("vai para o passo 3 e
  lê os ingredientes") → vai ao passo 3 (`go_to_step`), como hoje;
- **"mostra/abre os ingredientes do passo N"** (DONO, 2026-12-20, T-387): com a palavra "ingrediente(s)" + passo N,
  "mostra/mostre/abre/abra" **lista sem mover** (forma (a)), como "quais os ingredientes do passo N" (antes movia).
  "Mostra/abre o passo N" **sem** a palavra "ingrediente" continua como hoje (vai ao passo). "Mostra os ingredientes"
  sem passo continua lendo a lista geral. Com verbo de ir junto ("vai para o passo 3 e mostra os ingredientes"), a
  ordem de mover vence (borda anterior). Ex.: cozinhando no passo 1, "mostra os ingredientes do passo 3" → "O passo 3
  usa 1 xícara de açúcar e 100 gramas de manteiga." e continua no 1; "mostra o passo 3" → vai ao passo 3;
- **"ingredientes do próximo passo"** (DONO, 2026-12-20, T-387 / BUG-L77): "próximo/seguinte" + "passo/etapa" com a
  forma (a) ("quais os ingredientes do próximo passo?", "ingredientes da próxima etapa", "do passo seguinte") ou a
  forma (b) ("o que vai/entra/usa/leva/precisa no próximo passo?") → lista os ingredientes do **passo atual + 1**,
  **sem mover**, na mesma fala: "O passo <N> usa <X e Y>." ou "O passo <N> não usa ingrediente da lista. Ele diz:
  <texto do passo>.". No **último passo** → "Você está no último passo, não tem passo depois dele. Quer que eu repita o
  passo <N>?" (texto do designer-ux, 2026-12-20; antes "Este é o último passo, não há próximo."; ver `docs/design/TEXTOS.md`).
  Também entram "o que leva/usa/precisa a próxima etapa?" (BUG-L81, implementado 2026-12-20).
  Fora do preparo (separando ingredientes ou receita só aberta), "próximo passo" segue a P16 (passo 1 se nenhum
  concluído; senão, o passo atual, o próximo a fazer); com todos os passos concluídos, a fala do último passo
  (analista, BAIXO; implementado 2026-12-20); se o indicador não estiver no último passo (passos marcados à mão),
  "Todos os passos já foram concluídos, não tem passo depois do último." sem oferecer repetir (designer-ux). Não confundir com a P16 no preparo: "qual o próximo (passo)?" e "o que faço depois?" **sem**
  "ingrediente" e sem "vai/entra/usa/leva/precisa" continuam avançando; "lê o próximo ingrediente" (sem "passo")
  segue a T-367. Ex.: receita de 4 passos; cozinhando no passo 1, "quais os ingredientes do próximo passo?" → "O passo
  2 usa 3 ovos e 1 xícara de leite." e continua no 1; no passo 4, a mesma fala → "Você está no último passo, não tem
  passo depois dele. Quer que eu repita o passo 4?" e continua no 4; no passo 1, "qual o próximo passo?" → avança ao 2 (P16);
- dois passos na mesma fala ("ingredientes dos passos 2 e 3", "do segundo passo e do passo 3") → responde só o
  **primeiro citado** (BUG-L79, implementado 2026-12-20 em `_findStepReference`: vale a referência que aparece
  primeiro na fala, qualquer que seja a forma: algarismo, extenso, ordinal ou "último passo").
- "passo zero" / "passo 0" → fora do intervalo (borda acima; BUG-L78, implementado 2026-12-20).
Ex.: receita de 4 passos, passo 3 "junte o açúcar e a manteiga"; cozinhando no passo 1, "o que vai no passo três?" →
"O passo 3 usa 1 xícara de açúcar e 100 gramas de manteiga." e continua no 1; "ingredientes do passo 9" → "Essa receita
tem só 4 passos. Quer que eu leia o passo atual?"; "vai para o passo 3" → vai ao 3.
Implementação: "passo anterior" feita (`d54110b`); "passo N" **implementada** (2026-12-20, diff sobre `d54110b`:
`_asksStepIngredients`, `_whatGoesInStep`, `_whatStepUses`, `_previousStepIngredientsIntent` com `_findStepReference`;
testes "T-387 passo N" em `test/assistente_lote_2026_12_20_test.dart`). "Mostra/abre os ingredientes do passo N" e
"ingredientes do próximo passo" (BUG-L77): **decididos pelo dono em 2026-12-20**, **implementados** no mesmo dia (diff
sobre `c0ef466`: `_asksNextStepIngredients` e `_previousStepIngredientsIntent`; testes em
`test/testador_t387_passo_n_test.dart`). **"O que vai/leva pro passo N"** (DECIDIDA pelo DONO em 2026-12-20, na
recomendação do analista; **implementada**, `_previousStepIngredientsIntent`, variável `whatQuestion`): "o que
vai/leva **pro/pra/para o** passo N" (e "pro próximo passo") é pergunta (forma (b)), não ordem de mover: "o que" antes
do verbo anula a ordem de mover e a fala lista sem mover. Ex.: cozinhando no passo 1, "o que vai pro passo 3?" → "O
passo 3 usa ..." e continua no 1; "vai pro passo 3" → vai ao 3. A anulação vale só para o trecho da pergunta: outra
ordem de ir a um passo na mesma fala ainda move ("vai pro passo 3 e me diz o que vai no passo 3" → vai ao 3; BAIXO 1
da conferência, feito em 2026-12-22); o destino é o da ordem, não o da pergunta ("o que vai no passo 3? volta pro
anterior" no passo 2 → vai ao 1; BUG-L82); "leva pro forno" não é ordem de passo, e "o que leva pro forno no passo 4"
é pergunta (lista o passo 4; BUG-L83). Conferência 2026-12-20: "lê os ingredientes do começo/do
início", "começar de novo/recomeçar ... ingredientes" não são "passo N" (não entram na forma (a); devem seguir como
antes), e "repete/lê o segundo ingrediente" cozinhando é o 2º ingrediente da lista, não o passo 2 (correção pedida
ao código).
**Exceção: "qual o próximo?" no preparo** (DONO, P16, 2026-12-13). Durante o preparo (modo passos), "qual o próximo
(passo)?" e "o que faço depois?" são pedido de avançar: vão ao passo seguinte e o leem (`next_step`). Fora do preparo
(lista de ingredientes ou receita só aberta), a mesma fala só lê o próximo passo, sem mover nem mudar o modo.
"O que faço em seguida?" vale como "o que faço depois?" (implementado em a9ab196; CONFIRMADO PELO DONO em 2026-12-22).
Fora do preparo, "o próximo passo" é o passo 1 se nenhum passo foi concluído; senão, o passo atual (o próximo a
fazer). A ordem ("próximo passo", "avança") continua movendo e começa o preparo.
Implementação: parcial (a9ab196; fora do preparo em ce0b74c). Feito: no modo local, fora do preparo, "qual o
próximo passo?", "o que faço depois/em seguida?" e "o que vem/tem depois?" leem o passo sem mover nem mudar o modo;
na IA, o `SYSTEM_PROMPT` (`prompt.js` l. 24) manda usar `explain_step` fora do preparo. Aceito sem trava no serviço:
por voz o serviço não distingue pergunta de ordem, e as falas da regra já são resolvidas no modo local com confiança
alta (não chegam à IA); risco residual BAIXO (variação não prevista que vá à IA e a IA devolva `next_step`).
Feito (MÉDIO da reconferência de 2026-12-13, conferido em 2026-12-22): com a receita só aberta (sem modo), "qual o
próximo?" sem a palavra "passo" e "e depois?" leem o passo 1 sem mover nem mudar o modo
(`test/assistente_conferencia_2026_12_22_test.dart`).
Feito em 2026-12-22 (BAIXO 2 da conferência): "repete/lê o próximo" e "explica o próximo" seguem a mesma regra fora
do preparo (passo 1 sem nada concluído; senão o passo atual; todos concluídos = sem próximo), como "ingredientes do
próximo passo".
**"O que faço agora?" não avança** (DONO, P18, 2026-12-13): lê o passo atual (`current_step`), sem mover, dentro e
fora do preparo. Avançar com o "agora" faria pular um passo ainda não feito.
**"O que faço agora?" fora do preparo** (DONO, 2026-12-22, P18, na recomendação do analista):
- **separando ingredientes**: mantém a fala atual, "Agora é separar os ingredientes. Ainda falta: ...", sem mover o
  indicador nem mudar o modo (comportamento do código, confirmado);
- **receita só aberta** (sem modo): lê o passo atual, que é o **passo 1** se nenhum passo foi concluído, senão o passo
  atual guardado (mesma escolha de passo da P16 fora do preparo), com a mesma fala que o código já usa para esse
  pedido, **sem mover e sem mudar o modo** (a tela continua na receita; o preparo não começa). Muda só o modo:
  antes o código entrava no modo passos.
Ex.: receita "Bolo" aberta, nenhum passo concluído, "o que faço agora?" → lê o passo 1 e a tela segue na receita, sem
modo passos; em seguida "próximo passo" (ordem) → vai ao passo 1 e começa o preparo (P16). Separando ingredientes,
faltam farinha e ovos: "o que faço agora?" → "Agora é separar os ingredientes. Ainda falta: farinha, ovos." e o
indicador não sai do lugar. Cozinhando no passo 3: "o que faço agora?" → lê o passo 3 e continua no 3 (sem mudança).
Implementação: **feita em 2026-12-23** (conferida; `local_recipe_interpreter.dart` `_navigationIntent`, bloco
`wantsCurrent`: com a receita só aberta devolve `explain_step` com a fala "Passo N: ...", sem passo nem modo).
Vale para **todas as perguntas de passo atual** (analista, 2026-12-23, mesmo princípio da P16: pergunta não move nem
começa o preparo): "o que faço agora?", "qual o passo atual?", "onde eu parei?", "me perdi", "me lembra". Ex.: receita
aberta, passo 2 concluído antes (passo atual guardado = 3), "onde eu parei?" → lê o passo 3 e a tela segue na receita.
Ex.: cozinhando no passo 3 de 6, "qual o próximo?" → vai ao passo 4 e o lê. Na lista de ingredientes, "qual o
próximo passo?" → "O passo 1 é: ..." e a tela continua na lista. No passo 3, "o que faço agora?" → lê o passo 3 e
continua no 3.
**Limites do "explica o próximo/anterior"** (DONO, P17, 2026-12-13). No último passo, "explica o próximo" (e
"repete/lê o próximo" e "ingredientes do próximo passo"; a ordem "próximo"/"avança" no último passo segue com "Esse
já é o último passo. ...") responde "Você está no
último passo, não tem passo depois dele. Quer que eu repita o passo <N>?" (texto do designer-ux, 2026-12-20, em
todos esses pontos; antes "Este é o último passo, não há próximo."); no 1º passo, "explica o anterior" responde "Você
está no primeiro passo, não tem passo antes dele." e oferece repetir o passo 1 (texto do designer-ux, `TEXTOS.md`;
antes: "Este é o primeiro passo, não há anterior."). Ação `explain_step`, sem mover. Implementação: feita (833744d;
texto novo em ce0b74c).
**"Repete" só lê** (DONO, P26, 2026-12-13): "repete/lê o anterior" e "repete/lê o próximo" leem o passo pedido sem
mover (`explain_step`, com os limites da P17). Movem só as ordens: "volta", "vai para o anterior", "passo anterior"
sozinho, "próximo"/"avança"/"segue" e, no preparo, "qual o próximo?" (P16).
Ex.: no passo 3, "repete o anterior" → lê o passo 2 e continua no 3; "volta" → vai ao passo 2. No 1º passo, "repete o
anterior" → "Você está no primeiro passo, não tem passo antes dele."
Pela mesma lógica (RN-005: "explica o passo 2" não move), "repete/lê o passo N" também só lê; "vai/volta para o
passo N" move (dedução do analista a partir da RN-005, implementada em 833744d; confirmada pelo DONO em 2026-12-20,
T-284).
Implementação: feita ("repete" em 833744d; "lê/leia/fala o anterior/próximo" em ce0b74c). Lacuna (BAIXO,
reconferência de 2026-12-13): fora do preparo sem passo concluído, "repete/lê o próximo" lê o passo 2 (atual + 1);
pela regra do "próximo passo" fora do preparo (P16), deveria ler o passo 1.
Origem: DONO (marcações em 2026-12-07; passo atual e modo em 2026-12-13; P5, P16 a P18, P25, P26 em 2026-12-13).
Implementação: parcial (ver `MUDANCAS.md`).

**RN-006 · Quando a IA é consultada** (alterada em 2026-12-14, T-333, ver `MUDANCAS.md`). **Só para quem tem o plano
pago (RN-027)**; no gratuito, que é o único no lançamento, a IA **nunca** é consultada: vale sempre a resposta do
interpretador local, qualquer que seja a confiança, e nenhuma fala nem receita sai do aparelho para o assistente.
No plano pago: o interpretador local responde primeiro. Se a confiança local for menor que 0,75, a fala vai para a IA
do backend. Pergunta de tempo ou temperatura que a receita não informa tem confiança 0,6 (vai para a IA, conforme
RN-003). Se a IA não responder (sem backend, sem internet, erro, 401/403/429/503), vale a resposta local; após
401/403/429/503 o app fica 5 minutos só no modo local.
Ex. (gratuito): receita sem tempo → local 0,6 → "A receita não informa um tempo específico.", sem chamar o backend.
Ex. (gratuito): fala que o modo local não entende ("posso usar forma de silicone?") → resposta local (ex.: "Ouvi ...,
mas não entendi bem..."), sem chamar o backend.
Ex. (plano pago): receita com "Cozinhe por 10 minutos" → local (0,9), sem IA. Receita sem tempo → local 0,6 → IA; IA
fora do ar → "A receita não informa um tempo específico."
Caso de borda: a trava é de produto, não de configuração: um build com endereço do backend configurado (`app.env` ou
`--dart-define`) **não** liga a IA para quem não tem o plano pago.
Origem: CÓDIGO (`lib/assistant/recipe_assistant_service.dart`); limiar de tempo/temperatura pelo DONO (2026-12-07);
pausa de 5 minutos confirmada pelo DONO em 2026-12-13 (P2); IA só no plano pago pelo DONO em 2026-12-14 (T-333).
Implementação: pendente (hoje qualquer build com `ASSISTANT_BACKEND_URL` chama a IA para todos).

**RN-027 · Planos do assistente: gratuito sem IA; IA só no plano pago.** (nova; DONO, 2026-12-14, T-333 / T-200.)
- **Gratuito** (todos, no lançamento): assistente de voz completo com o interpretador local: ler e navegar passos,
  marcar ingredientes e passos, quantidades, tempos, fogo e temperatura **que a receita informa** (RN-002), "a receita
  não informa..." quando não informa (RN-003, partes 1 e 2), recusas de assunto (RN-001) e de saúde/validade
  (RN-004). Sem referência geral da culinária, sem IA, sem envio da fala ou da receita a servidor para o assistente.
- **Plano pago** (ainda **não existe**; precisa de descoberta própria: preço, cobrança pela Google Play, verificação
  da assinatura, idade, jurídico): acrescenta a IA (Gemini, via backend) para a referência geral (RN-003 parte 3) e
  para falas que o modo local não entende (RN-006), com os limites da RN-024 e as salvaguardas da RN-004.
- Enquanto o plano pago não existir: o app **não** anuncia, oferece nem cita IA ou plano pago (fala, tela, ficha da
  Play); nenhuma resposta do assistente diz "no plano pago eu responderia" (CONFIRMADO PELO DONO em 2026-12-22; a PP-08,
  divulgação depois que o plano existir, volta na descoberta do plano pago, em `DECISOES.md`).
Ex.: usuário do lançamento, receita "Frango assado" sem tempo, "quanto tempo deixo no forno?" → "A receita não informa
um tempo específico." (sem IA, sem referência).
Caso de borda: o assistente gratuito não depende do backend; se o reconhecimento de voz do aparelho precisa de
internet (e para onde vai o áudio) é questão técnica e jurídica fora desta regra.
Implementação: pendente (trava no app; ver análise de impacto de 2026-12-14 em `MUDANCAS.md`).

## Conta e acesso
Todas as regras desta seção e das seguintes: Origem CÓDIGO (consolidadas em 2026-12-13), **confirmadas pelo DONO em
2026-12-13 (P2)**, salvo as partes marcadas como alteradas (P6 a P27) ou PENDENTE DE CONFIRMAÇÃO.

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

**RN-025 · Excluir conta.** (nova; DONO, P1, 2026-12-13; implementação: parcial, ver "Implementação" no fim.) A pessoa exclui a própria conta
**pelo app** e **por uma página na web** (exigência da Google Play para app que cria conta; direito de eliminação da
LGPD).
No app (menu da tela inicial, junto de "Sair"; posição e textos finais com o designer-ux):
1. Precisa de internet. Sem conexão: "Excluir a conta precisa de internet. Conecte-se e tente de novo." Nada é apagado.
2. Tela de confirmação dizendo o que será apagado: todas as receitas (na nuvem e neste aparelho), as fotos tiradas no
   app, unidades salvas, rascunho e progresso do preparo; e que **não pode ser desfeito**. Pede a senha atual.
3. Senha errada → "Senha incorreta." e nada é apagado; muitas tentativas → "Aguarde alguns minutos" (RN-008).
   Cancelar → nada é apagado.
4. Ordem obrigatória: confirmar a senha no servidor → apagar todas as receitas da conta na nuvem e esperar a
   confirmação do servidor → apagar a conta → apagar os dados do app no aparelho → voltar ao login com "Sua conta foi
   excluída.". **Nunca apagar a conta antes das receitas**: depois disso ninguém mais consegue apagá-las (RN-009),
   e os dados ficariam na nuvem sem dono.
5. Falha no meio (queda de conexão, erro do servidor) → "Não foi possível concluir a exclusão. Tente de novo." A conta
   continua existindo (possivelmente já sem receitas) e uma nova tentativa termina o processo.
Ex.: conta com 11 receitas, 7 com foto tirada no app → depois: nenhuma receita em `users/{uid}/receitas`, os 7
arquivos de foto apagados, rascunho/unidades/progresso apagados; entrar com o mesmo e-mail e senha → "E-mail ou senha
incorretos."; o mesmo e-mail pode criar uma conta nova, vazia.
Casos de borda:
- alterações ainda não enviadas à nuvem se perdem (a conta vai ser apagada de qualquer jeito). Como o app chega a
  esse resultado (esclarecimento do analista, 2026-12-13, conferência de 1e63086): **antes** de listar as receitas a
  apagar, o app espera o envio do que está pendente (até 30 s) e só então apaga tudo na nuvem. Assim, receita criada
  sem internet e enviada no meio do processo não fica na nuvem sem dono. Se o envio não terminar (sem internet),
  "Excluir a conta precisa de internet. Conecte-se e tente de novo." e nada é apagado;
- **várias contas no mesmo aparelho** (P21, feita em 0273b5c): a exclusão apaga só a pasta da conta excluída
  (rascunho, unidades, progresso); os de outras contas ficam. Arquivos antigos sem conta que ainda estejam na raiz
  também são apagados (ver "Arquivos do aparelho por conta", após a RN-023);
- imagens prontas do app e endereços da web não são "fotos do usuário" e não são apagados (como na RN-019);
- **backup do Android** (DONO, 2026-12-20, T-388): desligado, então uma reinstalação ou um celular novo não traz de
  volta fotos, rascunho, unidades nem progresso de conta excluída (ver "Sem backup do Android", após a RN-023);
- **outro aparelho** em que a conta estava aberta (DONO, P24, 2026-12-13): quando o app perceber que a conta não
  existe mais (ao abrir ou ao renovar o login, com internet), sai da conta, apaga a cópia local das receitas e os
  dados do app daquela conta (fotos tiradas no app, rascunho, unidades, progresso; RN-017, RN-013, RN-023) e volta ao
  login com "Esta conta foi excluída. As receitas guardadas neste celular também foram apagadas." (texto próprio,
  designer-ux 2026-12-20, `docs/design/TEXTOS.md`; anunciado ao TalkBack; durante a limpeza a tela mostra o
  carregando, sem login novo, SEC-P24-01). Sem internet, o app não tem como saber: a cópia fica até a próxima conexão.
  Rascunho, unidades e progresso de outras contas no mesmo aparelho não são tocados (P21). Alterações não enviadas
  daquele aparelho são descartadas. Ex.: conta aberta no celular e no tablet; excluída no celular; o tablet, offline há 3 dias, abre e
  mostra as receitas; ao conectar, sai e apaga. Texto final com designer-ux; Política de Privacidade com o juridico.
  "Perceber" = o servidor responder que a conta não existe (user-not-found) ao conferir a conta, ao entrar no app e ao
  voltar a ele; sem internet, tempo esgotado ou outro erro → nada muda. O banco local do Firestore é um só no
  aparelho: apagá-lo descarta também alterações ainda não enviadas de **outras** contas do aparelho (as receitas
  delas voltam da nuvem no próximo login). Lacuna aceita (BAIXO, analista, 2026-12-20): se o próprio Firebase
  desconectar a conta antes da conferência, o app vai ao login sem o aviso e sem limpar, pois não há como distinguir
  conta excluída de sessão encerrada por troca de senha; a cópia fica na área privada do app até a desinstalação.
  **Sessão expirada (Q-P24-01, DECIDIDA pelo DONO em 2026-12-20: opção (b); T-409).** Origem: teste T-371 no emulador
  (sessão com refresh token inválido chegava como `unknown`, a P24 não disparava e o app abria a home vazia, sem aviso).
  Regra: na **mesma conferência da P24** (`_verificarConta`, ao entrar no app e ao voltar a ele), se o servidor
  responder que a **sessão é inválida ou venceu**, o app **sai da conta e vai ao login com o aviso de sessão expirada**
  (texto: ver `docs/design/TEXTOS.md`, designer-ux; anunciado ao TalkBack como o aviso da P24), **sem limpar nada** do
  aparelho: a cópia local das receitas (banco local do Firestore), as fotos, o rascunho, as unidades salvas e o
  progresso do preparo ficam. Sem o diálogo "Alterações ainda não enviadas" da RN-010 (sem sessão válida nada pode ser
  enviado); as alterações não enviadas ficam guardadas no aparelho.
  Sinais que contam como "sessão inválida" (`FirebaseAuthException.code`), **somente estes**:
  1. `user-token-expired`;
  2. `invalid-user-token`;
  3. `unknown` **cuja mensagem contém** `INVALID_REFRESH_TOKEN` ou `TOKEN_EXPIRED` (forma em que chega no Android).
  Ordem: `user-not-found` → exclusão da P24 (limpa, como acima); sinal 1, 2 ou 3 → sessão expirada (não limpa);
  qualquer outro código (inclusive `unknown` sem um desses textos na mensagem), sem internet
  (`network-request-failed`), tempo esgotado ou outro erro → **nada muda** (a pessoa continua na conta). O log registra
  só o código (e qual sinal casou), nunca a mensagem inteira nem o e-mail.
  Bordas:
  - **outra conta já conectada** quando a resposta chega (T-372): ignora, sem sair nem avisar (a mesma regra da
    exclusão). Também ignora se ninguém estiver conectado (a pessoa já saiu) ou se houve um **novo login** depois que
    a conferência começou, mesmo na mesma conta (a resposta é da sessão antiga; analista, extensão da T-372, BAIXO);
  - **entrar de novo na mesma conta**: tudo volta como estava (receitas do banco local e da nuvem, fotos, rascunho,
    unidades, progresso; alterações não enviadas seguem para a nuvem, a confirmar em teste);
  - **entrar com outra conta**: vale a troca de conta de sempre, RN-010 ("Trocar de conta recarrega a tela inicial
    com os dados da nova conta") com "Arquivos do aparelho por conta" (P21, após a RN-023) e a RN-009: a nova conta vê
    só o que é dela; os arquivos da conta anterior ficam em `contas/<uid anterior>/` e a cópia dela no banco local fica
    invisível, tudo de volta se ela entrar de novo;
  - **conta excluída** em outro aparelho e o sinal chega como sessão inválida (não `user-not-found`): vai ao login com
    o aviso de sessão expirada, sem limpar; ao tentar entrar, "E-mail ou senha incorretos." (RN-008). A cópia fica no
    aparelho como na lacuna aceita acima (até desinstalar). **Risco em aberto (SEC-LB-07, PENDENTE DO DONO,
    2026-12-20):** se no Firebase real a conta excluída chegar sempre como token recusado (e não `user-not-found`),
    a limpeza da P24 nunca roda nesse aparelho. Decisão do dono: confirmar no celular real junto com o **T-411**
    antes de decidir mudança de regra (DONO, 2026-12-22: o T-411 é feito **antes de publicar**, depois de copiar as
    fotos do aparelho; a escolha entre as opções abaixo continua pendente até o resultado). Se confirmar, opções: (a) aceitar a lacuna e citá-la na Política (T-373);
    (b) ao receber sessão inválida, conferir de novo após o login falhar com "conta não existe"; (c) tratar como
    exclusão (descartada antes: falso positivo apaga dados). Recomendação do analista: (b) se o SDK permitir, senão (a);
  - o que estava digitado na tela de cadastro e ainda não está no rascunho (RN-017) se perde ao ir para o login, como
    já acontece na P24 (lacuna aceita BAIXO, analista: sessão expirada é rara, ex.: senha trocada em outro aparelho).
  Ex.: senha trocada no tablet; o celular volta ao app com internet → o servidor responde `user-token-expired` → login
  com o aviso de sessão expirada; rascunho "Pudim" e as 11 receitas continuam no aparelho; entra com a senha nova →
  tela inicial com as 11 receitas e o rascunho "Pudim". Celular sem internet → nada muda, abre a home normalmente.
  Alternativas descartadas: (a) manter a home vazia sem aviso; (c) tratar como exclusão e limpar (falso positivo
  apagaria dados de quem só teve a sessão vencida). Confirmar no Firebase real qual código chega (o emulador pode
  diferir). Implementação: **feita** (T-409, 2026-12-20, diff sobre `c0ef466`: `tokenDaSessaoInvalido` e
  `EstadoDaConta.sessaoInvalida` em `lib/data/auth_service.dart`; `_verificarConta` e `_logins` em
  `lib/widgets/auth_gate.dart`; testes em `test/sessao_invalida_t409_test.dart`). Conferência 2026-12-20: sinais, ordem,
  "sem limpar", texto (`docs/design/TEXTOS.md`), anúncio ao TalkBack e bordas (outra conta, ninguém conectado, novo
  login) conferem. Pendente só a confirmação no Firebase real do código que chega. Complemento (designer-ux,
  2026-12-20, implementado): o e-mail da conta recusada vem preenchido no login (`LoginPage.emailInicial`, guardado
  só em memória no `AuthGate`, zerado no próximo login; não vale para a conta excluída da P24).
  Riscos aceitos (DONO, 2026-12-22): **SEC-LB-10**, em aparelho compartilhado o próximo a abrir o login vê o e-mail
  da conta recusada preenchido (só até o próximo login ou o app ser fechado); **SEC-LB-09**, conta desativada no
  Firebase (`user-disabled`) não tem aviso próprio e segue o caminho genérico de hoje (sem regra nova).
  **Resposta atrasada com outra conta já conectada** (T-372, 2026-12-20; lacuna aceita BAIXO, analista, na mesma
  linha da anterior): se a resposta "conta A excluída" chega quando outra conta B já entrou no aparelho, o app **não**
  limpa nem mostra o aviso. Limpar faria sair da conta B e apagaria o banco local, com alterações de B ainda não
  enviadas, ferindo a P21 (dados de outras contas não são tocados). A cópia local de A fica no
  aparelho (área privada do app) até a desinstalação; a conta A não entra mais (o servidor recusa o login), então a
  conferência não se repete. Ex.: A excluída no tablet; no celular, A sai e B entra antes de o servidor responder →
  B continua conectada, sem aviso; as receitas de A ficam no banco local.
  **Limpeza parcial de A (T-389, DONO, 2026-12-22, na recomendação do analista).** Quando a resposta "conta A não
  existe" (`user-not-found`) chega com **outra conta B conectada**, o app, sem nada visível para B:
  1. apaga as **fotos de A**: (a) tudo em `contas/<uid A>/fotos/` (vai junto com o item 2); (b) fotos antigas da
     pasta comum `receitas_images/` citadas pelas receitas de A, lidas **só do banco local** (sem ir ao servidor), com
     o mesmo filtro de hoje (só `receitas_images/` ou `contas/<uid A>/`, nunca a pasta de outra conta). Se a leitura
     do banco local falhar, pula o (b) e segue (lacuna BAIXO: essas fotos antigas ficam até desinstalar);
  2. apaga a pasta `contas/<uid A>/` inteira (rascunho, unidades, progresso, fotos novas de A);
  3. **não** toca no banco local do Firestore (nem `clearPersistence`), **não** sai da conta B, **não** mexe na fila
     de envio do progresso nem em nada de B, e **não** mostra aviso (B não fica sabendo de A).
  A cópia das receitas de A no banco local continua como lacuna aceita (invisível para B; some ao desinstalar ou numa
  futura limpeza completa). Falha num arquivo não interrompe os outros; log só com o tipo do erro.
  Ex.: A tem `contas/A/rascunho_receita.json`, `contas/A/fotos/bolo.jpg` e a receita "Pudim" com foto antiga
  `receitas_images/pudim.jpg`; B tem `contas/B/fotos/torta.jpg`. A é excluída no tablet; no celular, B já entrou
  quando chega a resposta → somem `contas/A/` e `receitas_images/pudim.jpg`; `contas/B/` e as receitas de B (inclusive
  alterações não enviadas) ficam; B continua na home, sem aviso.
  "Não mexe na fila" (item 3) = não descarta nem altera gravação pendente de ninguém. **Esperar** a fila local de
  gravação do progresso terminar antes de apagar a pasta (para uma gravação de A em curso não recriar a pasta) é
  permitido e não fere a regra; depois de apagada, a pasta de A não é mais recriada nesta execução do app.
  Implementação: **feita em 2026-12-23** (conferida pelo analista; `auth_gate.dart` `_verificarConta`,
  `exclusao_conta.dart` `limparPastaDeContaExcluida`, `arquivos_da_conta.dart` `apagarPastaDaConta`, `main.dart`;
  testes "T-389" em `test/conta_excluida_outro_aparelho_p24_test.dart`). Sessão recusada (T-409) de A com B conectada
  não apaga nada (só `user-not-found` dispara a limpeza parcial).
  **Ninguém conectado** (A já saiu e ninguém entrou quando chega a resposta "conta A não existe"; analista,
  2026-12-23, corrige a recomendação de 2026-12-22): mantém o comportamento da T-372, **limpeza completa** (fotos,
  pasta da conta, arquivos antigos sem conta e banco local) **com o aviso** de conta excluída no login. Não há conta
  a proteger, e a Política de Privacidade ("O que pode ficar") só admite a limpeza parcial quando outra conta já
  entrou. Teste "T-372 controle: A sai e ninguém entra: limpa e avisa".
  Implementação (P24 base): feita em 2026-12-20 (T-280; `auth_service.dart` `contaExcluida`, `exclusao_conta.dart`
  `LimpezaDeContaExcluida`, `auth_gate.dart`, `main.dart`);
- **página web** (DONO, 2026-12-13): **não haverá página web que exclui a conta** (substitui a opção A do ADR-001).
  A Google Play continua exigindo um **link na web** para pedir a exclusão (formulário "Segurança dos dados"); e-mail
  de atendimento é forma aceita. **Link web** (DONO, 2026-12-20, T-307, proposta do analista: "Pode fazer"): o link
  aponta para a seção "Como excluir sua conta" da Política de Privacidade publicada na web, com os passos no app
  (ícone da conta > "Excluir conta" > senha) e o pedido pelo e-mail de contato único dos apps, enviado **a partir do
  e-mail da conta** (texto em `docs/juridico/POLITICA-PRIVACIDADE.md`, âncora `#como-excluir-sua-conta`;
  hospedagem no ADR-004 do arquiteto). E-mail de contato: mozartlabs.suporte@gmail.com (criado pelo dono, T-282).
  Procedimento do pedido por e-mail (juridico, PARECERES 2026-12-20; LGPD art. 18 e 19):
  1. **Identidade**: só vale pedido enviado **do e-mail da conta**; de outro e-mail → resposta pedindo que escreva
     do e-mail da conta (nada é apagado). Sem acesso ao e-mail mas com a senha → excluir pelo app.
  2. **Confirmação**: antes de apagar, responder **ao e-mail da conta** pedindo confirmação.
  3. **Prazo**: excluir a conta e as receitas em **até 15 dias contados da confirmação** e avisar por e-mail.
  4. **Sem resposta em 30 dias** à confirmação → o pedido é encerrado sem apagar nada (pode pedir de novo).
  Ex.: pedido em 01/03 do e-mail da conta; confirmação pedida em 02/03; pessoa confirma em 05/03 → exclusão até
  20/03. Sem confirmação até 01/04 (30 dias após 02/03) → encerrado. Sem esse link, o app não passa na Play.
  Ex.: pessoa sem o app instalado abre o link da ficha da Play → lê a seção → manda e-mail do endereço da
  conta → o pedido é atendido no prazo da Política e ela recebe a confirmação;
- **e-mail de contato** (DONO, 2026-12-13): um único e-mail para todos os apps, a criar pelo dono; até existir, Política
  de Privacidade e ficha da Play ficam incompletas (bloqueia a publicação, não o desenvolvimento);
- conta real do dono (usada na apresentação do TCC, concluída e aprovada em 2026-12-22): excluir uma conta não remove
  o login nem a configuração do Firebase do app; testes da exclusão só nos emuladores ou em conta de teste, nunca na
  conta real do dono. A restrição "Firebase intocável até o TCC" acabou; mudanças no projeto real continuam só com o
  OK do dono;
- **sem Cloud Function de limpeza** (T-281/S-02, DONO, 2026-12-22, risco aceito): o lançamento sai no plano Spark,
  sem função que apague as receitas quando a conta é apagada fora do app (ex.: pelo console no pedido por e-mail).
  Nesse caso o dono apaga as receitas da conta junto com a conta, à mão. Rever depois do lançamento junto com o T-041.
Implementação (conferência de 2026-12-13, commit 1e63086; `lib/data/exclusao_conta.dart`,
`lib/data/receita_repository.dart` `excluirTodasNoServidor`, `lib/data/auth_service.dart`,
`lib/pages/excluir_conta_page.dart`):
- Feito no app: itens 1 a 5 (ordem senha → receitas na nuvem com confirmação do servidor → conta → aparelho; textos de
  sem internet, senha incorreta, muitas tentativas, falha no meio e "Sua conta foi excluída."); tela diz o que é
  apagado e que não pode ser desfeito; apaga as fotos tiradas no app das receitas da conta, `rascunho_receita.json` e
  `unidades_salvas.json`. Desde 0273b5c (P21): apaga a pasta `contas/<uid>/` inteira (rascunho, unidades, progresso
  do preparo) e os arquivos antigos da raiz, via `ArquivosDaConta.apagarDaConta`.
- Lacuna (BAIXO): se a internet cair **durante** o envio do lote de exclusão (ou entre dois lotes, conta com mais de
  400 receitas), a pessoa vê "Excluir a conta precisa de internet... " (que, pelo item 1, promete "nada é apagado"),
  mas parte ou todas as receitas já saíram, ou sairão sozinhas quando a conexão voltar (o lote fica na fila do
  aparelho). Pelo item 5, depois que a primeira exclusão foi enviada, a mensagem deve ser "Não foi possível concluir a
  exclusão. Tente de novo."
- Lacuna (BAIXO): se a conta for apagada no servidor mas a resposta não chegar (tempo esgotado), a nova tentativa
  pede a senha de uma conta que não existe mais e mostra "Senha incorreta." ou "Não foi possível concluir..."; os
  dados do aparelho ficam. Sugestão: nesse caso tratar como conta já excluída (apagar os dados do aparelho e voltar
  ao login com "Sua conta foi excluída."); a detecção da P24 resolve o mesmo caso.
- Fotos sem receita (T-285, 2026-12-14): fotos novas tiradas ou escolhidas no app são gravadas em
  `contas/<uid>/fotos/` (`ArquivosDaConta.pastaDeFotos`), que a exclusão apaga junto com a pasta da conta; assim, foto
  trocada na edição ou de cadastro abandonado também sai. Sem conta logada, vai para a pasta comum `receitas_images/`.
  Lacuna aceita (BAIXO): fotos gravadas antes do T-285 em `receitas_images/` só saem se citadas por uma receita da
  conta; a pasta comum não é apagada inteira porque pode ter fotos de outra conta do mesmo aparelho (P21).
  Foto órfã continua ocupando espaço enquanto a conta existe (sem efeito na LGPD: é da própria conta).
- "Outro aparelho" (P24): implementado em 2026-12-20 (T-280), ver o caso de borda acima.
- Fora do escopo do commit (pendentes): o link web (sem código no app: seção da Política
  já redigida; e-mail criado, T-282). DONO, 2026-12-22: aplicar os textos do juridico (itens (a), (b) e (c) do parecer
  T-391 e o T-373) e publicar a página conforme o ADR-004; o juridico confere o texto final antes de publicar.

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
limita o documento inteiro, 1 MiB por receita no Firestore). O assistente **com IA (plano pago, RN-027)** só recebe
os **60 primeiros** ingredientes e passos, e corta cada passo em 2.000 caracteres (`backend/src/contract.js`,
`sanitizeRequest`). O interpretador local (gratuito) lê a receita inteira. Por isso a P6/P27 abaixo só importa quando
o plano pago existir; no lançamento o cadastro continua em 200 (2026-12-14, T-333).
**Alteração decidida, condicional** (DONO, P6, 2026-12-13): o assistente passa a receber até 200 ingredientes e 200
passos, se o arquiteto-solucoes confirmar custo e tamanho do pedido (hoje o servidor aceita até 64 KB por pedido;
200 passos de 2.000 caracteres passam disso). Se não confirmar, o cadastro baixa para 60 (app e servidor juntos)
**só para receitas novas** (DONO, P27, 2026-12-13): receita já salva com mais de 60 ingredientes ou passos continua
abrindo e pode ser editada e salva até o limite antigo de 200. Ex.: receita salva com 80 passos → edita o passo 5 e
salva normalmente; receita nova com 61 passos → "A receita pode ter no máximo 60 passos.". Caso de borda: receita
antiga reduzida a 60 ou menos passa a seguir o limite de 60 nas edições seguintes; o assistente continua recebendo só
os 60 primeiros itens dessas receitas antigas. Implementação: aguardando o arquiteto.
Fonte: `receita_repository.dart` (constantes e `problemaNaReceita`), `firebase/firestore.rules` (`isValidRecipe`).

**RN-013 · Ingrediente.** (alterada em 2026-12-13, P7, P8, P21 e P23; implementação: P7, P8 e P23 feitas em
833744d, salvo a quantidade inválida na importação, ver abaixo; P21 feita em 0273b5c.) Nome obrigatório
(botão "Adicionar"/"Salvar" não faz nada com nome vazio). Unidade é texto livre; cada unidade digitada fica salva **só
no aparelho e separada por conta** (P21) para reaproveitar e pode ser excluída da lista. Ex.: conta A salvou
"pitada"; conta B entra no mesmo aparelho → a lista de B não tem "pitada".
**Quantidade** (P7): aceita vírgula ou ponto ("1,5" = "1.5" = 1,5). Vazia = 0, que significa "a gosto". Texto que não
é número ("um", "1/2", "abc") mostra erro no campo e o ingrediente não é salvo até corrigir; nunca vira 0 em silêncio.
Vale na digitação (adicionar e editar) e no formato "nome | quantidade | unidade" da importação.
Nesse formato a unidade pode faltar (T-368 / BUG-L66, 2026-12-20; esclarecimento do analista pela P7 "nunca vira 0
em silêncio" e pela P23 "ingrediente sem unidade"): "leite | 2" → 2 de leite, sem unidade, sem aviso; "leite | abc"
→ entra inteira como nome, com 0, e conta no aviso de quantidade inválida; "sal | |" → "sal a gosto", sem aviso.
**Nome vazio e partes extras no formato com "|"** (T-390, DONO, 2026-12-22, na recomendação do analista). A linha
(já sem o marcador "*", "-" ou "•") é dividida em partes por "|"; cada parte é aparada (espaços nas pontas). Ordem:
1. **Todas as partes vazias** ("|", "| |", "|  |  |") → linha ignorada, como linha vazia (sem ingrediente, sem aviso).
2. **Nome (1ª parte) vazio** e alguma outra parte preenchida → o ingrediente entra com **nome = a linha inteira
   aparada, como foi colada** (com os "|"), quantidade 0, sem unidade; **não** conta no aviso de quantidade inválida
   (nem se a quantidade for inválida). Ex.: "| 2 | xícara" → nome "| 2 | xícara", tela "| 2 | xícara a gosto", sem
   aviso; "| abc | g" → nome "| abc | g", 0, sem aviso. A pessoa vê o texto e corrige na edição.
3. **Nome preenchido**: quantidade = 2ª parte e unidade = 3ª parte, como hoje (P7, T-368, ponto de milhar). A partir
   da **4ª parte**, as partes **não vazias** são juntadas **ao nome**, cada uma precedida de ", " (vírgula e espaço),
   na ordem em que vieram; partes extras vazias são ignoradas. A unidade é sempre só a 3ª parte.
   Ex.: "leite | 2 | xícara | morno" → nome "leite, morno", 2, "xícara" → tela "2 xícara de leite, morno".
   "manteiga | 100 | g | sem sal | em temperatura ambiente" → nome "manteiga, sem sal, em temperatura ambiente", 100, "g".
   "ovos | 3 | | grandes" → nome "ovos, grandes", 3, sem unidade → "3 ovos, grandes".
   "leite | 2 | xícara | | " → nome "leite" (extras vazias), sem mudança.
4. **Nome preenchido e quantidade inválida** com 4+ partes ("leite | abc | xícara | morno") → vale a regra já
   decidida: a linha inteira entra como nome ("leite | abc | xícara | morno"), com 0, e conta 1 no aviso.
Motivo: a 4ª parte costuma ser observação do ingrediente ("morno", "sem sal", "picado"), que lida junto do nome soa
natural e fica disponível para o assistente (RN-003, T-366); na unidade ficaria "2 xícara morno de leite".
Combinação com "a gosto" na 2ª parte (BUG-L74): "sal | a gosto | | fino" → nome "sal, fino", 0, sem unidade → tela
"sal, fino a gosto", sem aviso. Nome vazio vence o "a gosto" (item 2 antes de tudo): "| a gosto" → nome "| a gosto",
0, sem aviso.
Implementação: **feita em 2026-12-23** (conferida; `cadastro_page.dart` `parseIngredienteLinha`; testes em
`test/cadastro_importacao_t390_test.dart`). Antes: nome vazio contava no aviso; da 4ª parte em diante era descartado
em silêncio.
**Ponto de milhar** (T-369, 2026-12-20; recomendação do analista, implementada por autorização "fazer tudo";
**CONFIRMADA PELO DONO em 2026-12-20**). Na quantidade (digitação e importação, nos dois formatos; mesma leitura):
(1) vírgula é sempre decimal; (2) ponto é **milhar** quando a parte antes dele tem 1 a 3 dígitos sem começar por 0 e
cada grupo depois dele tem exatamente 3 dígitos; (3) com ponto e vírgula juntos, o ponto é milhar (grupos de 3) e a
vírgula decimal; (4) qualquer outro ponto é decimal; (5) fora disso (vírgula antes do ponto, grupos de tamanho
errado com mais de um separador) = quantidade inválida (P7; na importação, aviso de quantidade inválida).
Ex.: "1.000 g" → 1000; "2.500 kg" → 2500; "12.500" → 12500; "1.000,5" → 1000,5; "1.5" → 1,5; "0.5" → 0,5;
"1.25" → 1,25; "0.500" → 0,5 (começa por 0: decimal); "1.0000" → 1 (4 dígitos: decimal); "1,000" → 1 (vírgula
decimal); "1.000.000" → acima do limite de 100.000 (S-02), inválida; "1,000.5" e "1.5,2" → inválidas.
Caso de borda aceito: "1.500" é sempre 1500, mesmo se o autor quis dizer 1,5 em notação inglesa (raro em receita
brasileira); a pessoa corrige na edição.
**Na tela** (P8): quantidade 0 aparece como "<nome> a gosto" (sem quantidade nem unidade); número inteiro sem ".0".
Ex.: nome "sal", quantidade vazia → salvo com 0; tela "sal a gosto"; assistente "sal a gosto".
Ex.: "2" xícaras de farinha → tela "2 xícaras de farinha" (não "2.0"). "1,5" → salvo 1,5.
Ex.: quantidade "abc" → erro (texto final com o designer-ux; sugestão: "Use só números, como 1,5 ou 2.").
**Formato** (DONO, P23, 2026-12-13): decimal na tela com vírgula ("1,5 xícara de leite", não "1.5"); ingrediente sem
unidade aparece sem o "de" ("2 ovos", não "2 de ovos"); quantidade negativa é recusada como texto inválido (erro no
campo, não salva; na importação "nome | -1 | xícara", o mesmo tratamento da P7). Sugestão de texto: "A quantidade não
pode ser negativa." (final com o designer-ux). O assistente usa as mesmas strings (ler "1,5" como "um vírgula cinco"
é aceitável; o código fala "meia xícara" para 0,5 e arredonda a fala em 2 casas: CONFIRMADO PELO DONO em
2026-12-22). Ex.: 0,5 xícara de açúcar → "0,5 xícara de açúcar"; 3 sem unidade, "ovos" → "3 ovos"; 0 sem unidade,
"sal" → "sal a gosto"; "-2" → erro.
**Quantidade inválida na importação** (DONO, 2026-12-20, T-284 "MÉDIO 6", proposta do analista; descartada: não
importar essas linhas e listar quais ficaram de fora). A linha com quantidade inválida entra inteira como nome, com
quantidade 0 (a pessoa vê o texto original e corrige na edição), **e** a importação avisa ao fim, junto do aviso de
categoria (mesmo aviso na tela, que o TalkBack lê). Texto (sugestão do analista; final com o designer-ux): 1 linha →
"1 ingrediente com quantidade inválida entrou como 'a gosto'. Confira na lista."; N linhas → "N ingredientes com
quantidade inválida entraram como 'a gosto'. Confira na lista.".
Conta como "quantidade inválida": (a) formato "nome | quantidade | unidade" com a quantidade preenchida e que não é
número válido ("abc", "1/2", "-1"); (b) linha que começa com número que o app recusa (negativo não chega aqui, ver
abaixo; número acima do limite da validação S-02). **Não** conta: quantidade vazia no formato com "|" ("sal | |",
= 0 = "a gosto", P7); linha sem "|" e sem número no início ("sal a gosto", "1/2 xícara de açúcar", RN-016: fração
não reconhecida segue como hoje, sem aviso).
Ex.: texto com "farinha | abc | xícara" e "leite | 1,5 | xícara" → 2 ingredientes, leite com 1,5; aviso "1
ingrediente com quantidade inválida entrou como 'a gosto'. Confira na lista.". Texto com "sal | | " → "sal a gosto",
sem aviso. Implementação: feita (da26359/a5a33ed, `_importarReceitaTexto`; conferência de 2026-12-20).
Vale também para a linha "-1 xícara de leite": hoje o "-" é lido como marcador de lista e a linha entra com
quantidade 1 (caso de borda aceito: "-" no início é marcador, RN-016).
Fonte: `cadastro_page.dart` (diálogos de ingrediente, `_salvarUnidade`), `recipe_language.dart` (`spoken`),
`recipe_details_page.dart` (`_loadRecipeDetails`).

**RN-014 · Passos.** Cada linha digitada vira um passo; linhas vazias são ignoradas. Ao remover um passo, os outros são
renumerados (1, 2, 3...). Adicionar ou editar um passo com o campo vazio (ou só espaços) não salva e mostra no campo
"Digite a descrição do passo." (T-238, 2026-12-14).
Ex.: colar "Bata os ovos\n\nJunte a farinha" → 2 passos. Tocar em "Adicionar" com o campo em branco → aviso no campo,
nenhum passo criado.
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
ficam.
**Categoria desconhecida** (alterada, P9 ii, 2026-12-13): mantém a categoria que já estava selecionada e avisa
(sugestão: "Categoria "Massas" não encontrada. A receita continua em Doces."). Antes ia para Bebidas sem aviso.
**Sem categoria depois de importar** (T-285 M5, 2026-12-14; comportamento de tela, sem mudar a regra): se, após a
importação, nenhuma categoria estiver selecionada (texto sem "Categoria:" ou com categoria desconhecida), o campo
Categoria já aparece com "Selecione uma categoria"; o erro some ao escolher. Salvar sem categoria continua barrado.
**Separação unidade/nome** (alterada, P9 iii, 2026-12-13): pelo **primeiro** " de " da linha (antes, o último).
Ex.: "2,5 xícaras de açúcar" → quantidade 2,5; unidade "xícaras"; nome "açúcar".
Ex.: "2 xícaras de farinha de trigo" → unidade "xícaras", nome "farinha de trigo" (antes: "xícaras de farinha" /
"trigo").
**Unidades compostas** (DONO, P19, 2026-12-13): antes do primeiro " de ", o app procura, logo depois da quantidade,
uma unidade da lista fechada: colher/colheres de sopa, de chá, de café, de sobremesa; xícara/xícaras de chá, de café
(sem diferenciar maiúsculas e acentos: "colher de cha" vale). Se achar **e** houver " de <nome>" depois dela, essa é a
unidade; senão, vale o primeiro " de ".
Ex.: "2 colheres de sopa de açúcar" → unidade "colheres de sopa", nome "açúcar". "1 xícara de chá de leite" →
"xícara de chá" / "leite". "1 xícara de café" (sem nada depois) → unidade "xícara", nome "café".
Casos de borda: abreviações fora da lista ("2 c. de sopa de açúcar", "1 colher (sopa) de óleo") não são reconhecidas
e seguem o primeiro " de " (a pessoa corrige na edição). "1/2 xícara de açúcar" → não reconhece a fração: nome =
linha inteira, quantidade 0 (sem mudança).
Comportamentos do código sem regra anterior (833744d; CONFIRMADOS PELO DONO em 2026-12-22, como no código):
"<quantidade> <nome>" sem " de " ("2 ovos") → quantidade 2, sem unidade, nome "ovos" (não a linha inteira com 0);
o nome da categoria é comparado também sem acentos ("Salgados" = "salgados" = "SALGADOS").
Implementação de P9 ii, P9 iii e P19: feita (833744d).
Fonte: `cadastro_page.dart` (`_importarReceitaTexto`).

**RN-017 · Rascunho de receita nova.** Só para receita nova (não na edição). Ao abrir a câmera ou a galeria, o app
guarda no aparelho nome, categoria, ingredientes e passos (não a foto). Ao abrir de novo o cadastro de receita nova, o
rascunho volta. É apagado ao salvar a receita. Falha de disco no rascunho não trava o cadastro.
**Pergunta ao abrir** (alterada, P10, 2026-12-13; implementação: feita em a9ab196): se houver rascunho ao abrir uma receita
nova, o app pergunta "Continuar o rascunho?" com "Continuar" (restaura) e "Descartar" (apaga e abre vazio).
Ex.: abriu a câmera com nome "Pudim" e desistiu; depois toca "+" → "Continuar o rascunho?"; "Descartar" → cadastro
vazio e o rascunho "Pudim" não volta mais.
Casos de borda (PROPOSTA do analista, confirmada pelo DONO em 2026-12-20, T-284): fechar a pergunta pelo "voltar" do aparelho abre o cadastro vazio
**sem** apagar o rascunho (pergunta de novo na próxima vez); "Continuar" traz a categoria do rascunho, não a da página
de origem (RN-020); rascunho sem categoria + "Continuar" mantém a categoria da página de origem. O código (a9ab196)
segue esta proposta; tocar fora do diálogo não o fecha.
**Por conta** (DONO, P21, 2026-12-13): o rascunho é guardado separado por conta. Ex.: conta A deixou o rascunho
"Pudim"; conta B entra no mesmo aparelho e toca "+" → cadastro vazio, sem pergunta; A volta → "Continuar o rascunho?"
com "Pudim". Implementação: feita em 0273b5c (ver "Arquivos do aparelho por conta", após a RN-023).
Fonte: `cadastro_page.dart` (`_salvarRascunho`, `_recuperarRascunho`, `_apagarRascunho`).

**RN-018 · Foto da receita.** Opções: câmera (até 1200 × 1200, qualidade 70), galeria (qualidade 70) ou uma das 13
imagens prontas do app; a foto pode ser removida. A foto é copiada para a pasta do app e fica **só no aparelho** (não
vai para a nuvem; T-041). Em outro aparelho, ou se o arquivo sumir, a receita aparece com a imagem de reserva (ícone
da categoria). O backup automático do Android fica desligado (DONO, 2026-12-20, T-388; ver "Arquivos do aparelho
por conta"): trocar de celular ou reinstalar **não** traz a foto de volta. Se o sistema fechar o app durante a foto, ela é recuperada na volta ("Foto recuperada com sucesso!").
Fonte: `cadastro_page.dart` (`_tirarFoto`, `_selecionarGaleria`, `_recuperarDeLostData`), `recipe_image_widget.dart`.

**RN-019 · Excluir receita.** Pede confirmação ("Tem certeza que deseja excluir a receita "X"? Esta ação não pode ser
desfeita."). A receita some do aparelho na hora e da nuvem quando houver conexão. A foto tirada no aparelho também é
apagada (imagens prontas e endereços da web não). Falha ao apagar o arquivo da foto não impede a exclusão.
O progresso do preparo guardado para a receita também é apagado (RN-023, a partir da P12).
Fonte: `recipe_details_page.dart` (`_mostrarDialogoConfirmacao`, `_excluirReceita`), `receita_repository.dart`
(`delete`, `isFotoLocal`).

**RN-028 · Como os diálogos fecham.** (nova; DONO, 2026-12-20, T-237 e T-239, recomendação do designer-ux: "Pode
corrigir"; amplia a T-236, relato do dono de 2026-12-13: tocar fora apagava o que foi digitado.)
- **Toque fora nunca fecha** diálogo, em todo o app.
- **Diálogo com campo de texto** (cadastro: adicionar/editar ingrediente, adicionar/editar passo, importar receita):
  fecha pelos botões (Cancelar fecha sem perguntar; Salvar/Adicionar/Importar aplica). O "voltar" do aparelho (botão
  ou gesto): **sem alteração** desde que o diálogo abriu → fecha como Cancelar; **com alteração** → pergunta
  "Descartar o que digitou?" com dois botões: "Continuar editando" (volta ao diálogo com o texto intacto) e
  "Descartar" (fecha o diálogo sem aplicar nada). Toque fora e "voltar" na própria pergunta = "Continuar editando".
  "Alteração" = algum campo (nome, quantidade, unidade, texto do passo, texto colado) diferente do valor com que o
  diálogo abriu; digitar e apagar até voltar ao valor inicial não é alteração.
- **Diálogo sem campo de texto** (confirmação ou informação: "Alterações ainda não enviadas", "Confirmar Exclusão",
  "Como usar o assistente", "Continuar o rascunho?"): o "voltar" fecha como Cancelar/Fechar (nada se perde); em
  "Continuar o rascunho?" o voltar é "decidir depois" (RN-017).
- Diálogo de carregamento (excluindo receita) não fecha por nada; tela de exclusão de conta segue o
  `docs/design/TELA-EXCLUIR-CONTA.md`.
Ex.: editando o passo "Asse por 30 minutos", troca para "Asse por 40 minutos" e aperta voltar → "Descartar o que
digitou?"; "Continuar editando" → o diálogo continua com "40"; "Descartar" → o passo continua "Asse por 30 minutos".
Abre "Adicionar ingrediente" e aperta voltar sem digitar → fecha, nada criado. "Alterações ainda não enviadas": toque
fora → nada acontece; voltar → como Cancelar (não sai da conta).
Texto da pergunta e dos botões: sugestão; final com o designer-ux (pode trocar sem mudar o sentido).
Implementação: feita em da26359/a5a33ed, exceto o diálogo de carregamento ao excluir receita, que ainda fecha pelo
"voltar" (`recipe_details_page.dart` `_excluirReceita`, achado da conferência de 2026-12-20).
Fonte: `cadastro_page.dart` (`_abrirDialogo`), `main.dart` (`_sair`), `recipe_details_page.dart`.

## Categorias e listagem

**RN-020 · Categorias fixas.** Três categorias, definidas no app: 1 Salgados, 2 Doces, 3 Bebidas. A pessoa não cria,
renomeia nem exclui categoria. Toda receita tem exatamente uma. No cadastro, a lista aparece em ordem alfabética
(Bebidas, Doces, Salgados). Receita lida do banco com categoria fora do catálogo é tratada como Salgados na leitura.
**Categoria inicial da receita nova** (alterada, P9 i e P20, 2026-12-13; implementação: feita em 833744d): aberta pelo "+" da
página de uma categoria, começa nessa categoria. Ex.: "+" na página Doces → Doces (antes: Bebidas). Pelo "+" da tela
inicial, que não tem categoria de origem: **nenhuma categoria pré-selecionada** (DONO, P20, 2026-12-13); salvar sem
escolher mostra "Selecione uma categoria" (RN-011). A pessoa pode trocar a categoria antes de salvar.
Casos de borda (confirmados pelo DONO em 2026-12-20, T-284): "Continuar o rascunho?" traz a categoria do rascunho
(RN-017); importação com "Categoria:" conhecida preenche a categoria; com categoria desconhecida e nenhuma
selecionada, continua sem categoria e avisa. Texto do designer-ux (já no código): 'A categoria "Massas" não existe no
app. Escolha uma categoria antes de salvar.'; com categoria já selecionada: '... A receita ficou em Doces; troque se
quiser.'; sem "Categoria:" e nenhuma selecionada: "Receita importada. Escolha a categoria antes de salvar.".
Fonte: `lib/models/categoria.dart`, `cadastro_page.dart` (`_carregarCategorias`), `categoria_page.dart`,
`receita_repository.dart` (`receitaFromFirestore`), `firestore.rules`.

**RN-021 · Tela inicial e listas.** A tela inicial mostra as seções Salgados, Doces e Bebidas, cada uma com todas as
receitas da categoria em lista horizontal e o botão "Ver Todos" (página da categoria, em grade de 2 colunas, com
"puxar para atualizar"). Sem receitas: "Nenhuma receita cadastrada" (tela inicial) e "Nenhuma receita de <categoria>
cadastrada" (página da categoria).
**Ordem** (alterada, P11, 2026-12-13; implementação: feita em 833744d): alfabética pelo nome, **sem diferenciar maiúsculas e
acentos**; empate desempata pelo nome como foi escrito. Vale na tela inicial e na página da categoria.
Ex.: "abacaxi", "Bolo", "Água" → "abacaxi", "Água", "Bolo" (antes, na ordem do banco: "Bolo", "abacaxi", "Água").
Ex.: "Pão de queijo" e "pao doce" → "Pão de queijo", "pao doce" ("pao d**e**" vem antes de "pao d**o**").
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

**RN-023 · Progresso do preparo fica no aparelho.** (alterada em 2026-12-13, P12, P21, P22; implementação: feita em
0273b5c, conferida em 2026-12-13.)
Antes: as marcações valiam só com a tela aberta e o campo `feito` dos passos era gravado sem uso.
Agora: as marcações de ingredientes separados e de passos feitos ficam guardadas **no aparelho** (não na nuvem), por
receita, e voltam ao abrir a receita de novo. O progresso é apagado quando:
1. a receita é concluída (todos os passos marcados) — na próxima abertura, começa desmarcada;
2. a pessoa toca em "Recomeçar" (zera as marcações na hora; texto e lugar com o designer-ux);
3. a receita é excluída (RN-019) ou a conta é excluída (RN-025).
Ex.: receita com 8 ingredientes e 5 passos; marcou 8 ingredientes e os passos 1 e 2, saiu do app; abriu no dia
seguinte → 8 ingredientes e passos 1 e 2 marcados; marcou o passo 5 por último com todos feitos → concluída; abriu de
novo → tudo desmarcado.
**O que é guardado** (DONO, P22, 2026-12-13): marcações de ingredientes, marcações de passos, passo atual e modo
(ingredientes/passos). Ao abrir a receita, os quatro voltam.
**Receita editada** (DONO, P22): se a lista de ingredientes ou a de passos mudou desde que o progresso foi guardado
(item incluído, removido, reordenado, ou nome/quantidade/unidade/texto alterado), o progresso é descartado e a receita
abre do zero. Mudar só nome da receita, foto ou categoria mantém o progresso. Vale também para edição feita em outro
aparelho (a comparação é feita ao abrir).
Ex.: passos 1 e 2 marcados, passo atual 3, modo passos; a pessoa corrige o texto do passo 4 → ao abrir, tudo
desmarcado no início. Troca só a foto → passos 1 e 2 marcados, passo 3, modo passos.
**Por conta** (DONO, P21, 2026-12-13): o progresso é guardado separado por conta no mesmo aparelho.
**Detalhes confirmados pelo analista na conferência de 0273b5c (2026-12-13; coerentes com P12/P21/P22, sem mudar o
que o dono decidiu):**
- progresso "vazio" (nada marcado, modo ingredientes, passo 1) não é guardado; modo passos sem marcação é guardado
  (o modo faz parte do que volta, P22). Ex.: ligou o assistente, passou para o modo passos e saiu → reabre no modo passos;
- receita sem passos nunca conta como concluída (o item 1 exige "todos os passos marcados"); o progresso dela só sai
  por "Recomeçar" ou exclusão;
- ao ligar o assistente com algum passo feito: retoma o passo atual guardado se ele estiver pendente, senão o primeiro
  pendente, no modo passos. Sem passo feito: mantém modo e passo guardados. Ex.: passos 1 e 2 feitos, passo atual 4
  (pendente) → assistente começa no 4; passo atual 2 (feito) → começa no 3;
- "Recomeçar" com o assistente ligado: volta ao modo ingredientes, passo 1, sem fala (a próxima fala da pessoa segue
  dali). Oferece "Desfazer" por 10 s, que restaura e guarda de novo as marcações anteriores;
- avisos: ao abrir com progresso, "Continuando de onde você parou."; ao descartar por edição (P22), "A receita foi
  editada. O preparo recomeçou do zero."; ao concluir, "Receita concluída. Da próxima vez, ela abre desmarcada."
  (textos finais com o designer-ux);
- a comparação da P22 usa as listas **como aparecem na tela**: se uma atualização do app mudar o formato de exibição
  (ex.: P23), o progresso guardado antes é descartado uma vez, com o aviso de receita editada. Aceito (raro, sem perda
  de receita).
Casos de borda: receita excluída em **outro** aparelho deixa o registro de progresso sem uso neste (só a conta o vê;
sai junto na exclusão da conta). Em outro aparelho o progresso não aparece (fica só neste); falha de disco ao guardar não trava a tela
(o preparo continua, só não é lembrado).
**Campo `feito`**: deixa de existir no modelo (o app para de gravá-lo); documentos antigos que tenham o campo continuam
válidos (as regras do servidor não o verificam).
Fonte: `lib/data/progresso_preparo.dart`, `lib/data/arquivos_da_conta.dart`, `recipe_details_page.dart`
(`_loadRecipeDetails`, `_guardarProgresso`, `_recomecar`, `_startAssistant`, `_excluirReceita`),
`lib/models/passo_preparo.dart`.

**Arquivos do aparelho por conta (P21; vale para RN-013, RN-017, RN-023 e RN-025).** Implementação: feita em
0273b5c. Rascunho, unidades salvas e progresso ficam em `contas/<uid>/` na pasta do app. **Arquivos antigos** (versão
anterior, sem conta, na raiz da pasta): adotados pela primeira conta que entrar depois da atualização; se essa conta já
tiver o mesmo arquivo, o antigo é apagado (DONO aceitou a proposta do analista na P21; confirmado na conferência de
2026-12-13). Ex.: aparelho com `unidades_salvas.json` antigo ("pitada"); conta A entra após atualizar → "pitada" passa
a ser só de A; conta B entra depois → lista vazia. Risco aceito: aparelho que já tinha duas contas antes da
atualização entrega o rascunho/unidades antigos à que entrar primeiro (hoje há 1 conta por aparelho).
A exclusão da conta (RN-025) apaga a pasta da conta e também arquivos antigos que ainda estejam na raiz (lado seguro
da LGPD: não se sabe de quem são).
**Sem backup do Android** (DONO, 2026-12-20, T-388). O app não usa o backup automático do Android nem a transferência
entre aparelhos: `android:allowBackup="false"` e, para Android 12+, regras de extração que excluem tudo tanto do backup
na nuvem quanto da transferência de aparelho para aparelho. Nada da pasta do app (fotos tiradas ou escolhidas no app,
rascunho, unidades salvas, progresso do preparo, banco local do Firestore) vai para o Google Drive. Efeito para a pessoa:
ao trocar de celular, reinstalar o app ou apagar os dados dele, perde as fotos (T-041), o rascunho (RN-017), as unidades
salvas (RN-013) e o progresso (RN-023); **as receitas voltam pela nuvem** ao entrar na conta (RN-022), com a imagem de
reserva no lugar da foto (RN-018). Ex.: 11 receitas, 7 com foto; celular novo, entra na conta → 11 receitas, todas
com o ícone da categoria; rascunho "Pudim" não aparece. Motivo: dado de conta excluída não volta por backup (RN-025) e
a Política fica exata ("só no seu celular"). Implementação: **feita** (2026-12-20, diff sobre `d54110b`):
`android/app/src/main/AndroidManifest.xml` com `allowBackup="false"`, `fullBackupContent="@xml/backup_rules"` (Android
11 e anteriores) e `dataExtractionRules="@xml/data_extraction_rules"` (Android 12+, exclui tudo em `cloud-backup` e
`device-transfer`; inclusive os domínios `device_*`, armazenamento protegido do aparelho, desde 2026-12-20). Conferido
pelo analista em 2026-12-20. Falta a frase da Política (juridico, PARECERES 2026-12-20 (c)).

## Limites de uso do assistente

**RN-024 · Limites da IA.** (2026-12-14, T-333: **sem efeito no lançamento**, que não usa IA; vale para o plano pago,
RN-027, e os números devem ser revistos na descoberta do plano, pergunta PP-05 em `DECISOES.md`.) Por aparelho (endereço de rede): até 20 pedidos por minuto e 300 a cada 24 horas (janela
contada a partir do 1º pedido). Cota geral do serviço: 2.000 chamadas à IA por dia, zerada à meia-noite UTC (21h em
Brasília; 22h no horário de verão, se voltar). Ao estourar: resposta 429 e o app segue 5 minutos no modo local
(RN-006). Os números são configuráveis no servidor.
Ex.: 21º pedido no mesmo minuto → 429 → assistente responde pelo modo local.
Casos de borda: o limite por aparelho é por endereço de rede, então pessoas na mesma rede (Wi-Fi, operadora) dividem
a mesma franquia; a cota geral é de todos os usuários juntos (um uso abusivo esgota a IA de todos até 21h).
**Alteração decidida** (DONO, P14, 2026-12-13; implementação: aguardando arquiteto-solucoes e revisor-seguranca): os
limites de 20 por minuto e 300 a cada 24 horas passam a valer **por conta** (o servidor reconhece o login), não por
rede. A cota geral de 2.000/dia continua. Pedido sem login válido é recusado e o app segue no modo local (RN-006).
Ex.: duas pessoas no mesmo Wi-Fi, cada uma com 200 pedidos no dia → nenhuma é bloqueada (hoje, a soma de 400 passa
de 300 e as duas são bloqueadas).
Pontos técnicos para o arquiteto: verificação do login no servidor, onde guardar os contadores, se o limite por rede
continua como proteção extra. Para o juridico: o servidor passa a receber o identificador da conta.
Fonte: `backend/src/config.js`, `backend/src/security.js` (`rateLimit`, `consumeAiQuota`).

## Direitos do titular (LGPD)

**RN-026 · Exportação dos dados.** (nova; DONO, P13, 2026-12-13.) A pessoa pode pedir uma cópia das suas receitas.
Por enquanto o pedido é feito **por e-mail**, no contato informado na Política de Privacidade; o dono envia as receitas
da conta em arquivo (texto ou JSON). Para evitar entregar dados a terceiros, o pedido precisa vir do e-mail da própria
conta. Prazo de resposta, texto da Política e canal de contato: com o juridico.
Ex.: pedido do e-mail da conta → arquivo com nome, categoria, ingredientes e passos de cada receita.
Casos de borda: fotos tiradas no app ficam só no aparelho da pessoa (RN-018) e não entram na cópia; pedido de outro
e-mail → pedir que escreva do e-mail da conta.
Backlog: botão "Exportar minhas receitas" no app (opção (a) da pergunta 13).
Implementação: sem código agora; depende do juridico (canal e prazo na Política de Privacidade).
