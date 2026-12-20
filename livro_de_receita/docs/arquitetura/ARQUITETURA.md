# Arquitetura · Livro de Receitas
Atualizado: 2026-12-13 (arquiteto-solucoes). Decisões anteriores a esta pasta: ADR-015 do workspace
(`../../../../.harness/memory/architecture-decisions/adr-015-livro-receitas-firebase.md`).

## Componentes
```mermaid
flowchart LR
  App[App Flutter Android<br/>cache offline do Firestore] -->|e-mail/senha| Auth[Firebase Auth]
  App -->|users/uid/receitas| FS[(Firestore<br/>southamerica-east1)]
  App -->|HTTPS + ID token + x-assistant-token| BE[backend Node/Express<br/>só a IA]
  BE -->|verifica assinatura| Keys[Chaves públicas securetoken]
  BE -->|chave no servidor| Gemini[Gemini API]
  Pol[Política de Privacidade HTML<br/>Cloudflare Pages, #como-excluir-sua-conta] -.->|pedido por e-mail| Dono[Dono apaga no<br/>console do Firebase]
  App -.->|link externo| Pol
```

## Stack atual
- App: Flutter 3.47, `firebase_core`, `firebase_auth`, `cloud_firestore`; voz `speech_to_text`/`flutter_tts`.
- Backend da IA (`backend/`): Node (v24 no PC do dono), Express 4, dotenv; proposto `jose` 6.3.1 (ADR-003).
- Firebase projeto `livro-de-receitas-97927`, plano Spark; regras em `firebase/firestore.rules`.

## Ambientes
- Dev: emuladores do Firebase (`USE_FIREBASE_EMULATOR=true`) e backend local.
- Produção: projeto Firebase real. Backend da IA **sem hospedagem de produção** (roda no PC do dono via `adb reverse`
  para o TCC); hospedagem com HTTPS pendente (ADR futuro). Homologação: não há.

## Onde ficam os dados
- Receitas: Firestore (`southamerica-east1`) + cache no aparelho. Fotos tiradas no app: só no aparelho.
- Conta: Firebase Auth (Google; região do Auth não confirmada).
- IA: texto da receita e falas vão ao Gemini (Google, fora do Brasil) a cada chamada; nível gratuito pode usar o
  conteúdo para melhorar produtos (juridico).
- Backend: só contadores em memória (uid, 24 h); nada em disco.

## ADRs do projeto
- [ADR-001](ADR-001-pagina-web-exclusao-conta.md) · página web de exclusão de conta no Firebase Hosting (substituído por ADR-004)
- [ADR-002](ADR-002-limite-itens-enviados-ia.md) · IA recebe 200 + 200 itens com orçamento de texto (proposto)
- [ADR-003](ADR-003-limite-ia-por-conta-id-token.md) · limite da IA por conta com verificação do ID token (proposto)
- [ADR-004](ADR-004-politica-privacidade-web-exclusao-por-email.md) · Política na web (Cloudflare Pages) e exclusão
  de conta pela web por e-mail (proposto)
