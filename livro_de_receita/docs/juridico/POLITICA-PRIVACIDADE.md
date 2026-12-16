RASCUNHO · 2026-12-14 (versão de lançamento, sem IA na nuvem: RN-027) · base legal consultada em 2026-12-13 e 2026-12-14

> Notas para o dono (apagar antes de publicar): preencher tudo entre [colchetes]; publicar numa URL pública e colocar
> o link na Play Console e dentro do app (tela de login/cadastro e menu). Coerente com `DADOS-PESSOAIS.md` (D1-D8, D12;
> D9-D11 e D13 inativos no lançamento). Se o app passar a coletar outro dado, a Política muda junto **antes** da
> versão que coleta. As partes do assistente com IA (Gemini, relatos, limite de uso no servidor) estão guardadas em
> `POLITICA-PRIVACIDADE-PLANO-PAGO-IA.md` (NÃO VIGENTE) e só entram quando o plano pago existir.
> Trecho [SE ...] depende de decisão aberta (item 9: CHECKLIST J-25). Não substitui revisão de um advogado.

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

**Assistente de voz.** O assistente entende os seus comandos e responde **no próprio celular**: o app não envia a sua
fala nem a receita para os nossos servidores nem para serviços de inteligência artificial.
- O app pede acesso ao **microfone** só para o assistente, e só escuta quando você o liga.
- Quem transforma a sua fala em texto é o **serviço de reconhecimento de voz do seu celular** (em geral, o do Google;
  em alguns aparelhos, o do fabricante). Dependendo do aparelho e das configurações, esse serviço pode processar o
  áudio no próprio celular ou enviá-lo aos servidores do fornecedor dele, que segue a própria política de privacidade
  (no caso do Google: https://policies.google.com/privacy). Você pode ver ou trocar esse serviço nas configurações do
  Android.
- O app recebe só o texto reconhecido, usa na hora para responder e **não grava nem guarda** o áudio nem o texto da
  sua fala.
- As respostas são lidas em voz alta pelo serviço de leitura de texto (voz) do seu celular.

Não usamos anúncios, não usamos ferramentas de análise de uso, não fazemos rastreamento para publicidade e não
vendemos dados.

## 3. Por que podemos usar esses dados (bases legais)
- Conta, receitas e assistente: para prestar o serviço que você pediu ao usar o app (LGPD, art. 7º, V).
- Registro de IP no login: segurança e prevenção de abuso (legítimo interesse, art. 7º, IX).
- Registro dos seus pedidos de direitos: para cumprir a lei e comprovar o atendimento (art. 7º, II).

## 4. Com quem compartilhamos
- **Google (Firebase)**: login e guarda das receitas, como prestador de serviço.
- **[Provedor do seu e-mail de contato]**: só quando você nos escreve para pedir seus direitos.
- Autoridades, só quando a lei ou uma ordem judicial exigir.

O serviço de reconhecimento de voz do seu celular (item 2) não é contratado por nós: ele faz parte do seu aparelho e
segue as regras do fornecedor dele.

## 5. Dados fora do Brasil
O login do Firebase funciona em servidores nos Estados Unidos. As receitas ficam em São Paulo, num serviço do Google
que é global. O Google adota as cláusulas-padrão aprovadas pela Autoridade Nacional de Proteção de Dados (ANPD) para
essas transferências. [conferir: CHECKLIST J-12]

## 6. Por quanto tempo guardamos
- Conta e receitas: enquanto a conta existir. Receita excluída sai do app na hora e da nuvem quando houver internet.
- Ao excluir a conta: apagamos as receitas da nuvem, a conta e os dados do app no seu celular. Outros celulares em
  que a conta estava aberta saem da conta e apagam a cópia local quando se conectarem à internet.
- O que ainda pode ficar por um tempo, fora do nosso controle direto: cópias de segurança do Google, apagadas em até
  180 dias; registros de IP do login, por algumas semanas.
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
[Texto a definir na revisão completa antes da Play, com a análise do ECA Digital e o público-alvo escolhido na Play
Console (CHECKLIST J-25). Sugestão, se o público-alvo for 13+ e o app não for direcionado a crianças: "O app não é
feito para crianças. Se você tem menos de 18 anos, use com o conhecimento dos seus pais ou responsáveis."]

## 10. Mudanças
Se esta política mudar, avisaremos no app antes de a mudança valer. A data da última versão fica no topo.
