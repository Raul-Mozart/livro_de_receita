# Relatório de testes — Livro de receitas

> Rodadas mais antigas: `RELATORIO-HISTORICO.md` (rotate-report.js).

## 2026-12-14 · Testador · T-224 pós-filtro RN-004 na fala da IA (backend; base 080f6a9, não commitado)

**Escopo:** `backend/src/foodSafety.js` (`applyFoodSafety`) e a chamada em `contract.js` `normalizeModelOutput`. 13 casos novos em `backend/test/food-safety.test.js` (6 de comportamento + 7 `todo` que documentam BUG-L35..L38).
**Comando:** `cd backend; npm test` → **88 testes: 81 passaram, 0 falharam, 7 todo** (75 antigos + 13 novos). Cobertura: não medida (`node --test` sem `--experimental-test-coverage`).

**Falhas (defeitos abertos):**
- **BUG-L35 · ALTO · CORRIGIDO · RN-002/RN-004.** Teste "BUG-L35 ..." (4 casos). Passo legítimo com graus do **forno** e "no centro"/"por dentro"/"no meio" na mesma frase é retirado. Reproduzir: receita "Bolo simples", passo "Asse a 180 graus até que, ao espetar um palito no centro, ele saia limpo.", IA responde `current_step` com o passo. Esperado: passo lido como está. Obtido: só o FALLBACK_TEXT ("...corte no meio e veja se está cozido...", sem sentido para bolo). Idem "Leve ao forno a 200 graus até dourar por fora e ficar cozido por dentro." (frango → só o aviso; passo some), "Coloque a forma no meio do forno a 220 graus." e `read_all_steps` (o passo 2 some sem aviso). Causa: regra (a) testa só `DEGREES && INTERNAL` por frase, sem olhar se a frase é passo da receita nem se o grau é do forno. Sugestão: não retirar frase cujo trecho com graus esteja em algum `req.instructions` (passo lido como está, mesmo critério da regra b); e/ou não retirar quando a frase tem contexto de forno (`forno|pre ?aquec|palito`) e não tem `intern|termometr`.
- **BUG-L36 · MÉDIO · CORRIGIDO · RN-004.** O ordinal "1º"/"2º" casa com `\d\s*[°º]`. Reproduzir: "Como no 1º passo, coloque o recheio no centro da massa." → FALLBACK_TEXT. Sugestão: tratar `º` como grau só se seguido de `C|F|\s*graus|$`/pontuação, e não de palavra (ex.: `\d\s*[°º]\s*(c|f)\b|\d\s*°`), ou exigir `°` (U+00B0) com número ≥ 30.
- **BUG-L37 · ALTO · CORRIGIDO · RN-004 P3.** Temperatura interna em graus sem as palavras de contexto passa. Reproduzir (receita Frango): "O frango está pronto quando atingir 74 graus.", "Dentro da carne deve marcar 74 graus." ("dentro" sem "por"), "Na parte mais grossa deve dar 74°C.", "A temperatura segura do frango é 74 °C." → saem intactos. Esperado: retirados (P3: nunca temperatura interna em graus). Sugestão: retirar frase com graus quando não houver contexto de forno/fogo (`forno|pre ?aquec|airfryer|fogo`) e a receita/fala for de carne; acrescentar `dentro`, `parte mais grossa`, `atingir|chegar a|marcar`, `temperatura (segura|ideal|de seguranca)` ao INTERNAL.
- **BUG-L38 · MÉDIO · CORRIGIDO · RN-004.** Ponto mal cozido em outras palavras passa (receita com carne moída): "Fica ótimo levemente mal cozido.", "Pode tirar com o centro ainda vermelho.", "Deixe rosado no meio para ficar suculento." Hoje o aviso é acrescentado no fim, mas a frase insegura fica. Sugestão: UNDERCOOKED com `mal cozid\w*`, `vermelh\w*`, `ao ponto`, e verbos `deixe|deixar|tire|tirar|sirva` antes de `rosad|cru|vermelh`, excluindo negação (`nao (pode|deve|deixe)`).

