# Análise: IA e banco na nuvem — Livro de Receitas

Consolidado em 2026-11-03 a partir da conversa de 2026-10-14/16, da análise A-008, do ADR-015
(harness, `.harness/`), do BACKLOG (T-041, T-042) e do código do `backend/`.
Preços e limites: páginas oficiais lidas em **2026-10-14**. Mudam com o tempo: conferir antes de decidir de novo.

---

## 1. Banco na nuvem

### 1.1 Pedido e requisitos
- Toda gravação do app deve alimentar um banco na nuvem.
- O app precisa continuar funcionando **sem internet** (cozinha costuma ter sinal ruim): gravar no aparelho e
  enviar quando a conexão voltar (offline primeiro).
- Custo zero ou perto disso (uso pessoal).

O que muda em qualquer nuvem: login (cada usuário vê só as próprias receitas), IDs gerados no app (o
`AUTOINCREMENT` do SQLite colide entre aparelhos/offline), fotos enviadas como arquivo (o caminho local não
serve em outro aparelho), exclusão em cascata e migração única dos dados já gravados no `receitas.db`.

### 1.2 Opções comparadas

| Opção | Grátis (2026-10-14, fonte oficial) | Offline | Pontos contra |
|---|---|---|---|
| **Firebase** (Firestore + Auth) — Spark | Firestore: 1 GiB armazenado; 50 mil leituras, 20 mil gravações e 20 mil exclusões/dia; 10 GiB de saída/mês. Auth: 50 mil usuários ativos/mês. Sem cartão | **Nativo no SDK**: cache local, fila de gravações persistida, novas tentativas, "última gravação vence", exclusões repassadas | Fotos (Cloud Storage) não existem no Spark. Passou da cota: o serviço para até o fim do mês |
| **Firebase** — Blaze (pago pelo uso) | Mantém as cotas do Spark. Storage grátis só com bucket em us-central1, us-west1 ou us-east1: 5 GB-mês, 100 GB de download/mês, 5 mil envios e 50 mil downloads/mês | Igual ao Spark | Exige cartão. Alerta de orçamento **só avisa, não limita** gasto. Desde 03/02/2026, projeto no Spark perde acesso a bucket (erro 402/403) |
| **Supabase** (Postgres) — Free | 2 projetos; banco de 500 MB; 1 GB de arquivos; 5 GB de saída + 5 GB em cache; 50 mil usuários ativos/mês; 500 mil Edge Functions. Sem backup automático | **Não tem**: o `supabase_flutter` faz HTTP a cada chamada; sem rede dá erro | **Pausa após 1 semana sem uso** (reativa no painel por até 1 ano). Offline exige escrever a sincronização. Pro a partir de US$ 25/mês |
| **Supabase + Brick** (`brick_offline_first_with_supabase`) | Igual ao Supabase | SQLite local + fila de requisições; cobre parte da sincronização | Conflito e exclusão continuam por nossa conta (não documentados). Pausa do Supabase continua |
| **Supabase + PowerSync** | PowerSync Free: 2 GB sincronizados/mês, 500 MB hospedados, 50 clientes simultâneos, 2 instâncias | Sincronização pronta | Mais um serviço externo; a página se contradiz sobre pausa (1 ou 2 semanas sem uso). Pro a partir de US$ 49/mês |
| **AWS** (DynamoDB + Cognito + AppSync + S3) | Crédito de US$ 100 no cadastro + até US$ 100 em atividades. Sempre grátis: DynamoDB 25 GB e 25+25 unidades de leitura/gravação; Cognito 10 mil usuários ativos/mês | AppSync/Amplify (montagem própria) | Plano Free **fecha em 6 meses** ou quando o crédito acaba; conta suspensa, dados apagados após 90 dias sem migrar para pago. Montagem muito maior; exagero para o app |
| **Google Cloud / Azure** (créditos) | GCP: US$ 300 por 90 dias (cartão obrigatório). Azure: US$ 200 por 30 dias (cartão obrigatório) | — | Créditos temporários: não mantêm o app de graça |
| **Manter SQLite + sincronização própria** | — | Tudo escrito à mão | Fila, ordem entre tabelas, `updated_at`, exclusão lógica, conflito, migração de esquema nos dois lados: vira um projeto de sincronização |

