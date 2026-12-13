# ADR-003 · Limite da IA por conta: backend verifica o ID token do Firebase com `jose`

- Data: 2026-12-13
- Status: proposto (depende do revisor-seguranca e do juridico antes do código)
- Requisitos: RN-024 alterada por P14 (20/min e 300/24 h **por conta**; cota geral 2.000/dia continua; pedido sem
  login válido é recusado e o app segue no modo local, RN-006), RN-025 (conta pode ser excluída).

## Contexto
Hoje `backend/src/security.js` limita por `req.ip` (pessoas na mesma rede dividem a franquia) e protege a rota com um
token fixo do app (`x-assistant-token`), que fica dentro do APK e não identifica ninguém. O app já tem login Firebase
(e-mail/senha). O backend roda num único processo (PC do dono, `adb reverse`); a hospedagem de produção ainda não foi
decidida (lacuna em `docs/analise-ia-e-nuvem.md` §2.5).

## Opções para verificar o login
| Critério | A. `firebase-admin` `verifyIdToken` | B. `jose` + chaves públicas do Google | C. `node:crypto` sem biblioteca |
|---|---|---|---|
| Dependência | 14.6.0; exige Node ≥ 22; puxa google-auth-library, jsonwebtoken, jwks-rsa, database-compat | 6.3.1; zero dependências; só ESM (Node 24 local carrega com `require`) | Nenhuma |
| Segredo novo | Doc oficial diz que precisa de **conta de serviço** (chave JSON a guardar) | Nenhum (só o ID do projeto, público) | Nenhum |
| Revogação (`checkRevoked`) | Possível (com credencial) | Não | Não |
| Risco de erro de segurança | Baixo | Baixo (biblioteca auditada; claims conferidos por nós, ~40 linhas) | Alto (JWT feito à mão) |
| Lock-in / saída | Firebase | Padrão JWT, troca fácil | — |
| Manutenção solo | Atualizações frequentes, árvore grande | Pequena | Código próprio de criptografia |

## Decisão
**B. `jose` (dependência nova do `backend/`).**
- App: `FirebaseAuth.instance.currentUser!.getIdToken()` (o SDK guarda e renova) → cabeçalho
  `Authorization: Bearer <token>`. Mantém `x-assistant-token` como barreira extra. Sem usuário logado: não chama a IA.
- Backend, nova verificação (ex.: `requireFirebaseUser` em `security.js`):
  - `jwtVerify` com `algorithms: ['RS256']`, `issuer: https://securetoken.google.com/<PROJECT_ID>`,
    `audience: <PROJECT_ID>`, tolerância de relógio pequena (≤ 60 s); conferir também `sub` não vazio (≤ 128) e
    `auth_time` no passado. `uid = sub`.
  - Chaves: certificados X.509 em
    `https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com`, escolhidos pelo `kid`
    (`importX509`), guardados em memória pelo `max-age` do `Cache-Control`. (Existe também um endpoint JWK para
    `createRemoteJWKSet`; não está na página oficial consultada: não confirmado.)
  - `PROJECT_ID` por variável de ambiente (`FIREBASE_PROJECT_ID`, padrão `livro-de-receitas-97927`). Falha de busca de
    chaves → 503 (app vai ao modo local), nunca "aceitar sem verificar".
  - Token inválido/vencido/ausente → **401** `unauthorized`; o app trata como 429/503: modo local (RN-006).
- Ordem na rota `/api/assistant/interpret`: `requireAppToken` → limite por IP folgado **antes** de verificar o token
  (ex.: 60/min; protege a verificação e o parse do corpo) → `requireFirebaseUser` → `express.json({ limit: '256kb' })`
  (ADR-002; sair do `app.use` global) → limite **por uid** (20/min, 300/24 h, janela a partir do 1º pedido) →
  `consumeAiQuota` (2.000/dia, meia-noite UTC).
- Contadores: `Map` em memória com chave `uid` (mesma estrutura atual; limpeza de hora em hora já existe). Vale para
  **um processo só**. Se a hospedagem de produção tiver várias instâncias ou for serverless, os contadores se dividem:
  isso exige ADR novo com armazenamento externo. Reiniciar o servidor zera os contadores (aceito).
- Logs: nunca o token nem o uid em claro; se precisar, os 8 primeiros caracteres de um hash do uid.
- Testes: par de chaves RSA gerado no teste (`generateKeyPair`) e resolvedor de chaves injetável (sem rede): token
  válido, vencido, `aud`/`iss` de outro projeto, `alg` diferente de RS256 (inclusive `none`), sem `sub`, `kid`
  desconhecido, falha ao buscar chaves; limites por uid (duas contas no mesmo IP não se bloqueiam).
- Emulador do Auth: os tokens dele não são assinados (conferir na doc do Local Emulator Suite). Aceitá-los só com
  variável explícita de dev, recusada se `NODE_ENV=production`; decisão final com o revisor-seguranca.
- `package.json`: `engines.node` passa a `>=22.12` (carregar ESM com `require`) ou usar `await import('jose')`.

## Prós e contras
- Prós: atende P14 sem segredo novo e sem custo; dependência pequena; mantém Firebase como única fonte de login.
- Contras: não detecta token revogado (após excluir a conta, o token antigo vale até expirar, ~1 h; o limite por uid
  continua valendo); criar várias contas burla o limite por conta (a cota geral de 2.000/dia segura o custo;
  App Check com Play Integrity fica como opção futura, não avaliada aqui); contadores em memória.

## Custo
R$ 0 (verificação local; busca de certificados poucas vezes por dia).

## Segurança e LGPD
- Superfície nova: o backend passa a receber e validar o ID token (contém uid, e-mail e `email_verified`). Guardar só
  o uid em memória pelo tempo da janela (24 h); não gravar em disco.
- Juridico: o servidor da IA passa a tratar o identificador da conta (finalidade: limite de uso); Política de
  Privacidade e retenção (24 h em memória).
- Pergunta ao analista: exigir e-mail verificado (`email_verified`) para usar a IA? Hoje o app não verifica e-mail.

## Como reverter
Tirar `requireFirebaseUser` da rota e voltar a chave do limite para `req.ip`; remover `jose`. O app pode continuar
mandando o cabeçalho (ignorado).

## Fontes (consultadas em 2026-12-13)
- Firebase, verificar ID tokens: https://firebase.google.com/docs/auth/admin/verify-id-tokens
- npm `jose` 6.3.1 e `firebase-admin` 14.6.0 (`npm view`, 2026-12-13).
