# ADR-004 · Política de Privacidade na web (Cloudflare Pages) e exclusão de conta por e-mail

- Data: 2026-12-20
- Status: proposto (aguarda o dono: criar o repositório e o projeto no Cloudflare Pages, e-mail de contato, nome do
  desenvolvedor como na ficha; juridico: texto, prazo e prova de identidade)
- Substitui: a **opção A do ADR-001** (página com login no Firebase Hosting). As opções B e C do ADR-001 ficam
  descartadas também: o pedido por e-mail passa a morar dentro da Política, não numa página própria.
- Requisitos: RN-025 (item "página web", DONO 2026-12-13 e T-307 2026-12-20), RN-026 (cópia por e-mail), RN-009,
  P24 (outro aparelho), CHECKLIST J-02, J-03, J-04, J-05. Estratégia do workspace: ADR-005 do Blog Afiliados
  (`../../../../Blog Afiliados/docs/arquitetura/ADR-005-estrategia-hospedagem-workspace.md`, item 2: páginas de
  privacidade dos apps na Cloudflare; item 5: domínio guarda-chuva só quando o 1º app for à Play).

## Contexto
O dono decidiu (2026-12-13, confirmado em 2026-12-20, T-307) que **não haverá página web que exclui a conta**. O link
web que a Play exige (formulário Segurança dos dados, "URL de exclusão de conta") aponta para a seção **"Como excluir
sua conta"** da Política de Privacidade publicada, com os passos no app e o pedido pelo e-mail de contato único dos
apps (`mozartlabs.suporte@gmail.com`, criado pelo dono em 2026-12-20). A Política também precisa de URL pública para a Play.
Restrições: Firebase intocável até o TCC (nada de Hosting nem mudança no `firebase.json`); custo zero; conta, domínio
ou gasto só com confirmação do dono; nenhum deploy saindo do PC com credencial local (ADR-011 do blog).

## O que a Play exige (conferido em 2026-12-20, fontes no fim)
Política de Privacidade:
- URL ativa, pública, sem bloqueio por país, **não PDF** e não editável pelo visitante.
- Link no campo próprio da Play Console **e** "link ou texto da Política dentro do app".
- Título que a identifique como política de privacidade; nome do app ou da entidade da ficha da loja; contato de
  privacidade; dados tratados; segurança; **retenção e exclusão**.
Link de exclusão de conta (app que cria conta):
- Funcional; cita o **nome do app ou do desenvolvedor como na ficha da Play**.
- Caminho de exclusão em destaque; dentro da Política vale, desde que a seção seja destacada (ex.: **âncora**).
- Formas aceitas: link que inicia a exclusão, **e-mail de atendimento** ou formulário.
- Pedir sem voltar ao app nem reinstalá-lo; etapas extras (ex.: escrever do e-mail da conta) descritas.
- Conta excluída = dados apagados (desativar não vale); o que fica retido (segurança, lei) e por quanto tempo,
  informado. Prazo "razoavelmente rápido", sem número fixo: dizer o que esperar.
- O URL vai em Play Console > Conteúdo do app > Segurança dos dados (exclusão de dados).

## Opções de hospedagem da Política
| Critério | A. Cloudflare Pages (conta existente) + repo GitHub privado | B. Google Sites | C. GitHub Pages | D. Firebase Hosting do projeto |
|---|---|---|---|---|
| Custo | R$ 0 (estático: requisições grátis e ilimitadas) | R$ 0 | R$ 0 | R$ 0 (Spark) |
| Conta nova | não (conta Cloudflare do blog; GitHub existente) | não (conta Google) | não | não |
| Atende à Play (URL pública, HTML, âncora) | sim; âncora em HTML próprio | sim; âncora por título (guia de terceiros, não confirmado em fonte oficial) | sim | sim |
| Restrição | projeto novo no painel (dono) | conteúdo fora do git (sem histórico de versões da Política) | **repositório público** no GitHub Free | **viola "Firebase intocável até o TCC"** |
| Manutenção solo | editar HTML + `git push` (deploy automático, sem CLI no PC) | editar no navegador | igual a A | CLI do Firebase |
| URL | `<projeto>.pages.dev` (nome do projeto, independe do blog) | `sites.google.com/view/<nome>` | `<usuario-github>.github.io/...` | `livro-de-receitas-97927.web.app` |
| Domínio próprio depois | fácil (DNS do workspace já na Cloudflare) | possível | possível | possível |
| Lock-in / saída | baixo (HTML puro; `_redirects` mantém o link antigo) | médio | baixo | baixo |
Descartadas também: página no domínio do blog (marcas e públicos diferentes, ADR-005 do blog item 5, e o pipeline do
blog tem portões próprios, ADR-014); Workers Static Assets (recomendado pela Cloudflare para projeto novo, mas a URL
`*.workers.dev` usa o subdomínio da conta, que pode carregar a marca do blog; vira opção se o subdomínio for neutro).

