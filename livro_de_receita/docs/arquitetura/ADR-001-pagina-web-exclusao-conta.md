# ADR-001 · Página web de exclusão de conta no Firebase Hosting

- Data: 2026-12-13
- Status: **substituído por ADR-004** (2026-12-20). O dono decidiu que não haverá página web que exclui a conta
  (RN-025, 2026-12-13; T-307, 2026-12-20): a opção A (e o uso do Firebase Hosting) não será implementada; o link da
  Play aponta para a seção da Política de Privacidade hospedada no Cloudflare Pages (ADR-004). Texto abaixo mantido
  como histórico; "O que a Play exige" foi reconferido no ADR-004.
- Requisitos: RN-025 (excluir conta pelo app e pela web), RN-009 (só o dono acessa as receitas), RN-012, RN-026
  (exportação por e-mail), decisão P1 do dono (2026-12-13). Base técnica: ADR-015 do workspace
  (`.harness/memory/architecture-decisions/adr-015-livro-receitas-firebase.md`).

## Contexto
A Google Play exige, para app que cria conta, um caminho de exclusão **no app** e um **link na web** onde a pessoa
pede a exclusão da conta e dos dados sem precisar reinstalar o app. O app usa Firebase Auth (e-mail/senha) e
Firestore no plano Spark, sem Cloud Functions e sem servidor publicado (o backend Node roda no PC do dono só para a IA).
Restrições: custo zero, nada de conta/domínio novo sem o dono, login e configuração do Firebase intocáveis até o TCC.

### O que a Play exige (conferido em 2026-12-13, fonte abaixo)
- Link funcional, que cite o nome do app ou do desenvolvedor como aparece na ficha da loja.
- O caminho de exclusão em destaque na página (se for dentro da Política de Privacidade, com âncora).
- Formas aceitas citadas pela Play: link que inicia a exclusão, e-mail de atendimento ou formulário.
- Sem obrigar a voltar ao app nem a reinstalá-lo. Etapas extras precisam estar descritas.
- Apagar todos os dados declarados na seção Segurança dos dados; dados retidos (segurança, obrigação legal) precisam
  ser informados. Prazo: "razoavelmente rápido", sem número fixo; dizer à pessoa o que esperar.
- O URL vai no formulário "Segurança dos dados" (Play Console > Conteúdo do app).
A Play não diz se a página precisa de login.

## Opções
| Critério | A. Página com login no Firebase Hosting (JS SDK) | B. Página estática + pedido por e-mail | C. Formulário (Google Forms) |
|---|---|---|---|
| Custo | R$ 0 (Spark: 10 GB armazenados, 360 MB/dia de transferência) | R$ 0 (mesmo Hosting) | R$ 0 |
| Atende a Play | Sim (link que inicia a exclusão) | Sim (e-mail é forma aceita) | Sim (formulário é forma aceita) |
| Trabalho do dono por pedido | Nenhum (automático, na hora) | Manual: conferir remetente, apagar no console (Auth + Firestore) | Manual, igual a B |
| Prova de identidade | Senha da conta (reautenticação) | E-mail da conta (fraco: remetente pode ser forjado) | Nenhuma (qualquer um digita um e-mail) |
| Risco LGPD | Baixo (prazo zero) | Médio (esquecer/atrasar pedido) | Médio/alto (identidade, Google Forms como mais um operador) |
| Superfície de ataque | Página pública com login; mesmas regras do Firestore | Mínima | Mínima |
| Lock-in | Firebase (já usado) | Nenhum | Google Forms |
| Manutenção solo | ~150 linhas HTML/JS sem build | Texto | Formulário |

## Decisão
**Opção A com B como reserva na mesma página.** Página estática em `https://livro-de-receitas-97927.web.app/excluir-conta`
(site padrão do Hosting do projeto; conferir no console que existe), HTML + JavaScript puro com o Firebase JS SDK
(Auth + Firestore), sem framework e sem etapa de build:
1. Texto no topo: nome do app como na ficha da Play, o que é apagado, o que não é (fotos e dados que ficam só no
   aparelho: somem ao desinstalar o app ou limpar os dados), que não pode ser desfeito, retenção (juridico).
