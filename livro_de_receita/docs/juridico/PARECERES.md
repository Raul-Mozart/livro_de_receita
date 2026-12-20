# Pareceres — Livro de Receitas (mais recente no topo)

Não sou advogado; estes pareceres orientam a conformidade e não substituem um profissional.

---

## 2026-12-20 · T-307: link web de exclusão como seção da Política de Privacidade

**Pergunta.** Com a decisão do dono de não ter página web que exclui a conta, a seção "Como excluir sua conta" da
Política publicada atende à Google Play? Qual prazo, como provar a identidade no pedido por e-mail, o que é apagado e o
que fica, e como confirmar ao titular?

**Resposta curta.** Atende. A Play (consulta de 2026-12-20 [CHECKLIST 1]) aceita e-mail de atendimento como caminho
de pedido e aceita apontar para uma seção da política, desde que ela seja "destacada e razoavelmente proeminente",
traga o nome do app ou do desenvolvedor como na ficha, os passos e o que é apagado e mantido. A seção foi escrita no
início da Política, com âncora `#como-excluir-sua-conta`. **Achado novo (J-26, bloqueia):** a tela de exclusão do app
(`lib/pages/excluir_conta_page.dart` l. 145-146) e o item 6 da Política prometiam que outros celulares saem da conta e
apagam a cópia local ao se conectar (P24), mas a P24 não está implementada (RN-025). Hoje o outro aparelho mantém o
cache das receitas do Firestore, as fotos e os arquivos de `contas/<uid>/`. No pedido por e-mail, isso vale até para
o celular do próprio titular. A Política agora tem as duas versões, [SEM P24] e [COM P24].

**Definições.**
- **Prazo:** até 15 dias, contados da confirmação do titular. A LGPD fixa 15 dias para a declaração completa de acesso
  (art. 19, II) e manda regulamento definir os prazos dos demais direitos (art. 18, §5º). O regulamento de direitos
  dos titulares da ANPD continua em elaboração (agenda 2025-2026; sem texto publicado encontrado em 2026-12-20:
  INCERTO). O pequeno porte teria prazo em dobro (Res. 2/2022, art. 14), mas 15 dias é simples e seguro.
- **Identidade:** o pedido precisa vir do e-mail da conta, e a confirmação é pedida **a esse e-mail** antes de apagar.
  O remetente de um e-mail pode ser falsificado, mas a resposta chega à caixa verdadeira. A exclusão é irreversível:
  apagar a conta de outra pessoa por um pedido falso seria um incidente de segurança (art. 46). Pedido de outro e-mail:
  responder sem confirmar se a conta existe. Sem acesso ao e-mail, mas com a senha: excluir pelo app. Sem e-mail e
  sem senha: responder em 15 dias com as razões (art. 18, §4º, II). Se a pessoa insistir com outros meios de prova,
  consultar um advogado.
- **O que fica:** cópias de segurança do Firebase, até 180 dias; IP do login, algumas semanas [CHECKLIST 14];
  registro do pedido, por até 5 anos; dados em outros aparelhos (J-26).