**Achados BAIXO (sem teste todo, registrar se o dono quiser):**
- BUG-L39 · BAIXO · CORRIGIDO: frase segura com negação também é retirada ("O frango não pode ficar cru.", "Não precisa lavar o frango cru.") porque UNDERCOOKED não vê negação; o aviso a substitui, então o efeito é seguro, mas a orientação de não lavar some. O próprio COOKING_NOTE casa com UNDERCOOKED ("pode ficar rosado") e é retirado e reacrescentado (resultado igual; frágil).
- BUG-L40 · BAIXO · CORRIGIDO: `DONENESS_CHECK` aceita qualquer "rosad*": "Frite o frango e sirva com molho rosado." fica sem aviso.
- BUG-L41 · BAIXO: "lombo de bacalhau" (peixe) recebe aviso de carne; "bacon" sem aviso (lacuna já aceita na RN-004).
- BUG-L42 · BAIXO · CORRIGIDO: regra (b) compara só o fragmento casado (`under[0]`, ex.: "malpassado") com os passos: se algum passo contém "malpassado", qualquer frase da IA com "malpassado" passa.

**Conferido OK:** temperatura interna com °C/ºC/termômetro/no centro/emoji/";"/sem ponto final sai; forno sozinho fica; P15 (passo malpassado lido + aviso); ovos e peixe sem aviso; "pimenta moída" sem aviso, "carne bovina moída" com aviso; ações de lista sem aviso; aviso uma vez (inclusive reaplicando o filtro); texto de 3.000 caracteres cortado com aviso no fim.

**Riscos sem cobertura:** o aviso acrescentado pode passar do limite de 1.500/6.000 caracteres (só ~90 a mais; o app não foi conferido quanto a limite); `read_all_steps` com vários passos de carne recebe um só aviso no fim (RN-004 fala em "uma vez por leitura de passo"; confirmar com o analista se basta); sem teste de integração HTTP (`server.js`) com a resposta filtrada.

### Reteste 2026-12-14 (npm test: 96/96, 0 todo)
- BUG-L35, L36, L37, L38: CORRIGIDOS (testes antes todo agora passam).
- BUG-L39, L40, L42: CORRIGIDOS (L39: negação preservada; L40: "molho rosado" recebe o aviso; L42: SEC-T224-01).
- BUG-L43 · BAIXO · RN-004 (novo, lado seguro): UNDERCOOKED casa "sirva ... rosado" sem olhar o substantivo: "Frite o frango e sirva com molho rosado." é retirada inteira (só sobra o COOKING_NOTE). Sugestão: excluir `molho|creme|sal|pimenta` antes de rosad, ou exigir sujeito carne/ponto.

## 2026-12-13 (reteste da 7a rodada) · Testador · BUG-L33 e BUG-L34 (8c75664; base 0273b5c)

**Comando:** `flutter test --reporter failures-only` → **494 testes: 490 passaram, 0 falharam, 4 ignorados** (os mesmos de antes). Cobertura: não medida.

**Corrigidos (reteste OK):**
- BUG-L33: `ProgressoPreparoStore` com dono fixado no pedido; troca de conta com gravação na fila não grava em u2. Testes "BUG-L33 ... troca de conta" e P21 passando.
- BUG-L34: aviso fecha ao sair da tela (`_fecharAviso`/`_voltar`/dispose); teste passando.

**Testes ajustados pelo agente principal (conferidos, de acordo):** "P21 logout com gravação na fila" e "P21 tela aberta e sessão encerrada" agora esperam a gravação só na pasta da conta u1 (dona da ação). Coerente com P21: o dado é da própria conta e nunca cai em outra.

**Riscos sem cobertura:** bloqueio de conta excluída em `ArquivosDaConta._excluidas` e espera de `esvaziarFila()` na exclusão (M-02) cobertos só pelos testes do próprio commit; sem teste de concorrência exclusão x gravação em tela aberta. Logs `retrieveLostData` (MissingPlugin/PlatformException) na saída são esperados nos testes de widget.

## 2026-12-13 (7a rodada) · Testador · RN-023 progresso do preparo e P21 arquivos por conta (0273b5c; base 0ef5490)

**Escopo:** bordas de `progresso_preparo.dart`, `arquivos_da_conta.dart` (adoção, `apagarDaConta`) e `recipe_details_page.dart` (`_loadRecipeDetails`, `_guardarProgresso`, `_recomecar`/Desfazer, `_excluirReceita`, recarga após editar). Sem Firebase real (Firestore falso + pasta temporária).