O que seria manual no Supabase para funcionar offline (motivo principal do descarte): telas lendo só do SQLite;
fila `sync_queue` na mesma transação; envio com `upsert` por UUID, retry com espera crescente e erro definitivo
sem travar a fila; receita inteira por RPC em transação (chaves estrangeiras); `updated_at` por trigger para
baixar mudanças de outro aparelho; exclusão lógica (`deleted_at`) + limpeza; regra de conflito com horário do
servidor; renovação de sessão vencida na fila; esquema mudando junto no SQLite e no Postgres.
No Firestore, esses itens já vêm no SDK. Fotos são manuais nos dois.

### 1.3 Custos esperados
- **Hoje: R$ 0.** Plano Spark, sem cartão. Uso pessoal (11 receitas em 2026-10) fica muito abaixo das cotas
  diárias; leituras servidas do cache local não contam.
- Detalhe da receita: 4 consultas no SQLite → 1 leitura de documento. Salvar: 1 + n + m inserts → 1 gravação.
- Documento tem limite de 1 MiB; uma receita com 100 ingredientes ocupa poucos KB.
- **Com fotos no Storage (Blaze):** continua R$ 0 dentro da cota grátis do bucket nos EUA. Risco: sem teto de
  gasto (o alerta de orçamento só avisa) → criar alerta baixo (ex.: US$ 1) no primeiro dia.

### 1.4 Decisão (usuário, 2026-10-14)
**Firebase: Firestore + Auth (e-mail e senha) no plano Spark.** Fotos no Cloud Storage só numa 2ª etapa, com Blaze
e bucket em us-central1.

Motivos:
1. Offline pronto no SDK: atende "gravar sempre e subir quando a internet voltar" sem escrever sincronização.
2. Não pausa por falta de uso (o Supabase pausa após 1 semana).
3. Cota grátis permanente, sem cartão (a AWS fecha o Free em 6 meses; GCP/Azure são créditos temporários).
4. Modelo de documento combina com o app: receita com ingredientes e passos dentro de **um** documento
   (`users/{uid}/receitas/{id}`) → gravação atômica e exclusão sem cascata.
5. Menos código e menos serviços para manter.

Descartadas: Supabase (offline exige Brick ou sincronização própria; pausa após 1 semana), AWS (Free fecha em
6 meses; montagem maior), SQLite + sincronização própria (maior esforço).

### 1.5 Como ficou (implementado)
- Etapa 1 (T-039, 2026-10-15) e projeto real `livro-de-receitas-97927` (T-040): Firestore *Standard* em
  `southamerica-east1`, Auth e-mail/senha, regras "só o dono lê/grava" com tipos e tamanhos validados
  (testadas no emulador). Banco local do Firestore sem limite de tamanho (`CACHE_SIZE_UNLIMITED`).
- Gravação na tela **sem await**: offline a Future só termina quando o servidor confirma; o cache local já tem o dado.
- Conferido no emulador: modo avião → cadastrar, fechar à força, reabrir, excluir → rede de volta: nuvem recebeu
  tudo em ~3 s. 11 receitas do app antigo migradas para a conta do dono (T-046); migração removida depois (D-009).
- Detalhes de configuração e comandos: [FIREBASE.md](FIREBASE.md).

### 1.6 Fotos na nuvem (T-041) — pendente, decisão do dono
Hoje o campo `imagem` guarda o **caminho local** da foto. Reinstalar o app ou trocar de celular perde a foto
(as 7 fotos têm cópia em `Livro de receitas/backups/fotos-app-antigo/`).

| Opção | Custo | Prós | Contras |
|---|---|---|---|
| **A. Cloud Storage (recomendada)** | Blaze com cartão; R$ 0 dentro da cota do bucket us-central1 | Serviço próprio para arquivo; foto em qualidade normal; link vale em qualquer aparelho | Cartão cadastrado e gasto sem teto (só alerta); fila de envio e cache próprios (o envio do Firebase não sobrevive ao app fechado) |
| B. Foto reduzida no Firestore | Spark, R$ 0, sem cartão | Sem mudar de plano | Limite de 1 MiB por documento → reduzir para ~100–200 KB e guardar em documento separado da receita; improviso que limita a qualidade |

Diretriz do dono (2026-11-03): todos os apps móveis terão backup na nuvem como o Livro.

### 1.7 Riscos registrados
- Cota Spark estourada desliga o Firestore até o fim do mês → uso pessoal muito abaixo.
- Regra do servidor recusando gravação offline falha em silêncio → regras cobertas por testes antes do deploy.
- `firebase_options.dart` tem chave de API: identifica o projeto, não é segredo; a proteção são as regras.
  App Check (T-042) ainda pendente.
- 1º login exige internet; depois o app abre e grava offline.

---

## 2. IA (assistente de voz)

