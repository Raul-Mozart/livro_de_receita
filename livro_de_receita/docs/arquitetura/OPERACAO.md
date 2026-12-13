# Operação · Livro de Receitas
Atualizado: 2026-12-13. Todo deploy é feito pelo dono, depois de confirmar (nada é publicado automaticamente).

## Contas (dono de todas: o dono do projeto)
- Firebase/Google Cloud `livro-de-receitas-97927` (Spark, sem cartão). Google AI Studio (chave do Gemini, em
  `backend/.env`, fora do git). Google Play Console (quando publicar).

## Deploy e rollback
- Regras do Firestore: `cd firebase; npm test` e depois `npm run deploy:rules`. Rollback: publicar a versão anterior
  do arquivo (git) ou restaurar no console (Firestore > Regras > histórico).
- Página web (ADR-001): `npx firebase deploy --only hosting` a partir de `firebase/` (nunca `deploy` sem `--only`).
  Rollback: console > Hosting > histórico de versões > reverter; tirar do ar: `npx firebase hosting:disable`.
- Backend da IA: hoje `npm start` em `backend/` no PC + `adb reverse`. Produção: pendente.

## Backup e restauração
- Firestore no Spark: sem backup automático gerenciado confirmado para este plano; pendente (ADR futuro).

## Monitoramento e alertas
- Erros do backend: console do processo (sem dado pessoal, sem token, sem uid em claro).
- Cobrança: ao sair do Spark ou do nível gratuito do Gemini, criar alerta de orçamento antes (não limita o gasto).

## Domínio e certificados
- Página web em `livro-de-receitas-97927.web.app` (HTTPS gerenciado pelo Firebase). Sem domínio próprio.