## Decisão
**A. Política de Privacidade dos apps em HTML estático no Cloudflare Pages (conta Cloudflare já existente), com deploy
automático a partir de um repositório GitHub privado novo só com as páginas; a exclusão de conta pela web é o pedido
por e-mail descrito na seção `#como-excluir-sua-conta` da Política.**
1. Repositório privado `paginas-apps` (nome sugerido) com `public/` (saída), sem build, sem JavaScript, sem fontes ou
   scripts de terceiros, sem analytics. Um caminho por app: `public/livro-de-receitas/privacidade/index.html`.
2. Projeto Pages com nome neutro (sem marca do blog, sem dado pessoal além do que a Política já mostra) →
   - Política: `https://<projeto>.pages.dev/livro-de-receitas/privacidade/`
   - Exclusão (Play): `https://<projeto>.pages.dev/livro-de-receitas/privacidade/#como-excluir-sua-conta`
3. `public/_headers`: `Content-Security-Policy: default-src 'none'; style-src 'self'; img-src 'self'; base-uri 'none';
   form-action 'none'; frame-ancestors 'none'`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`,
   `X-Content-Type-Options: nosniff`, `Permissions-Policy: camera=(), microphone=(), geolocation=(), interest-cohort=()`
   (seg 2026-12-20). CSS só em arquivo externo (sem `style=` inline). HSTS dispensável (`.dev` está no preload).
   Cloudflare Web Analytics desligado; deployments de pré-visualização desligados (Settings > Builds > Preview: None);
   app GitHub da Cloudflare com "Only select repositories" = só o repositório da página.
4. Fonte da verdade do texto: `docs/juridico/POLITICA-PRIVACIDADE.md` (este repo). O HTML é cópia fiel; mudança na
   Política = mudar os dois no mesmo dia e atualizar "Última atualização" (versões antigas ficam no git dos dois repos).
5. Domínio guarda-chuva (ADR-005 do blog, +~R$ 40/ano): **opcional, decisão e gasto do dono**. Se vier depois, o
   `pages.dev` continua no ar redirecionando (`_redirects`), então o link gravado no app não quebra.
6. Reserva: se o dono não quiser dar ao app da Cloudflare no GitHub acesso a mais um repositório, o mesmo projeto pode
   ser criado por "arrastar e soltar" a pasta `public/` no painel (sem Git; esse projeto não vira Git depois).

### Seção "Como excluir sua conta" (conteúdo mínimo; texto final com o juridico)
`<h2 id="como-excluir-sua-conta">Como excluir sua conta do Livro de Receitas</h2>`, logo no topo um link "Como excluir sua conta"
apontando para ela, e:
- nome do app e do desenvolvedor **exatamente como na ficha da Play**;
- **pelo app**: menu da tela inicial > "Excluir conta" > senha > confirmar (precisa de internet);
- **sem o app** (sem reinstalar): e-mail para `mozartlabs.suporte@gmail.com`, do e-mail da conta, assunto sugerido
  "Excluir conta – Livro de Receitas"; o que acontece depois (confirmação de identidade e prazo: juridico/analista);
- **o que é apagado**: conta (e-mail e senha) e todas as receitas na nuvem; pelo app, também os dados no aparelho
  (fotos, rascunho, unidades, progresso). Pedido por e-mail: dados que ficam só no celular saem ao desinstalar ou
  limpar os dados do app (ou quando o app detectar a conta excluída, P24, implementação pendente);
- **o que fica e por quanto tempo** (Política item 6): cópias de segurança do Google até 180 dias; registros de IP do
  login por algumas semanas; registro do pedido (data, e-mail, pedido, ação) até 5 anos;
- não pode ser desfeito; o mesmo e-mail pode criar conta nova, vazia.

## Prós e contras
- Prós: R$ 0; nenhuma conta nova; Firebase intocado; sem servidor, sem login, sem JavaScript (superfície mínima);
  histórico da Política no git; um site para a Política de todos os apps (e-mail de contato único); domínio próprio
  pode vir depois sem quebrar o link do app.
- Contras: exclusão pela web é **manual** (dono apaga no console; risco de atraso/esquecimento: prazo na Política e
  rotina em OPERACAO.md); prova de identidade mais fraca que senha (remetente pode ser forjado: confirmar respondendo
  ao e-mail da conta); duas cópias do texto (Markdown e HTML); mais um painel (Pages) e um repositório.

## Custo
R$ 0/mês. Cloudflare: requisições a arquivos estáticos grátis e ilimitadas; arrastar e soltar até 1.000 arquivos de
até 25 MiB. Domínio guarda-chuva opcional: ~R$ 40/ano (estimativa do ADR-002 do blog, não recotada).

## Segurança e LGPD
- Nenhum dado novo coletado pela página (sem formulário, sem script). A Cloudflare registra IP de quem visita a página
  (logs do provedor): juridico decide se entra na Política (item 4) ou se basta a política da Cloudflare.
- O e-mail de contato passa a receber pedidos de exclusão (e-mail, às vezes nome): provedor do e-mail é operador
  (Política item 4 já prevê).
- Exclusão manual pelo console do Firebase é operação de dados, não mudança de configuração (não fere a restrição do
  TCC). Nunca apagar a conta usada no TCC; ordem igual à RN-025: receitas → conta.
- Dados fora do Brasil: a página é servida pela rede global da Cloudflare, sem dado pessoal no conteúdo.

## Mudanças no app (fora deste ADR, para quem codar)
- **Link para a Política dentro do app** (exigência da Play, J-04): na tela de login/cadastro e no menu. Abrir no
  navegador externo com `url_launcher` (pacote oficial do flutter.dev; dependência nova: versão travada pelo `pubspec.lock` versionado, revisor-seguranca APTO 2026-12-20; feito em `lib/util/links.dart`)
  e URL numa constante única. Alternativa sem dependência: Política como texto dentro do app (duplica o texto: não
  recomendado). Se usar `canLaunchUrl` no Android 11+, declarar `<queries>` para `https` no manifesto (conferir no
  README do pacote na implementação).
- Nenhuma mudança no Firebase, no `firebase.json` nem nas regras.
- P24 (detecção de conta excluída em outro aparelho) passa a cobrir também o pedido por e-mail: prioridade sobe.

## Como reverter
Apagar ou pausar o projeto no Pages (Workers & Pages > projeto > Settings) e trocar o URL na Play Console. Voltar a uma
página com login (ADR-001 A) só por ADR novo, depois do TCC. Trocar de hospedagem: copiar `public/` e manter
`_redirects` no endereço antigo enquanto houver versão do app com o link velho.

## Fontes (consultadas em 2026-12-20)
- Play, exclusão de conta: https://support.google.com/googleplay/android-developer/answer/13327111
- Play, Dados do usuário (Política e exclusão): https://support.google.com/googleplay/android-developer/answer/10144311
- Cloudflare, estáticos grátis e ilimitados: https://developers.cloudflare.com/workers/static-assets/billing-and-limitations/
- Cloudflare Pages, upload direto (limites, URL `<projeto>.pages.dev`, recomendação de Workers):
  https://developers.cloudflare.com/pages/get-started/direct-upload/
- GitHub Pages só em repositório público no GitHub Free: https://docs.github.com/en/pages/getting-started-with-github-pages
- Google Sites, link de título (terceiros, não oficial): https://steegle.com/google-sites/how-to/copy-header-link