### 2.1 O que o assistente faz
Na tela de detalhes, entende **fala livre** sobre a receita aberta (ingredientes, quantidades, passos, tempo,
temperatura, andamento) e responde por voz. Implementado em 2026-10-11 (commit `f21a32c`).
Detalhes de uso e configuração: [ASSISTENTE_DE_VOZ.md](ASSISTENTE_DE_VOZ.md).

### 2.2 Arquitetura escolhida e motivo
1. **Interpretador local primeiro** (`lib/assistant/local_recipe_interpreter.dart`), no aparelho e sem internet.
   Resolve as falas comuns na hora e sem custo. Motivo: o app precisa funcionar na cozinha sem rede, e cada
   pergunta que não vai para a IA é latência e custo a menos.
2. **IA só para perguntas abertas** (substituições, técnicas, frases confusas), via **backend Node próprio**
   (`backend/`). Motivo: a chave da IA fica só no servidor, nunca no app.
3. Sem backend, ou com ele fora do ar, o app segue só com o interpretador local.

### 2.3 Provedores suportados
| Provedor | Modelo padrão (`backend/src/config.js`) | Escolha |
|---|---|---|
| Google Gemini | `gemini-3.5-flash-lite` (`GEMINI_MODEL`) | Preferido quando há `GEMINI_API_KEY` (ou `AI_PROVIDER=gemini`); usa esquema de resposta JSON |
| OpenAI | `gpt-4o-mini` (`OPENAI_MODEL`) | Usado se só houver `OPENAI_API_KEY` (ou `AI_PROVIDER=openai`) |

Parâmetros: até 800 tokens de saída, temperatura 0,2 (OpenAI), tempo limite de 7 s por chamada.
O prompt restringe a IA à receita aberta e proíbe inventar quantidades, tempos ou temperaturas.

### 2.4 Controle de custo e abuso (no backend)
- Token do app (`ASSISTANT_APP_TOKEN`): sem ele, `401`. Dificulta uso por terceiros; não substitui login.
- Limite por aparelho/IP: 20 pedidos/min e 300/dia (`429` acima disso).
- **Cota diária de IA: 2.000 chamadas** (`AI_DAILY_LIMIT`): teto de gasto da chave.
- App em `401`/`429`/erro: alguns minutos só no modo local, depois tenta a IA de novo.

### 2.5 Custos da IA — lacuna
**Não há comparação de preço entre Gemini e OpenAI registrada** (nem nas conversas, nem no harness, nem no
commit). Os modelos padrão são das faixas mais baratas de cada provedor, mas o custo por chamada não foi
calculado. Também não foi decidido **onde hospedar o backend** (em produção precisa de HTTPS) nem o custo disso.

Para fechar essa parte: pedir ao **arquiteto-solucoes** a comparação de preço (tokens por pergunta × cota de
2.000/dia), plano grátis de cada provedor, hospedagem do backend com HTTPS, e registrar em ADR. Provedor de IA
processando a fala do usuário também passa pelo **juridico** antes de publicar (LGPD, termos do provedor).

---

## 3. Pendências
| Item | O quê | Quem decide |
|---|---|---|
| T-041 | Fotos na nuvem: Storage (Blaze) ou foto reduzida no Firestore | Dono |
| T-042 | App Check (bloquear uso da API fora do app) | — |
| — | Custo da IA, provedor final e hospedagem do backend com HTTPS (ADR) | Arquiteto + dono |

## 4. Fontes (lidas em 2026-10-14)
- Firebase: [preços](https://firebase.google.com/pricing) · [Spark/Blaze](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans) ·
  [mudanças no Cloud Storage](https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024) ·
  [dados offline](https://firebase.google.com/docs/firestore/manage-data/enable-offline)
- Supabase: [preços](https://supabase.com/pricing) · [pausar e restaurar](https://supabase.com/docs/guides/platform/upgrading) ·
  [offline com Flutter e Brick](https://supabase.com/blog/offline-first-flutter-apps)
- [PowerSync — preços](https://www.powersync.com/pricing)
- AWS: [Free Tier](https://aws.amazon.com/free/) · [FAQ](https://aws.amazon.com/free/free-tier-faqs/) ·
  [DynamoDB](https://aws.amazon.com/dynamodb/pricing/) · [Cognito](https://aws.amazon.com/cognito/pricing/)
- [Google Cloud — Free Trial](https://docs.cloud.google.com/free/docs/free-cloud-features) ·
  [Azure — conta gratuita](https://azure.microsoft.com/en-us/pricing/purchase-options/azure-account)
