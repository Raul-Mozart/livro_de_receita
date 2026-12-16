# Revisão de segurança — RN-027 (lançamento sem IA)

Data: 2026-12-14 · Commit revisado: 4359c5a (base c390a3e) · Revisor: revisor-seguranca · **Veredito: APTO** (sem CRÍTICO/ALTO).

Escopo: diff de `lib/`, `pubspec.yaml`, `.gitignore`, `config/`; resíduos de dotenv/`app.env`/`assets/config`;
histórico git atrás de `.env` e token (limpo: só exemplos com token vazio). Nenhum `.env` real lido.

## Achados

| ID | Sev. | Achado | Situação |
|---|---|---|---|
| M-01 | MÉDIO | Token poderia entrar no APK se o release fosse gerado com `--dart-define-from-file=config/assistente.env`; `resolveAppToken()` não conferia `aiEnabled`. | Corrigido: `resolveAppToken()` devolve vazio sem a IA ligada. Checagem de strings no APK antes da Play (abaixo). |
| M-02 | MÉDIO | APKs gerados antes de 4359c5a com `app.env` local preenchido levaram URL e token. | Dono: trocar `ASSISTANT_APP_TOKEN` quando o backend for publicado (ou já, se algum APK antigo circulou). |
| B-01 | BAIXO | Overrides `@visibleForTesting` (static públicos) ficam no binário; sem entrada externa que os altere. | Aceito. |
| I-01 | INFO | Token fixo do app não autentica usuário. Plano pago precisa de Firebase ID token verificado no backend, App Check, cota por usuário e alerta de cobrança. | Requisito do plano pago (T-333). |
| I-02 | INFO | URL de produção tem de ser HTTPS, cleartext desligado no manifesto. | Requisito do plano pago. |
| I-03 | INFO | Regex do micro-ondas (P28) sem risco prático de ReDoS. | — |

## Checagem antes de cada publicação (passo 8)

Gerar o release **sem** `--dart-define-from-file`, extrair o `libapp.so` do AAB/APK e conferir que
`strings libapp.so | grep -i -E "assistant/interpret|10\.0\.2\.2|x-assistant"` não devolve URL nem token.

## Bem feito

IA desligada por constante de compilação; gratuito volta antes de qualquer HTTP (teste com `client` substituído);
configuração fora dos assets; `config/*.env` no `.gitignore`; histórico limpo; pausa de 5 min após 401/403/429/503.
