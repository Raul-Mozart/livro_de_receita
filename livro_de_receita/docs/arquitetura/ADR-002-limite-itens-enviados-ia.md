# ADR-002 · Assistente recebe até 200 ingredientes e 200 passos, com orçamento total de texto

- Data: 2026-12-13
- Status: proposto (implementação pelo agente principal; analista confirma o caso de borda abaixo)
- Requisitos: RN-012 (até 200 ingredientes e 200 passos no cadastro), RN-024 (limites da IA), RN-006 (modo local
  quando a IA falha), decisão P6 do dono (2026-12-13: subir para 200 se custo e tamanho compensarem; senão o cadastro
  baixa para 60).

## Contexto
`backend/src/contract.js` `sanitizeRequest` corta em 60 itens (ingrediente até 400 caracteres, passo até 2.000);
`backend/src/app.js` aceita corpo JSON de 64 KB. O cadastro aceita 200 + 200 e as regras do Firestore não limitam o
tamanho de cada passo. Receita com mais de 60 passos tem o fim "invisível" para a IA.

## Tamanho e custo por chamada (estimativa)
Hipótese: ~1 token a cada 3 a 4 caracteres em português (não confirmado; medir com `usageMetadata` da resposta do
Gemini). Instruções fixas (`SYSTEM_PROMPT` + esquema) ≈ 1,5 a 2 mil tokens.

| Cenário | Texto da receita | Tokens de entrada (estim.) | Corpo HTTP (estim.) |
|---|---|---|---|
| Receita típica (15 ingredientes, 10 passos) | ~3 mil caracteres | ~3 mil | ~5 KB |
| Teto atual (60 × 400 + 60 × 2.000) | 144 mil | ~40 a 50 mil | ~150 a 300 KB (hoje estoura os 64 KB → 413 → modo local) |
| 200 + 200 sem orçamento (200 × 400 + 200 × 2.000) | 480 mil | ~120 a 160 mil | ~0,5 a 1 MB |
| **200 + 200 com orçamento (decisão)** | **até 64 mil** | **~18 a 23 mil** | **até ~150 KB** |

Preço pago por 1 milhão de tokens (USD, texto, fonte abaixo): 2.5 Flash-Lite US$ 0,10 entrada / 0,40 saída;
3.1 Flash-Lite 0,25 / 1,50; 3.5 Flash-Lite 0,30 / 2,50. O alias `gemini-flash-lite-latest` não aparece na tabela
(qual modelo ele aponta: não confirmado); conta abaixo com o mais caro (3.5), saída de até 800 tokens.
- Típica: ~US$ 0,0013 por chamada. Teto com orçamento: ~US$ 0,009. Sem orçamento: ~US$ 0,05.
- No nível gratuito (chave atual, se for gratuita) o custo é R$ 0, mas há limite de tokens por minuto por projeto
  (número exato não confirmado: ver a página de limites no AI Studio) e o conteúdo **pode ser usado para melhorar os
  produtos do Google** (juridico).
- Latência: entrada maior aumenta o tempo até a resposta; o tempo real com ~20 mil tokens **não foi medido**. O
  `providerTimeoutMs` é 7 s; medir com uma receita de teste grande antes de fechar o número.

## Opções
| Critério | A. 200 + 200 sem orçamento | B. 200 + 200 com orçamento total (corte proporcional) | C. Cadastro baixa para 60 |
|---|---|---|---|
| Fim da receita visível | Sim | Sim (todos os itens vão; itens longos encurtados) | Sim, mas limita o cadastro |
| Pior caso de tokens | ~160 mil (estoura limite gratuito; >7 s provável) | ~23 mil (menor que o teto atual) | ~50 mil |
| Pior caso de custo pago | ~US$ 0,05/chamada | ~US$ 0,009/chamada | ~US$ 0,02/chamada |
| Corpo HTTP | até ~1 MB (DoS mais fácil) | ≤ 256 KB | ≤ 256 KB (hoje 64 KB não basta) |
| Mudança | 2 números | função de orçamento no backend e no app | app + regras do Firestore + deploy de regras + receitas existentes acima de 60 |

## Decisão
**B.** Subir para 200 + 200 e **não** baixar o cadastro.
- Orçamento (constantes no servidor, iguais no app): ingredientes até **16.000** caracteres somados, passos até
  **48.000**. Teto por item continua 400 / 2.000. Se a soma passar do orçamento, cada item é encurtado para
  `orçamento / quantidade` (com "…" no fim), **sem tirar nenhum item da lista**. Ex.: 200 passos de 1.000 caracteres
  → cada um vai com 240.
- Servidor: `sanitizeRequest` aplica 200 itens + orçamento (nunca confiar no app). `express.json` passa de `64kb` para
  **`256kb`**, aplicado só na rota da IA e **depois** da autenticação (ver ADR-003), não mais global.
- App: aplicar o mesmo orçamento antes de enviar (senão receita enorme manda > 256 KB, recebe 413 e cai no modo local).
- Medir em dev (sem logar conteúdo): `usageMetadata.promptTokenCount` e tempo da chamada com uma receita de 200 + 200;
  se passar de ~5 s, reduzir o orçamento ou subir o timeout (novo ADR só se mudar a decisão).

Caso de borda para o analista: em receita muito grande, a IA recebe passos longos **encurtados**; se a pessoa
perguntar o fim de um passo cortado, a IA pode dizer que a receita não informa. O modo local (RN-006) continua lendo o
passo inteiro.

## Prós e contras
- Prós: atende P6 sem mexer no cadastro nem nas regras do Firestore; o pior caso fica **menor** que o de hoje.
- Contras: mais uma regra de corte para manter igual em Dart e Node; texto longo chega resumido à IA.

## Segurança e LGPD
Menos texto arbitrário por chamada que hoje (orçamento); corpo menor que 1 MB reduz abuso. Conteúdo da receita já vai
ao Gemini hoje (sem mudança de operador). Revisão do revisor-seguranca junto com o ADR-003.

## Como reverter
Voltar as constantes (60 itens, 64 KB) em `contract.js`/`app.js` e no app. Sem migração de dados.

## Fontes (consultadas em 2026-12-13)
- Gemini API, preços: https://aistudio.google.com/docs/pricing (redireciona de ai.google.dev/gemini-api/docs/pricing)
- Gemini API, limites: https://ai.google.dev/gemini-api/docs/rate-limits (números por modelo: não confirmados)