**Comandos e resultado:**
- `flutter analyze test/progresso_preparo_rn023_bordas_test.dart` → No issues found.
- `flutter test --reporter failures-only` → **494 testes: 488 passaram, 2 falharam, 4 ignorados** (ignorados anteriores). As 2 falhas são BUG-L33 e BUG-L34, deixadas ativas para o reteste.
- Cobertura: não medida.

**Testes criados (35; antes: 459 ok, 4 ignorados) em `test/progresso_preparo_rn023_bordas_test.dart`:**
- Store (16): receita sem passos (nunca concluída), sem ingredientes (último passo apaga), sem listas (modo passos guarda; passo atual 1 inválido); passo atual no limite e negativo; modo desconhecido, registro que não é objeto e marcações não booleanas descartados sem aviso de edição; JSON que é lista; impressão (texto movido entre listas, vírgula, emoji); emoji/aspas/quebra de linha/texto de 20 000 caracteres; id com `/../`, aspas e emoji; várias receitas no arquivo; apagar sem registro; `.tmp` antigo e nenhum `.tmp` sobrando; falha de disco não trava a fila; 50 gravações sem await; logout com gravação na fila; troca de conta com gravação na fila (BUG-L33); `apagarDaConta(u1)` mantém u2.
- Adoção P21 (5): duas contas (1a adota tudo, 2a nada), repetida, parcial, uid inválido (não perde os antigos), sem antigos (não cria pasta).
- Tela (11 + 1 BUG): sem passos (sem aviso de concluída, volta ao reabrir), sem ingredientes (concluir apaga), concluir e desmarcar antes de sair volta a guardar, duplo toque, excluir a receita pela tela apaga o progresso dela e mantém o de outra (RN-019), sair com a SnackBar = Recomeçar confirmado, Desfazer visível depois de sair (BUG-L34), edição pela própria tela mudando passo (do zero + aviso) e só o título (mantém, sem "Continuando"), sessão encerrada com a tela aberta (não grava, não quebra).

**Falhas:**
- **BUG-L33 · BAIXO** (P21) · `progresso_preparo_rn023_bordas_test.dart` › "BUG-L33 (BAIXO) P21: troca de conta com gravação na fila grava na conta nova". Passos: conta u1 marca algo (`guardar` entra na fila); antes de a fila rodar, a conta muda para u2 (`ReceitaRepository.conectar`). Esperado: o progresso de u1 não cai na pasta de u2. Obtido: `contas/u2/progresso_preparo.json` criado com o registro de u1. Causa: `_ler`/`_gravar` resolvem a pasta por `ArquivosDaConta.arquivo` (uid lido na hora de rodar, `lib/data/progresso_preparo.dart` linhas 52 e 66), não na hora da ação. Mesmo efeito, com a tela de u1 aberta após troca de conta (AuthGate não fecha as rotas empilhadas), e risco de recriar `contas/<uid>/` depois de `apagarDaConta` se houver gravação pendente (RN-025). Sugestão: capturar `ReceitaRepository.uidConectado` em `guardar/apagar/carregar` (fora da fila) e passar o uid para `_ler/_gravar` (ex.: `ArquivosDaConta.arquivoDe(uid, nome)`); opcional: `apagarDaConta` aguardar a fila do progresso.
- **BUG-L34 · BAIXO** (spec TELA-PROGRESSO-PREPARO seção 3) · mesmo arquivo › "BUG-L34 (BAIXO) Spec 3: depois de sair, o botão Desfazer não pode continuar na tela inicial". Passos: marcar algo, tocar "Recomeçar", voltar. Esperado: sair = Recomeçar confirmado; o Desfazer some. Obtido: a SnackBar "Preparo recomeçado." com Desfazer migra para a tela inicial (ScaffoldMessenger raiz) e fica até 10 s; o toque não faz nada (`if (!mounted) return`, `recipe_details_page.dart` linha 330), botão morto. Sugestão: no `dispose` (ou no voltar) da tela, `ScaffoldMessenger.of(context).hideCurrentSnackBar()` guardando o messenger em `didChangeDependencies`, só quando a SnackBar atual for a do Recomeçar.

