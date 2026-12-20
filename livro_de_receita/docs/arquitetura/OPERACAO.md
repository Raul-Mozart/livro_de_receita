# Operação · Livro de Receitas
Atualizado: 2026-12-20 (ADR-004). Todo deploy é feito pelo dono, depois de confirmar (nada é publicado automaticamente
sem ele).

## Contas (dono de todas: o dono do projeto)
- Firebase/Google Cloud `livro-de-receitas-97927` (Spark, sem cartão). Google AI Studio (chave do Gemini, em
  `backend/.env`, fora do git). Google Play Console (quando publicar).
- Cloudflare (conta já existente do workspace) + GitHub: projeto Pages e repositório privado `paginas-apps` (nome
  sugerido) da Política de Privacidade (ADR-004). 2FA ligado nas duas e também na conta Google do Firebase e no Gmail de contato (chave de acesso ou app autenticador, não SMS).
- E-mail de contato único dos apps: `mozartlabs.suporte@gmail.com` (criado pelo dono em 2026-12-20).

## Deploy e rollback
- Regras do Firestore: `cd firebase; npm test` e depois `npm run deploy:rules`. Rollback: publicar a versão anterior
  do arquivo (git) ou restaurar no console (Firestore > Regras > histórico).
- Política de Privacidade (ADR-004): editar `docs/juridico/POLITICA-PRIVACIDADE.md` **e** o HTML em `paginas-apps`
  no mesmo dia; `git push` em `main` publica pelo Cloudflare Pages (sem CLI no PC). Conferir numa janela anônima a
  URL e a âncora `#como-excluir-sua-conta`. Rollback: painel Pages > Deployments > versão anterior > Rollback (conferir o nome
  do botão no painel) ou `git revert` + push.
- Firebase Hosting: **não usado** (ADR-001 substituído; Firebase intocável até o TCC).
- Backend da IA: hoje `npm start` em `backend/` no PC + `adb reverse`. Produção: pendente.

## Pedido de exclusão de conta por e-mail (RN-025, ADR-004)
Prazo e prova de identidade: os definidos na Política (juridico). Rotina (testar antes com conta de teste, **nunca** a
conta do TCC):
1. Conferir que o pedido veio do e-mail da conta e confirmar respondendo a esse e-mail (regra final: juridico/analista).
   Só aceitar a confirmação como resposta no mesmo fio, do endereço exato da conta; na dúvida, "Mostrar original" no
   Gmail (SPF/DKIM = PASS). Conferir que o UID apagado no Firestore é o mesmo da conta excluída no Authentication (seg 2026-12-20).
2. Console do Firebase > Authentication: localizar o e-mail e copiar o UID.
3. Firestore > `users/<uid>/receitas`: apagar a coleção inteira (e o documento `users/<uid>`, se existir). Conferir
   que ficou vazia. **Antes** da conta (ordem da RN-025).
4. Authentication: excluir a conta.
5. Responder à pessoa que a exclusão terminou e anotar data, e-mail, pedido e ação (registro de até 5 anos, Política
   item 6) num local privado, fora do git.

## Backup e restauração
- Firestore no Spark: sem backup automático gerenciado confirmado para este plano; pendente (ADR futuro).

## Monitoramento e alertas
- Erros do backend: console do processo (sem dado pessoal, sem token, sem uid em claro).
- Cobrança: ao sair do Spark ou do nível gratuito do Gemini, criar alerta de orçamento antes (não limita o gasto).
- Caixa do e-mail de contato: olhar pelo menos 1 vez por semana (pedidos de exclusão e de cópia têm prazo).

## Domínio e certificados
- Política em `<projeto>.pages.dev` (HTTPS gerenciado pela Cloudflare). Sem domínio próprio; domínio guarda-chuva dos
  apps é opcional e só com o dono (ADR-004 item 5). Se vier, manter o `pages.dev` redirecionando (`_redirects`).
