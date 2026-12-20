# Custos · Livro de Receitas
Cotações de 2026-12-13. Câmbio de referência: R$ 5,87/US$ (StoneX, 18/11/2026; cotação do dia não confirmada).
IOF em compra internacional no cartão: 3,5% (Decreto 12.499/2025, segundo imprensa; não conferido em fonte oficial).

| Serviço | Lançamento | ~1 mil ativos | ~10 mil ativos | Fonte |
|---|---|---|---|---|
| Firebase Auth (e-mail/senha) | R$ 0 | R$ 0 | R$ 0 (Spark: 50 mil MAU) | firebase.google.com/pricing |
| Firestore Standard | R$ 0 | R$ 0 provável | não estimado (Spark: 50 mil leituras, 20 mil gravações e 20 mil exclusões/dia, 1 GiB) | idem |
| Cloudflare Pages (Política de Privacidade, ADR-004; cotado 2026-12-20) | R$ 0 | R$ 0 | R$ 0 (estáticos grátis e ilimitados) | developers.cloudflare.com/workers/static-assets/billing-and-limitations |
| Domínio guarda-chuva dos apps (opcional, só com o dono) | R$ 0 sem domínio | ~R$ 40/ano se ativado | idem | ADR-002 do blog (não recotado) |
| Gemini, nível gratuito | R$ 0 | R$ 0 enquanto couber no limite gratuito (números não confirmados) | provavelmente não cabe | aistudio.google.com/docs/pricing |
| Gemini pago, pior caso da cota geral (2.000 chamadas/dia, 3.5 Flash-Lite) | — | típica: ~US$ 2,6/dia ≈ R$ 470/mês c/ IOF; teto do ADR-002: ~US$ 18/dia | — | idem; contas no ADR-002 |
| Hospedagem do backend da IA | PC do dono (R$ 0) | pendente (ADR futuro) | pendente | — |

Notas:
- A cota geral de 2.000 chamadas/dia (RN-024) é o teto de gasto da IA; no nível pago, ligar alerta de cobrança no
  Google Cloud antes (alerta não limita gasto). Spark estourado desliga o serviço até o fim do período, sem cobrar.
- Preços pagos de alguns modelos sobem em 2027-01-01 segundo a página de limites/preços (não detalhado aqui).