**Observações (sem bug):**
- Receita não encontrada (excluída em outro aparelho) com progresso guardado abre com o aviso "A receita foi editada…" (listas vazias mudam a impressão). Texto impreciso, mas o caso é raro e o registro sai; levar ao analista/designer se incomodar.
- Adoção com duas contas: a 2a conta não recebe nada (risco aceito na P21).

**Bugs anteriores (reteste OK):** BUG-L31 e BUG-L32 passam na suíte (testes ativos verdes).

**Riscos sem cobertura:** assistente marcando o último passo por voz (`_applyAssistantIntent` → aviso de concluída) e `_startAssistant` retomando o passo guardado: a tela não liga o assistente nos testes (speech_to_text falso indisponível); a lógica está coberta só por leitura. Corrida real entre gravação pendente e `apagarDaConta` (não determinística). Edição pelo `Cadastro` real (o teste simula o "Salvar" com `pop(true)`).

## 2026-12-13 (6a rodada) · Testador · RN-025 excluir conta (1e63086 + correções commitadas em 0958d13; HEAD 364b38e)

**Escopo:** `exclusao_conta.dart`, `auth_service.dart` (`mensagemErroReautenticacao`, `falhaReautenticacao`, `TipoFalha`), `receita_repository.dart` (`excluirTodasNoServidor`, `ExclusaoIncompleta`), `excluir_conta_page.dart`, `login_page.dart` (aviso), `appbar_customizado.dart`, `main.dart` (`_abrirExcluirConta`). A suíte rodou sobre o código de 0958d13 (limpeza local antes de `deleteAccount`, trava S-05, `ExclusaoIncompleta`, `TipoFalha`/`aposSenha`), que o agente principal commitou durante a rodada. Emuladores do Firebase não usados (Firestore falso + `FakeAuthService`).

**Comandos e resultado:**
- `flutter analyze` → No issues found (com os testes novos).
- `flutter test --reporter failures-only` → **433 testes: 429 passaram, 4 falharam, 4 ignorados** (os 4 ignorados são anteriores). As 4 falhas são os BUG-L31 e BUG-L32, testes deixados ativos para o reteste.
- Cobertura: não medida.

**Testes criados (43; antes da rodada: 390 passando, 4 ignorados):**
- `test/exclusao_conta_rn025_bordas_test.dart` (25): lotes com 0/1/399/400/401/800/801/1203 receitas (lotes ≤ 400, soma exata, outra conta intacta, RN-009); falha no 2º lote → "Não foi possível concluir", `aposSenha`, conta mantida e nova tentativa termina; foto inexistente; caminho de pasta/vazio/inválido com emoji/não-texto; mesma foto em 2 receitas; asset e URL; pasta do app indisponível; S-05 (foto fora da pasta e com `..` não é apagada); arquivos de outro nome intactos; falha no `deleteAccount` + nova tentativa apaga a foto; pendências não enviadas → mensagem de internet e nada apagado; senha com espaços/acentos/emoji e com 5000 caracteres; `INVALID_LOGIN_CREDENTIALS`, código vazio/desconhecido; BUG-L31 (2 testes).
- `test/excluir_conta_page_rn025_bordas_test.dart` (18): duplo toque (mesmo quadro e quadro seguinte) roda 1 vez; "concluído" do teclado não exclui; BUG-L32 (2 testes); erro da senha some ao digitar; sem internet antes da senha = SnackBar, depois da senha = aviso fixo; erro inesperado não prende em "Excluindo…"; sem seta de voltar durante o processo; fonte 200% em 360x640 (inicial, senha errada, carregando, falha, login com aviso) sem overflow; aviso do login some ao digitar e-mail/senha ou tocar "Entrar" e não volta ao apagar o texto nem ao reabrir o login; alternar "Criar conta" sem digitar mantém o aviso; integração `MainApp` real → menu Conta → tela → Cancelar; fluxo completo até o login com "Sua conta foi excluída." e receitas apagadas; senha errada no app real mantém conta e receitas.