2. Login com e-mail e senha → confirmação ("Excluir minha conta") → mesma ordem da RN-025: ler todas as receitas
   **do servidor** → apagar em lotes e esperar a confirmação → `user.delete()` → "Sua conta foi excluída.".
   Falha no meio → "Não foi possível concluir a exclusão. Tente de novo." (a conta continua; nova tentativa termina).
3. "Esqueci a senha" (`sendPasswordResetEmail`) e, para quem não consegue entrar, o e-mail de contato da Política de
   Privacidade (pedido manual, prazo definido pelo juridico; dono apaga pelo console).
4. O mesmo site do Hosting pode servir a Política de Privacidade (ex.: `/privacidade`), com âncora para a exclusão.

Detalhes de implementação (para quem codar):
- Pasta própria, ex.: `hosting/` com `excluir-conta/index.html`. **Não usar `web/`** (é a pasta do Flutter web).
- `firebase.json`: acrescentar só a seção `"hosting"` (`public: "hosting"`). Não mexer em `firestore`, `emulators` nem
  `flutter`. Deploy sempre com `npx firebase deploy --only hosting` em `firebase/` (CLI do projeto, como o
  `deploy:rules`; sugerir um script `deploy:hosting`), que não publica as regras. Deploy só com o dono (perguntar).
- SDK: Firebase JS modular **com versão fixa**. Preferir copiar os arquivos do SDK para dentro de `hosting/` (sem
  depender de CDN em tempo de execução); se usar `www.gstatic.com/firebasejs/<versão>/`, liberar esse domínio na CSP.
- Config web: a do app web já registrado no projeto (`lib/firebase_options.dart`, app `...:web:...`). É identificador
  público; a proteção são as regras (`firestore.rules` l. 35 já permite ao dono ler e apagar).
- Cabeçalhos no `firebase.json` (hosting.headers): `Content-Security-Policy` restrita (scripts próprios, conexões a
  `*.googleapis.com` do Auth/Firestore), `X-Frame-Options: DENY` / `frame-ancestors 'none'` (página de exclusão não
  pode ser embutida: clickjacking), `Referrer-Policy: no-referrer`. Revisão do revisor-seguranca.
- Testar com os emuladores (`connectAuthEmulator`/`connectFirestoreEmulator` só com parâmetro explícito de dev) e com
  conta de teste. **Nunca** com a conta usada no TCC.
- Conferir no console (dono): domínios autorizados do Auth incluem `livro-de-receitas-97927.web.app`; a chave de API
  não está restrita só a Android (se estiver, o login web falha).

## Prós e contras
- Prós: custo zero, sem servidor, exclusão imediata (melhor para LGPD), reaproveita regras e dados já testados,
  prova de identidade forte (senha), mesmo domínio serve a Política de Privacidade.
- Contras: mais uma superfície pública com login (força bruta é contida pelo Auth: "muitas tentativas"); dois fluxos de
  exclusão para manter iguais (app e web); depende de `*.web.app` (não é domínio próprio).

## Custo
R$ 0 no Spark. Página de ~100 KB (SDK incluso, estimativa) → milhares de acessos/dia cabem em 360 MB/dia.
Domínio próprio é opcional e fica para outro ADR (exige confirmação e gasto do dono).

## Segurança e LGPD
- Nenhum dado novo coletado; a página só apaga. Nenhum log com e-mail ou uid.
- Firebase (Google) já é operador dos dados (ADR-015); Firestore em `southamerica-east1`. Hosting serve só arquivos
  estáticos (o provedor registra logs de acesso: confirmar com o juridico se precisa constar na Política).
- Retenção: o Firebase Auth pode manter registros técnicos por um período após a exclusão (não confirmado; juridico).

## Como reverter
`firebase hosting:disable` (tira o site do ar) ou reverter para a versão anterior no console (Hosting > histórico de
versões). Se trocar para B, substituir a página pelo texto com o e-mail. Novo ADR substitui este.

## Fontes (consultadas em 2026-12-13)
- Google Play, requisitos de exclusão de conta: https://support.google.com/googleplay/android-developer/answer/13327111
- Firebase, preços e limites do Spark: https://firebase.google.com/pricing
