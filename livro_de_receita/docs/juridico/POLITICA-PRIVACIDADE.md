RASCUNHO · 2026-12-14 · base legal consultada em 2026-12-13 e 2026-12-14

> Notas para o dono (apagar antes de publicar): preencher tudo entre [colchetes]; publicar numa URL pública e colocar
> o link na Play Console e dentro do app (tela de login/cadastro e menu). Coerente com `DADOS-PESSOAIS.md`: se o app
> passar a coletar outro dado, a Política muda junto. Trechos marcados [SE ...] dependem de decisões abertas
> (CHECKLIST J-02, J-09, J-11, J-18). Não substitui revisão de um advogado.

# Política de Privacidade — Livro de Receitas

Última atualização: [data da publicação]

Esta política explica quais dados o app **Livro de Receitas** usa, para quê, com quem, por quanto tempo e como você
pode pedir uma cópia ou a exclusão deles.

## 1. Quem é o responsável
[Nome completo do desenvolvedor] [SE MEI: , CNPJ [número]], responsável pelo app (controlador dos dados, pela Lei
Geral de Proteção de Dados, LGPD).
Contato para privacidade e para os seus direitos: **[e-mail de contato]**.

## 2. Quais dados usamos e para quê

**Sua conta.** E-mail e senha, para criar a conta, entrar e recuperar a senha. A senha é guardada pelo serviço de
login do Google (Firebase) de forma protegida; nós não temos acesso a ela. O serviço também registra o endereço de
internet (IP) e o tipo de aparelho no login, para segurança.

**Suas receitas.** Nome, categoria, ingredientes, passos e datas de criação e alteração. Ficam guardados na nuvem
(Google Firebase, servidores em São Paulo) para você acessar em outros aparelhos, e uma cópia fica no seu celular para
o app funcionar sem internet.

**Só no seu celular (não enviamos para a nuvem):** as fotos das receitas, o rascunho de receita nova, as unidades de
medida que você salvou e o progresso do preparo.

**Assistente de voz.** O app pede acesso ao microfone só para o assistente. Quem transforma a sua fala em texto é o
serviço de reconhecimento de voz do seu celular (normalmente do Google); o app não grava nem guarda o áudio.
Quando o assistente precisa de inteligência artificial, enviamos ao nosso servidor e ao serviço de IA do Google
(Gemini): o texto do que você falou, as últimas falas da conversa e a receita aberta (nome, categoria, ingredientes,
passos e em que passo você está). **Não enviamos seu e-mail nem seu nome à IA.** Nosso servidor não guarda essas
conversas. Para controlar o limite de uso, o servidor usa por até 24 horas o endereço de internet (IP) do aparelho
[SE P14 implementada: e um identificador da sua conta].
[SE Gemini gratuito:] O Google pode guardar e usar esse conteúdo para melhorar os serviços dele, inclusive com
leitura por pessoas da equipe do Google. Por isso, **não fale dados pessoais para o assistente** (como nomes,
endereços ou documentos).
[SE Gemini pago:] O Google não usa esse conteúdo para treinar a IA; guarda por tempo limitado só para evitar abusos e
cumprir a lei.
As respostas que vêm da inteligência artificial são criadas automaticamente e podem conter erros. Elas não usam
seus dados para tomar decisões sobre você.
[SE opção de idade (a) ou (c), CHECKLIST J-09:] O assistente com IA é só para maiores de 18 anos, por exigência do
serviço de IA do Google.

**Relatos de respostas.** Se você usar "Relatar resposta", recebemos a sua pergunta, a resposta do assistente, o
motivo escolhido, o comentário (se escrever) e a data, sem o seu e-mail. Usamos só para corrigir e melhorar o
assistente e apagamos em até 90 dias depois de analisar. [Onde fica: preencher com o provedor escolhido.]

Não usamos anúncios, não fazemos rastreamento para publicidade e não vendemos dados.

