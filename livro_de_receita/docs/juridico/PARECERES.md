# Pareceres — Livro de Receitas (mais recente no topo)

Não sou advogado; estes pareceres orientam a conformidade e não substituem um profissional.

---

## 2026-12-22 · Política de Privacidade: versão final para publicar

**Pergunta.** Com as decisões do dono de 2026-12-22 (aplicar os textos do T-391 e do T-388, T-389 a implementar,
T-409 feito, desenvolvedor "Mozart Labs", lançamento sem IA, exclusão por e-mail atendida à mão), a Política fica
pronta para publicar? O que ainda bloqueia a Play?

**Evidência.** `POLITICA-PRIVACIDADE.md` (reescrita nesta data); RN-025 em `docs/negocio/REGRAS.md` l. 611-685 (P24,
T-409, SEC-LB-07; o T-389 ainda aparece como recomendação PENDENTE em l. 680-683); ADR-004 (seção "Como excluir sua
conta"); `lib/util/links.dart` l. 8 (`kUrlPoliticaPrivacidade = ''`) e os links em `login_page.dart`,
`appbar_customizado.dart` e `excluir_conta_page.dart`. Fontes novas (consulta de 2026-12-22): LGPD art. 33 no
Planalto; Termos de Tratamento de Dados do Firebase (modificados em 21/08/2024).

**Resposta curta.**
- **A Política está APTA para publicar.** Mudanças: data 2026-12-22; marcas [SEM P24]/[COM P24] e colchetes
  removidos; título da seção de exclusão como no ADR-004 ("Como excluir sua conta do Livro de Receitas", âncora
  `#como-excluir-sua-conta`) e "Mozart Labs" no topo, na seção e no item 1; textos (a) e (b) do T-391 aplicados com
  duas correções; frase do backup (texto c, opção "Desligar", parecer T-388) no item 2; "o mesmo e-mail pode criar
  conta nova, vazia" (ADR-004); item 9 (idade) com o texto sugerido, provisório até o J-25.
- **Correção 1 (T-389).** O 1º caso do texto (a) deixou de ser "não apaga nada": com outra conta conectada, o app
  apaga as fotos, o rascunho, as unidades e o progresso da conta excluída, e só a cópia das receitas fica. Condição:
  **o AAB enviado à Play precisa ter o T-389**. Sem ele, o texto promete mais do que o app faz (art. 6º, VI).
- **Correção 2 (T-409 e SEC-LB-07).** O 2º caso ("login encerrado antes de o app conferir") agora explica que o app
  volta à tela de entrar com aviso e não apaga nada. Tirei a palavra "raros": se o T-411 mostrar que, no Firebase
  real, a conta excluída sempre chega como login recusado, esse caso vira o comum. O texto atual continua verdadeiro
  nas duas hipóteses. Se a regra mudar (opção b do SEC-LB-07), a Política muda junto.
- **Correção 3 (item 5, transferência).** O rascunho dizia que o Google adota as cláusulas-padrão da ANPD. Os termos
  de tratamento de dados do Firebase não citam LGPD, ANPD nem cláusulas brasileiras, então a frase saiu. A base
  citada agora é o art. 33, IX, com o art. 7º, V (transferência necessária ao serviço pedido pelo titular).
- **Página na Cloudflare (pergunta do ADR-004).** Uma frase no item 4: a Cloudflare registra dados técnicos da
  visita; não usamos cookies nem analytics. Não é preciso aviso de cookies (sem cookies nem rastreadores nossos). Nova
  linha D14 em DADOS-PESSOAIS.
- **IA.** A Política não promete IA. Só diz que o app não envia a fala nem a receita a serviços de IA, o que é
  verdade no build sem `ASSISTANT_AI_ENABLED` (J-24).
- **Exclusão por e-mail sem Cloud Function (T-281, ADR-004).** O texto já descreve atendimento em até 15 dias após a
  confirmação. Feito à mão, isso cumpre o art. 18 desde que o dono cumpra o prazo. O risco de esquecer é operacional,
  não de texto. Ter o roteiro pronto antes do 1º pedido (J-27).
- **J-05 deixa de bloquear.** "Mozart Labs" + e-mail atendem à Play se o nome for idêntico ao da ficha. Se o app for
  de um MEI, acrescentar o CNPJ é recomendado.

### O que fazer agora
1. Agente principal: gerar o HTML a partir de "# Política de Privacidade" (as notas do topo não vão), com
   `id="como-excluir-sua-conta"` no h2 da seção.
2. Dono: confirmar que o nome do desenvolvedor na ficha da Play é exatamente "Mozart Labs"; publicar (ADR-004).
3. Código: implementar o T-389; preencher `kUrlPoliticaPrivacidade` com a URL publicada.
4. Analista-negocio: registrar na RN-025 a decisão do T-389 (hoje PENDENTE em REGRAS.md).

### O que fazer antes de lançar
1. Dono: URL da Política e `URL#como-excluir-sua-conta` na Play Console; preencher o formulário de Segurança dos
   dados (J-15) pelo quadro do CHECKLIST; testar o link com âncora fora do app.
2. AAB com T-389, T-409, URL preenchida e sem IA (J-24, J-26).
3. Revisão completa pré-Play (passo 8): J-01, J-03 (backup/PITR do Firestore), J-25 (idade e ECA Digital; o item 9
   pode mudar), licenças e imagens.

### O que monitorar
Resultado do T-411 (SEC-LB-07): se a regra mudar, revisar "O que pode ficar" e o item 6. Termos do Firebase (se
surgirem cláusulas da ANPD); regulamento de direitos dos titulares da ANPD (prazos); cumprimento dos 15 dias nos
pedidos por e-mail.

---

## 2026-12-20 · T-388: backup do Android desligado, o que muda na Política

**Pergunta.** Com o backup do Android desligado (decisão do dono, T-388), o que muda para a Política de Privacidade
e para o J-29? Ela pode seguir sem edição agora?

**Evidência.** `android/app/src/main/AndroidManifest.xml` l. 10-12 (`allowBackup="false"`, `fullBackupContent` e
`dataExtractionRules`); `res/xml/backup_rules.xml` (Android 11 e anteriores) e `res/xml/data_extraction_rules.xml`
(Android 12+: `cloud-backup` e `device-transfer` excluem os domínios root, file, database, sharedpref e external);
`docs/negocio/REGRAS.md`, bloco "Sem backup do Android" e RN-018/RN-025. Política (rascunho de 2026-12-20): item 2
("Só no seu celular (não enviamos para a nuvem)") e "Desinstalar o app apaga os dados que ficam só no celular".
Fonte do Auto Backup: a consulta de 2026-11-02 (`Controle de Financas/docs/juridico/ALLOW-BACKUP.md`), com menos de
90 dias; não repeti a pesquisa.

**Resposta curta.**
- Foi escolhida a opção "Desligar" do texto (c) do parecer T-391. A lacuna de transparência do J-29 acaba. As frases
  "não enviamos para a nuvem" e "desinstalar apaga" do rascunho **passam a ser exatas**, e a cópia no Google Drive não
  traz mais de volta os dados de uma conta excluída (art. 16 e art. 6º, III e VI, da LGPD). J-29 passa a ✅ e deixa
  de ser condição para publicar a Política.
- **O que fica de efeito para a pessoa:** quem troca de celular, reinstala o app ou apaga os dados dele perde as
  fotos, o rascunho, as unidades salvas e o progresso. As receitas voltam pela nuvem no login. A lei não obriga o app
  a guardar esses dados. Avisar a perda é boa prática de informação clara (CDC art. 6º, III; LGPD art. 9º, II). A
  Política atual já diz "Só no seu celular", então a frase abaixo é **recomendada, não obrigatória** e não bloqueia.
- **Pendência do dono (não aplicada; o dono decidiu não editar nem publicar a Política agora).** No item 2, logo
  depois de "Só no seu celular (não enviamos para a nuvem): ... e o progresso do preparo.", acrescentar:
  > O app não usa o backup automático do Android: as fotos, o rascunho, as unidades salvas e o progresso não vão
  > para o seu Google Drive e se perdem se você desinstalar o app, apagar os dados dele ou trocar de celular. As
  > receitas voltam da nuvem quando você entra na conta, com a imagem padrão da categoria no lugar da foto.
  Nada mais muda na Política por causa do T-388. Os textos (a) e (b) do parecer T-391 (J-26) continuam pendentes.
- **Formulário de Segurança dos dados:** nada muda. Fotos, rascunho, unidades e progresso continuam "não coletados"
  (ficam só no aparelho).
- **INCERTO: verificar (técnico, revisor-seguranca):** (1) se o manifest final do AAB mantém os três atributos depois
  da fusão com os plugins; (2) se ferramentas de transferência de fabricantes (por exemplo, a cópia por cabo de
  celular para celular) respeitam o `device-transfer`. Se alguma não respeitar, a frase acima continua correta para o
  backup do Google. Só seria preciso ressalvar a transferência por cabo.

### O que fazer agora
1. Nada na Política nem no código (decisão do dono). DADOS-PESSOAIS (D5, D6, D7) e CHECKLIST (J-29) atualizados.

### O que fazer antes de lançar
1. Dono: ao publicar a Política (J-04), incluir a frase acima junto com os textos (a) e (b) do parecer T-391.
2. revisor-seguranca: conferir o manifest final do AAB e testar se nada vai para o backup (itens INCERTO acima).

### O que monitorar
Se as fotos forem para a nuvem (T-041), reescrever a frase e a D6. Também monitorar mudanças no Auto Backup e na
transferência entre aparelhos do Android, e o pedido de alguém que perdeu fotos ao trocar de celular (sinal de que
o aviso precisa aparecer também no app).

---

## 2026-12-20 · T-391: cópia local de conta excluída que fica no aparelho (T-372, T-373) e backup do Android (T-388)

**Pergunta.** A Política atual cobre a retenção da cópia local da conta excluída quando (1) a resposta "conta A
excluída" chega com outra conta B já conectada (T-372: o app não limpa), (2) o Firebase desconecta a conta sozinho
antes da conferência (T-373: não limpa) e (3) o `android:allowBackup` ligado por padrão (T-388) pode restaurar dados
de conta excluída? Há lacuna LGPD? Bloqueia o lançamento?

**Evidência.** `lib/widgets/auth_gate.dart` l. 83-86 (T-372: "limpeza ignorada" com outra conta conectada); RN-025,
casos de borda "outro aparelho" (lacunas aceitas BAIXO pelo analista, 2026-12-20); `android/app/src/main/AndroidManifest.xml`
sem `allowBackup`, `fullBackupContent` nem `dataExtractionRules` (padrão = backup ligado); fotos e `contas/<uid>/`
em `getApplicationDocumentsDirectory` (`lib/data/arquivos_da_conta.dart` l. 23). Tela de exclusão
(`lib/pages/excluir_conta_page.dart` l. 147-148): "ele sai da conta e apaga as receitas guardadas nele quando se
conectar à internet". Política (rascunho de 2026-12-20): seção "O que pode ficar" e item 6, versões [SEM P24]/[COM P24];
item 2 ("Só no seu celular (não enviamos para a nuvem)") e item 6 ("Desinstalar o app apaga os dados que ficam só no
celular").

**Resposta curta.**
- **A retenção em si é aceitável** (não é ❌). O art. 16 da LGPD manda eliminar "no âmbito e nos limites técnicos das
  atividades". Nos dois casos o app não tem como limpar sem prejudicar a conta B (T-372) ou sem saber se a conta foi
  excluída (T-373). A cópia fica na área privada do app, não aparece para outra conta no app, e o desenvolvedor não tem
  acesso a ela. O risco para o titular é baixo. Mesmo assim, a recomendação PENDENTE do analista (apagar `contas/<uid A>/`
  e as fotos de A sem tocar em B, ou marcar A "pendente de limpeza" e concluir no próximo "Sair") atende melhor à
  necessidade (art. 6º, III) e ao art. 16, e simplifica a Política. Recomendo, sem bloquear.
- **Lacuna de transparência (art. 6º, VI; art. 9º, II: "forma e duração do tratamento"): sim, ⚠️.** Com a P24
  implementada (T-280), a versão certa passa a ser a [COM P24]. Mas ela diz que o celular "sai da conta e apaga"
  quando se conecta, sem exceção. Nos casos T-372 e T-373 isso não acontece: os dados ficam até desinstalar. A [SEM P24]
  ficou imprecisa no sentido oposto, porque diz que nada é apagado. Nenhuma das duas está certa hoje.
- **Backup do Android (T-388): lacuna de transparência também, ⚠️.** Com o padrão ligado, o próprio Android copia para
  o Google Drive da pessoa os arquivos do app (fotos, `contas/<uid>/`, o banco local do Firestore e, provavelmente, a
  sessão do login; conferência técnica: revisor-seguranca). A cópia é substituída no backup seguinte (cerca de 1 dia)
  e volta sozinha ao reinstalar ou ao configurar um celular novo (fonte: Auto Backup do Android, consultada em
  2026-11-02, `Controle de Financas/docs/juridico/ALLOW-BACKUP.md` §2). Depois de uma exclusão, uma reinstalação pode
  trazer de volta dados da conta excluída. Se a sessão voltar junto, a P24 apaga ao abrir com internet. Se não voltar,
  cai no caso T-373. O desenvolvedor não acessa essa cópia: o serviço é entre a pessoa e o Google. O risco LGPD é baixo.
  Mas três frases do rascunho ficam inexatas com o backup ligado: "não enviamos para a nuvem" (item 2), "desinstalar
  apaga" (item 6) e "ficam até desinstalar" (seção de exclusão). Prazo em que o Google apaga o backup de um aparelho
  parado: INCERTO, verificar.
- **Bloqueia?** Nenhum dos três cria ❌ novo. Viram **condição de publicação da Política** (J-04, já ❌): ela não pode
  ir ao ar nem com a [COM P24] atual nem sem uma frase sobre o backup. Por isso **a decisão do T-388 precisa vir antes**
  de publicar a Política, porque o texto depende dela. Manter a Política como está agora (sem editar) está certo,
  porque ela ainda não foi publicada.

**Texto sugerido (aplicar quando o dono decidir mexer na Política; não aplicado agora).**

(a) Seção "O que pode ficar", trocar o item "Em outros celulares" ([SEM P24] e [COM P24]) por:
> - **Em outros celulares com o app** (no Jeito 2, inclusive o seu): na primeira vez que o app abrir com internet,
>   ele sai da conta excluída e apaga a cópia das receitas, as fotos, o rascunho, as unidades salvas e o progresso
>   daquela conta. Sem internet, o app não tem como saber da exclusão, e esses dados ficam até a próxima conexão.
>   Em dois casos raros o app não consegue apagar sozinho: se outra conta já tiver entrado naquele celular antes de o
>   app saber da exclusão, ou se o login da conta for encerrado antes de o app conferir. Nesses casos, os dados ficam
>   na área do app naquele celular (não aparecem para outra conta) até você desinstalar o app ou apagar os dados dele
>   nas configurações do Android.

Se o dono aprovar a recomendação do analista (limpar no próximo "Sair"), trocar o 1º caso por: "se outra conta já
tiver entrado naquele celular antes de o app saber da exclusão, a limpeza acontece quando essa outra conta sair".

(b) Item 6, trocar o trecho [SEM P24]/[COM P24] por:
> Outros celulares: saem da conta e apagam a cópia local quando se conectarem à internet. Em casos raros (outra conta
> já conectada naquele celular ou login encerrado antes da conferência), os dados ficam no celular até o app ser
> desinstalado ou ter os dados apagados nas configurações do Android.

(c) Backup do Android, conforme a decisão do T-388:
- **Desligar** (`allowBackup="false"` + `dataExtractionRules` excluindo também a transferência entre aparelhos):
  no item 2, depois de "Só no seu celular": "O app não usa o backup automático do Android: as fotos, o rascunho, as
  unidades salvas e o progresso não vão para o seu Google Drive e se perdem ao desinstalar o app ou trocar de celular.
  As receitas voltam da nuvem quando você entra na conta." Nada mais muda.
- **Manter ligado**: no item 2, trocar "(não enviamos para a nuvem)" por "(não enviamos para a nossa nuvem)" e
  acrescentar: "Se o backup do Android estiver ligado na sua conta Google, o próprio Android guarda no seu Google
  Drive uma cópia dos dados do app neste celular (fotos, rascunho, unidades salvas, progresso e a cópia das receitas).
  Nós não temos acesso a ela. Ela volta sozinha se você reinstalar o app ou configurar um celular novo, e é
  substituída no backup seguinte." No item 6 e na seção de exclusão: "Desinstalar o app apaga os dados que ficam só
  no celular, mas a cópia do backup do Android pode trazê-los de volta ao reinstalar, até o próximo backup. Para
  apagá-la, use as opções de backup da sua conta Google [caminho: INCERTO, conferir no aparelho e na ajuda do
  Google]." Formulário Segurança dos dados: continua "não coletado" para fotos e rascunho (leitura minha; INCERTO,
  ver `ALLOW-BACKUP.md` do Finanças).

Recomendação para o T-388: **desligar**. As receitas já estão na nuvem, o texto fica simples e acaba a volta de dados
de conta excluída. O custo é de produto: as fotos (só locais, T-041) se perdem na troca de celular. Quem decide é o
dono, com o analista-negocio.

(d) Tela de exclusão (`excluir_conta_page.dart` l. 147-148): como resumo, a frase pode ficar, porque a Política traz
as exceções. Opcional (designer-ux): "Se a conta estiver aberta em outro celular, em geral ele sai da conta e apaga
as receitas guardadas nele quando se conectar à internet."

### O que fazer agora
1. Nada no código nem na Política (decisão do dono). Registrar J-26 (atualizado), J-28 e J-29 no CHECKLIST (feito).
2. Dono: decidir o T-388 (desligar ou manter o backup) e a recomendação PENDENTE do analista no T-372.

### O que fazer antes de lançar
Publicar a Política com os textos (a), (b) e (c) conforme as decisões, e apagar as marcas [SEM P24]/[COM P24].
Conferir se o AAB tem o manifest da opção escolhida (revisor-seguranca).

### O que monitorar
Regulamento de direitos dos titulares da ANPD (prazos de eliminação); mudança no Auto Backup do Android (o padrão do
`allowBackup` ou da transferência entre aparelhos); se as fotos forem para a nuvem (T-041), refazer (c).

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