**Falhas:**
- **BUG-L31 · MÉDIO** · `exclusao_conta_rn025_bordas_test.dart` › "BUG-L31 lote único aplicado sem resposta (timeout)…" e "BUG-L31 falha no 2º lote…". Passos: conta com receitas com foto tirada no app; o `commit` de um lote é aplicado no servidor mas a resposta não chega (ou um lote seguinte falha); a tela mostra "Não foi possível concluir"; a pessoa toca de novo e a exclusão termina. Esperado (RN-025 passo 4 e exemplo "os 7 arquivos de foto apagados"): todas as fotos apagadas. Obtido: as fotos das receitas que já saíram da nuvem ficam no aparelho (3 de 3 no lote único; 400 de 401 no caso de 2 lotes). Causa: as fotos só são conhecidas pela leitura das receitas; `excluirTodasNoServidor` lança `ExclusaoIncompleta` e descarta a lista `fotos`, e na nova tentativa esses documentos não existem mais. Sugestão: levar as fotos lidas em `ExclusaoIncompleta` (ex.: `ExclusaoIncompleta(causa, fotos)`) e apagá-las em `ExclusaoDeConta` antes de relançar (a pessoa já confirmou a exclusão; receita que sobrar fica com a imagem de reserva), ou ler as fotos de todas as receitas antes do 1º lote e apagá-las se qualquer lote foi enviado.
- **BUG-L32 · MÉDIO** (acessibilidade) · `excluir_conta_page_rn025_bordas_test.dart` › "BUG-L32 senha incorreta depois de 'Excluindo…'…" e "BUG-L32 muitas tentativas…". Passos: digitar senha errada, tocar "Excluir conta"; a confirmação demora o suficiente para a tela desenhar "Excluindo…" (caso real, com rede); servidor recusa. Esperado (TELA-EXCLUIR-CONTA seção 4 e 5): foco volta ao campo de senha. Obtido: campo sem foco. Causa: durante "Excluindo…" o `TextField` está `enabled: false`, o que deixa `canRequestFocus = false` no `FocusNode`; `_senhaFocus.requestFocus()` é chamado logo após o `setState` que reabilita o campo, antes do rebuild, e é ignorado. Os testes antigos não pegaram porque a falha falsa termina antes do 1º quadro. Sugestão: pedir o foco depois do quadro (`WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _senhaFocus.requestFocus(); })`) ou usar `readOnly` em vez de `enabled: false` durante o processo.

**Observações (sem bug):**
- Pasta do app indisponível: com a trava S-05 nenhuma foto é apagada (só a conta); risco BAIXO, `getApplicationDocumentsDirectory` não falha no Android na prática.
- No teste de integração o fluxo real só conclui com `runAsync` (E/S de verdade do `path_provider`); é limitação do FakeAsync, não do app.

**Bugs anteriores:** nenhum dos BUG-L26, L29, L30 foi retestado nesta rodada (fora do escopo).

**Riscos sem cobertura:** `FirebaseAuthService.reauthenticate/deleteAccount` com Firebase de verdade (`requires-recent-login`, `user-mismatch`, `user-token-expired`) e com os emuladores; outro aparelho com a conta aberta (RN-025, P24, implementação pendente); TalkBack real (anúncio de sucesso via `sendAnnouncement`, `liveRegion`); página web de exclusão (pendente); 8.3 x caminho longo no Windows na trava S-05 (irrelevante no Android).

> Rodadas mais antigas: `RELATORIO-HISTORICO.md` (rotate-report.js).

## 2026-12-13 (5a rodada) · Testador · reteste ce0b74c (BUG-L20..L24, A2, M4) — base a9ab196, HEAD final 09c3d44

**Escopo:** `local_recipe_interpreter.dart` (L20 intensidade no `_temperatureAnswer`, L21 passo de forno, L22 aviso duplicado no `_explainStep`, L23 perguntas fora do preparo, L24 `_wantsReadOther`, termos novos do `_cookingNote`), `cadastro_page.dart` (A2, M4, texto do rascunho, SnackBars), `quantidade.dart`, `backend/src/prompt.js` l.10/l.24. Durante a rodada o agente principal commitou 4956349 e 09c3d44 (L27/L28 abaixo, M4 do rascunho recuperado); a suíte final roda sobre 09c3d44 + testes novos.