## 3. Por que podemos usar esses dados (bases legais)
- Conta, receitas e assistente: para prestar o serviço que você pediu ao usar o app (LGPD, art. 7º, V).
- Registro de IP e limite de uso: segurança e prevenção de abuso (legítimo interesse, art. 7º, IX).
- Relatos de respostas do assistente: corrigir e melhorar as respostas da IA (legítimo interesse, art. 7º, IX).
- Registro dos seus pedidos de direitos: para cumprir a lei e comprovar o atendimento (art. 7º, II).

## 4. Com quem compartilhamos
- **Google (Firebase)**: login e guarda das receitas, como prestador de serviço.
- **Google (Gemini)**: respostas do assistente com IA (ver item 2).
- **[Provedor de hospedagem do servidor do assistente, país]**.
- [SE OpenAI ativo: OpenAI, serviço de IA reserva, EUA.]
- Autoridades, só quando a lei ou uma ordem judicial exigir.

## 5. Dados fora do Brasil
O login do Firebase funciona em servidores nos Estados Unidos, e o serviço de IA pode processar dados nos Estados
Unidos ou em outros países. O Google adota as cláusulas-padrão aprovadas pela Autoridade Nacional de Proteção de Dados
(ANPD) para essas transferências. [conferir: CHECKLIST J-12]

## 6. Por quanto tempo guardamos
- Conta e receitas: enquanto a conta existir. Receita excluída sai do app na hora e da nuvem quando houver internet.
- Ao excluir a conta: apagamos as receitas da nuvem, a conta e os dados do app no seu celular. Outros celulares em
  que a conta estava aberta saem da conta e apagam a cópia local quando se conectarem à internet.
- O que ainda pode ficar por um tempo, fora do nosso controle direto: cópias de segurança do Google, apagadas em até
  180 dias; registros de IP do login, por algumas semanas; [SE Gemini gratuito: o conteúdo já enviado ao assistente
  com IA, que segue as regras do Google].
- Pedidos de direitos: guardamos só a data, o e-mail, o pedido e o que foi feito, por até 5 anos, para comprovar o
  atendimento.
- Desinstalar o app apaga os dados que ficam só no celular, mas **não** apaga a conta: para isso, use "Excluir conta".

## 7. Seus direitos e como pedir
Você pode pedir, sem custo: confirmação de que tratamos seus dados, acesso, correção, cópia (portabilidade),
anonimização, bloqueio ou eliminação de dados desnecessários, informação sobre com quem compartilhamos, informação
sobre a possibilidade de não consentir (LGPD, art. 18). O app não toma decisões automatizadas sobre você.
- **Excluir a conta**: no app, menu > "Excluir conta"; ou pela web, em [URL da página de exclusão].
- **Cópia das suas receitas**: envie um e-mail para [e-mail de contato] **a partir do e-mail da sua conta**. Mandamos um
  arquivo em formato aberto (JSON) e uma versão para leitura. As fotos não entram, porque ficam só no seu celular.
- **Corrigir**: você mesmo edita as receitas no app; para outros pedidos, escreva para [e-mail de contato].
- **Prazo**: respondemos em até 15 dias. Por segurança, só atendemos pedidos vindos do e-mail da conta.
- Se não ficar satisfeito, você pode reclamar à ANPD (www.gov.br/anpd).

## 8. Segurança
Os dados viajam criptografados (HTTPS). Cada conta só acessa as próprias receitas, por regras no servidor. Se houver
um incidente de segurança que possa trazer risco a você, avisaremos você e a ANPD, como manda a lei.

## 9. Idade
[SE decisão J-09 = 18+:] O app é destinado a maiores de 18 anos.
[Caso contrário: texto a definir com o juridico após a análise do ECA Digital.]

## 10. Mudanças
Se esta política mudar, avisaremos no app antes de a mudança valer. A data da última versão fica no topo.