- **Confirmação:** pelo app, "Sua conta foi excluída."; por e-mail, mensagem de conclusão com a data (texto C de
  2026-12-13, "Exclusão concluída", ajustado: tirar "ao abri-lo os dados guardados no celular serão apagados"
  enquanto não houver P24; usar "os dados guardados no celular continuam nele até você desinstalar o app ou apagar os
  dados dele nas configurações do Android").

**Roteiro interno do pedido por e-mail (não publicar; base para o revisor-seguranca e o arquiteto-solucoes):**
1. Conferir no console do Firebase (Authentication) se o remetente é o e-mail de uma conta. Não sendo, mandar o texto
   "pedido de outro e-mail".
2. Responder ao e-mail da conta pedindo confirmação. Sem resposta em 30 dias, encerrar.
3. Confirmado: apagar **primeiro** todos os documentos de `users/{uid}/receitas` no Firestore e só **depois** o usuário
   no Authentication (mesma ordem da RN-025: conta apagada antes deixa receitas sem dono).
4. Enviar o e-mail de conclusão com a data. Guardar só data, e-mail, pedido e ação (a própria troca de e-mails, numa
   pasta separada, serve), por até 5 anos.
5. O acesso ao console do Firebase precisa de verificação em duas etapas, porque é ele que apaga contas.

### O que fazer agora
1. Decidir J-26: implementar a P24 antes do AAB (recomendado: a promessa já está na tela) **ou** trocar o texto da
   tela de exclusão e usar o [SEM P24] na Política.
2. Dono: criar o e-mail de contato e definir o nome do desenvolvedor exatamente como vai aparecer na ficha (J-05).

### O que fazer antes de lançar
Publicar a Política com a seção no início e conferir a âncora abrindo o link fora do app; colocar
`[URL]#como-excluir-sua-conta` no campo de exclusão de conta da Play Console e no formulário de Segurança dos dados;
conferir no console que o Firestore não tem backup agendado nem PITR (se tiver, declarar o prazo); deixar pronto o
roteiro interno e os textos de e-mail (J-27). Com o plano pago, acrescentar "cancele a assinatura antes" (trecho em
`POLITICA-PRIVACIDADE-PLANO-PAGO-IA.md`).

### O que monitorar
Regulamento de direitos dos titulares da ANPD (prazos de eliminação e de confirmação de identidade); mudanças na
página de exclusão de conta da Play; tempo real de atendimento dos pedidos (se passar de 15 dias, rever o processo).

---

## 2026-12-14 (tarde) · T-333: documentos jurídicos para o lançamento sem IA (RN-027, opção d)

**Pergunta.** Com o lançamento só com o interpretador local, o que muda na Política, no checklist, no formulário de
Segurança dos dados e nos questionários de IA da Play? A Política cobre o reconhecimento de fala do aparelho?

**Resposta curta.** A opção (d) tira **todos** os bloqueios ligados à IA (relato no app, idade 18+ do Gemini, backend
para o revisor, plano do Gemini, aviso de IA). Condição: o AAB de lançamento sem `ASSISTANT_AI_ENABLED=true` (a trava
está no código e o `app.env` saiu do APK). A Política foi reescrita sem Gemini, relatos, OpenAI e IP do backend; os
trechos ficaram em `POLITICA-PRIVACIDADE-PLANO-PAGO-IA.md` (não vigente). O reconhecimento de fala **não estava bem
coberto**: a Política dizia só "normalmente do Google"; agora diz que o serviço de voz do aparelho pode enviar o áudio
aos servidores do fornecedor, sob a política dele (a documentação do Android diz que ele "provavelmente" faz isso), e
que o app não grava nem guarda áudio nem texto. O lançamento continua **NÃO APTO** por itens sem relação com IA:
página web de exclusão (J-02), Política publicada com link no app (J-04), responsável e e-mail (J-05), formulário
preenchido (J-15).

### O que fazer agora
1. Dono: nome do responsável (e CNPJ, se MEI) e e-mail de contato (J-05); autorizar o deploy da página de exclusão
   (J-02, ADR-001).
2. Dev: link da Política na tela de login/cadastro e no menu (J-04).

### O que fazer antes de lançar
Publicar a Política (URL pública); preencher a Segurança dos dados pelo quadro do `CHECKLIST.md` (sem "texto enviado
à IA"; áudio: não coletado pelo app, com a alternativa conservadora anotada); ficha sem citar IA nem plano pago e
"não" na pergunta sobre IA generativa (J-23); AAB sem `ASSISTANT_AI_ENABLED` (J-24); revisão completa (licenças,
imagens, idade/ECA Digital J-25, acessibilidade).

### O que monitorar
Se a Play passar a tratar o reconhecimento de voz do sistema na Segurança dos dados; redação das perguntas de IA na
Console; qualquer build com a IA ligada exige reativar D9-D13, a Política do plano pago e o `AVALIACAO-T200-IA.md`.

---

## 2026-12-14 · T-200: conteúdo gerado por IA no assistente (Gemini) antes da Play
> Atualização (tarde): o dono adotou a opção (d). Os bloqueios abaixo valem só para o plano pago futuro.

**Pergunta.** O que a Play, os termos da API Gemini, a LGPD e o CDC exigem do assistente com IA, o que bloqueia a
publicação e quais textos usar. Detalhe, opções de idade e textos T1-T6: `AVALIACAO-T200-IA.md`.

**Resposta curta.** As regras de conteúdo (RN-001, RN-003, RN-004 com pós-filtro e recusa de temas de saúde) estão
bem desenhadas e cumprem o "não usar para aconselhamento médico" dos termos do Gemini. Bloqueiam a publicação **com
a IA ligada**: relato de resposta dentro do app (Play), aviso de IA na 1ª ativação (CDC, saúde), decisão sobre a
idade mínima de 18 anos dos termos do Gemini, backend hospedado para o revisor da Play. Novo achado: `providers.js`
não define `safetySettings`, e o padrão nos modelos 2.5+ é Off.

### O que fazer agora
1. Dono: opção de idade (a) app 18+, (b) outro provedor, (c) IA só para 18+ confirmados, (d) lançar sem IA; e plano
   pago do Gemini (recomendado).
2. Analista: regras do aviso de IA, do relato e da idade (conforme a opção).

### O que fazer antes de lançar
Relato (T2) e aviso (T1) no app; `safetySettings` explícitos e bateria adversarial documentada; backend com HTTPS e
conta de teste na Play Console; Política com T3 e Termos de Uso com T4; formulário de Segurança dos dados com D9 e D13.

### O que monitorar
Termos do Gemini (idade, uso de dados), política de IA da Play, orientações da ANPD sobre aferição de idade (ECA
Digital), relatos recebidos (usar para ajustar prompt e filtros).

---

## 2026-12-13 · Exclusão de conta (P1, P24), exportação (P13), Política de Privacidade e aviso de IA (T-200)

**Pergunta.** O que a Google Play e a LGPD exigem para o desenho decidido (exclusão no app com senha + página web;
exportação por e-mail; outros aparelhos desconectados e limpos), quais textos usar e o que entra na Política. Incluir
o aviso de conteúdo gerado por IA (T-200) e a RN-004. Detalhe e fontes: `CHECKLIST.md`; dados: `DADOS-PESSOAIS.md`;
rascunho da Política: `POLITICA-PRIVACIDADE.md`.

### Requisitos aplicados ao desenho
**Google Play** (consultado em 2026-12-13):
- App que cria conta precisa de caminho **dentro do app** para excluir a conta e os dados ligados a ela, fácil de
  achar (menu ao lado de "Sair" atende). Desativar ou "congelar" a conta não conta como exclusão.
- Precisa também de um **link na web**: funcional, com o nome do app ou do desenvolvedor igual ao da ficha, com os
  passos em destaque, que permita pedir a exclusão **sem reinstalar o app**. O link vai no formulário de Segurança dos
  dados e deve aparecer na Política.
- Pode reter dados por segurança, prevenção de fraude ou obrigação legal, desde que **diga** quais e por quanto tempo
  (na Política). Dados com terceiros (Firebase): apagar do seu lado e pedir ao provedor que apague.
- Prazo: a Play não fixa um número; pede atendimento "razoavelmente rápido" e que a pessoa saiba o que esperar.
- Política de Privacidade obrigatória: link na Play Console **e** link ou texto dentro do app; precisa ter
  identificação e contato do desenvolvedor, dados coletados e compartilhados, segurança, retenção e exclusão.

**LGPD:**
- Eliminação (art. 18, VI) e término do tratamento (arts. 15-16): o desenho P1 cumpre. A ordem receitas → conta →
  aparelho é a correta: evita dado na nuvem sem dono. Exceções de conservação (art. 16) são estreitas; o que sobra fica
  nos provedores (backups do Firebase até 180 dias; IP do login algumas semanas) e precisa estar na Política.
- Acesso e portabilidade (art. 18, II e V; art. 19): exportação por e-mail é suficiente (a LGPD não exige botão).
  Formato reutilizável (JSON) + versão legível; envio por meio eletrônico seguro ao e-mail da conta (art. 19, §2º, I).
  A portabilidade ainda depende de regulamento da ANPD, não publicado até esta consulta (INCERTO: verificar).
- Prazo: 15 dias para a declaração completa (art. 19, II). Agente de pequeno porte tem prazo em dobro (Res. CD/ANPD
  2/2022, art. 14), mas recomendo **prometer 15 dias** para todos os pedidos.
- Canal: o pequeno porte é dispensado de encarregado, mas **precisa** de um canal com o titular (art. 11, §1º): um
  e-mail dedicado, publicado na Política.
- P24 (outros aparelhos): coerente com a eliminação; a cópia local é dado da conta mantido pelo app.

### Textos prontos (finalizar com o designer-ux)
**A. Tela de confirmação de exclusão (app)**
- Título: **Excluir sua conta?**
- Corpo:
  "Isto apaga para sempre:
  • todas as suas receitas, na nuvem e neste celular;
  • as fotos das receitas guardadas no app (as fotos da galeria do celular não são apagadas);
  • o rascunho, as unidades salvas e o progresso do preparo;
  • sua conta (e-mail e senha).
  Alterações que ainda não foram enviadas à nuvem também se perdem.
  Se a conta estiver aberta em outro celular, ele sai da conta e apaga as receitas guardadas nele quando se conectar à
  internet.
  **Não é possível desfazer.** Quer uma cópia das suas receitas antes? Peça por e-mail: [e-mail de contato]."
- Campo: "Digite sua senha para confirmar"
- Botões: "Cancelar" (padrão) · "Excluir conta" (destrutivo)
- Link discreto: "O que acontece com os meus dados" → seção 6 da Política.
- Depois: "Sua conta foi excluída." (RN-025). Senha esquecida: "Esqueci minha senha" já existe no login; citar na
  página web.

**B. Página web de exclusão** (cabeçalho comum às duas opções do arquiteto)
"**Livro de Receitas** — [nome do desenvolvedor como na ficha da Play]
**Como excluir sua conta e seus dados**
Pelo app: abra o Livro de Receitas, toque no menu da tela inicial e em "Excluir conta". Confirme com a sua senha.
[Opção A, página com login:] Pela web: entre com o e-mail e a senha da conta abaixo e toque em "Excluir minha conta".
A exclusão acontece na hora.
[Opção B, pedido por e-mail:] Pela web, sem o app: envie um e-mail para mozartlabs.suporte@gmail.com, **a partir do e-mail da
sua conta**, com o assunto "Excluir minha conta". Respondemos e concluímos em até 15 dias.
**O que é apagado:** a conta (e-mail e senha) e todas as receitas guardadas na nuvem.
**O que fica no celular:** fotos, rascunho e progresso ficam só no aparelho. Abrir o app depois da exclusão apaga
esses dados; desinstalar o app também.
**O que pode ficar por um tempo:** cópias de segurança do Google (Firebase), apagadas em até 180 dias; registros de
segurança do login, por algumas semanas; o registro do seu pedido (data e e-mail), por até 5 anos.
Esqueceu a senha? Use "Esqueci minha senha" na tela de login do app [ou na página].
Política de Privacidade: [URL]."
(Na opção A, a página precisa seguir a mesma ordem da RN-025 e apagar só depois de confirmar a senha.)

**C. E-mails de resposta (RN-026 e opção B)**
- Recebimento: "Recebemos seu pedido em [data]. Vamos responder em até 15 dias."
- Cópia dos dados — assunto "Cópia dos seus dados — Livro de Receitas":
  "Olá! Segue a cópia dos dados ligados à sua conta, pedida em [data]:
  • receitas.json: todas as receitas (nome, categoria, ingredientes, passos, datas), em formato aberto, que pode ser
    usado em outros apps;
  • receitas.txt: as mesmas receitas, para leitura;
  • dados da conta: e-mail [e-mail], conta criada em [data], último acesso em [data].
  O que não está no arquivo: as fotos, que ficam só no seu celular; o que você falou ao assistente, que não guardamos.
  Para corrigir uma receita, edite no app. Para excluir a conta, use "Excluir conta" no app ou [URL].
  Dúvidas: responda este e-mail."
- Pedido de outro e-mail (não confirmar se a conta existe): "Por segurança, só atendemos pedidos enviados a partir do
  e-mail da própria conta. Se você tem uma conta no Livro de Receitas, envie o pedido a partir desse e-mail."
- Exclusão concluída (opção B): "Sua conta e suas receitas foram excluídas em [data]. Cópias de segurança do Google
  somem em até 180 dias. Se ainda tiver o app instalado, ao abri-lo os dados guardados no celular serão apagados."

**D. Aviso de IA no assistente (T-200), uma vez, na 1ª vez que o assistente usar IA (e acessível depois)**
"**Sobre as respostas do assistente**
O assistente segue a sua receita. Quando ela não traz uma informação, ele pode dar uma referência geral, criada por
inteligência artificial: trate como **sugestão** e confira o ponto do alimento e a embalagem. Carnes, aves, peixes e
ovos devem ficar bem cozidos por inteiro.
Sobre alergias, alimentação de bebês e gestantes e validade de alimentos, ele não orienta: consulte um profissional
ou uma fonte confiável.
Para responder, o que você fala e a receita aberta são enviados ao nosso servidor e ao serviço de IA do Google.
Não fale dados pessoais. [Política de Privacidade] · [Entendi]"
- Botão no assistente: "Relatar resposta" → "Achou uma resposta errada, perigosa ou ofensiva? Conte para nós." (envia
  só a pergunta e a resposta, sem e-mail nem receita inteira, salvo se a pessoa escolher incluir).
- Por voz, não repetir o aviso a cada resposta: o "em geral..." da RN-003 já marca a sugestão.
- Termos de Uso (trecho): "As referências gerais do assistente são sugestões geradas por inteligência artificial e
  podem conter erros. Confira o cozimento dos alimentos e siga a sua receita e as embalagens." Não usar cláusula que
  isente o desenvolvedor de responsabilidade: é nula pelo CDC (art. 51, I) e passa má impressão.

### O que fazer agora
1. Dono: definir e-mail de contato dedicado e o nome (e CNPJ, se MEI) que aparecem na Política e na ficha.
2. Dono: decidir o público do app frente aos termos da API Gemini (18+ ou outro provedor) e plano gratuito ou pago.
3. Arquiteto: escolher a opção A ou B da página web e onde publicar Política e página (plano Spark).

### O que fazer antes de lançar
1. Implementar RN-025 (app) e publicar a página web; testar só em contas de teste.
2. Publicar a Política (preencher os [colchetes]) com link na Play Console, no login/cadastro e no menu.
3. Aviso de IA e "Relatar resposta" (T-200); fechar a RN-004 (implementação parcial).
4. Ter pronto o procedimento para gerar a cópia dos dados em até 15 dias e apagar o arquivo depois de enviar.
5. Formulário de Segurança dos dados coerente com `DADOS-PESSOAIS.md`, com o link de exclusão.
6. Revisão completa do juridico (itens "não analisados" do `CHECKLIST.md`).

### O que monitorar
- Regulamento da ANPD sobre direitos dos titulares (prazos e portabilidade): ajustar prazos e formato se sair.
- Mudanças nos termos da API Gemini e nas políticas de exclusão de conta e de IA da Play.
- Monetização ou formalização como MEI: reavaliar Marco Civil art. 15 e enquadramento (advogado/contador).
- Volume de pedidos de cópia: se crescer, antecipar o botão "Exportar minhas receitas".