**Comandos e resultado (final):**
- `flutter analyze` → No issues found.
- `flutter test --reporter failures-only` → **+360, ~8 ignorados, 0 falhas** (eram +302 ~4 em ce0b74c; +58 novos).
- `cd backend; npm test` → **61/61**. Na 1a execução, `contract-rn005.test.js` falhou inteiro (regex do S-04 com U+2028 literal no commit ce0b74c); corrigido pelo agente principal em 09c3d44.
- Cobertura: não medida.

**Testes criados:**
- `test/assistente_reteste_ce0b74c_test.dart`: fogo com "médio/alto/abaixar/diminuo/forte" nos 4 tipos de passo (L20/L21); "qual a temperatura?"; aviso uma vez em carne/frango moído, suíno, asas, microondas, "explica o próximo"/"lê o anterior" (L22); sem aviso em canela/pimenta moída, água fervendo, peixe; "me lê o próximo", "fala pra mim o próximo passo", "leia a próxima etapa" (L24); limites P17 com o texto novo; P25 ("qual o próximo?" separando = próximo ingrediente); L23 com passo concluído.
- `test/cadastro_reteste_ce0b74c_test.dart`: A2 (nome vazio/só espaços → erro, diálogo aberto, foco no nome; Editar Ingrediente idem); M4 (vazio/só espaços + Galeria não grava; nome com emoji grava; recuperado e esvaziado é apagado; mantido pelo voltar não é apagado); corpo do "Continuar o rascunho?" com nome, sem nome e nome não-texto; SnackBar da galeria sem texto da exceção.

**Bugs anteriores corrigidos (reteste OK):** BUG-L20, L21, L22, L23, L24 (testes ativos e passando). BUG-L27 e BUG-L28 (achados nesta rodada) corrigidos em 09c3d44 e com teste ativo.

**Achados:**
- **BUG-L26 · MÉDIO** · `assistente_reteste_ce0b74c_test.dart` grupo BUG-L23 (skip). Separando ingredientes, "qual a próxima etapa?" e "qual o passo seguinte?" → `next_step`, modo vira `passos`. Esperado (RN-005, P16): fora do preparo, pergunta só lê o passo, sem mudar o modo. Causa: o regex novo do `_navigationIntent` exige `qual (e )?(o )?(proximo|proxima) (passo|etapa)`: não aceita o artigo "a" nem "passo seguinte". Sugestão: `qual (e )?(o |a )?((proxim[oa]) (passo|etapa)|(passo|etapa) seguinte)`.
- **BUG-L27 · MÉDIO** (corrigido em 09c3d44) · receita aberta sem modo, "qual o próximo?" ia ao passo 2 e mudava para `passos`, pulando o passo 1.
- **BUG-L28 · BAIXO** (corrigido em 09c3d44) · fora do preparo, "lê o próximo" lia o passo 2. Observação para o analista: separando ingredientes, "lê o próximo"/"fala o anterior" respondem sobre passos ("Você está no primeiro passo...") enquanto "qual o próximo?" é ingrediente (P25); confirmar se é o esperado.
- **BUG-L29 · BAIXO** · skip. "o que vem em seguida?" (fora e dentro do preparo) cai em `general` ("não entendi"). Sugestão: incluir `o que vem (depois|em seguida)` nos dois ramos.
- **BUG-L30 · BAIXO** (anterior a ce0b74c) · `cadastro_reteste_ce0b74c_test.dart` (skip). `_recuperarDeLostData` chama `retrieveLostData()` sem try/catch: `PlatformException` ao abrir o cadastro vira erro não tratado. Sugestão: envolver em try/catch (best-effort, como o rascunho).
- Nota de documentação: REGRAS.md P17 ainda cita "Este é o primeiro passo, não há anterior."; o app usa "Você está no primeiro passo, não tem passo antes dele." (TEXTOS.md). Alinhar o texto da regra.

**Riscos sem cobertura:** paridade do `SYSTEM_PROMPT` l.24 (fora do preparo só lê) só verificável com a IA real; `_cookingNote` tem falsos positivos aceitos ("Sirva a coxa assada fria" recebe aviso); `_ingredienteValido` com foco só verificado no Adicionar; câmera (mesmo caminho da galeria) sem teste próprio.
