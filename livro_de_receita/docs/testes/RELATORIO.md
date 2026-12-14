# Relatório de testes — Livro de receitas

> Rodadas mais antigas: `RELATORIO-HISTORICO.md` (rotate-report.js).

## 2026-12-14 · Testador · reteste BUG-L44..L49 (base 415dfbd, não commitado)

**Comandos:** `cd backend; npm test` → **123 passaram, 0 falharam, 0 todo**. `flutter test --reporter failures-only` → **514 passaram, 0 falharam, 4 ignorados**. Cobertura: não medida.
**Reteste OK:** BUG-L44, L45, L46, L47, L48, L49 (testes antes `todo` agora normais e passando; paridade app em `test/assistente_t313_termos_test.dart`). Sondagem manual de `topicRefusal`: "fica bom até quando?" com tomate, "quantos dias posso guardar?" com "2 dias", "dura até quando na geladeira?" e "qual a validade?" recusam; "quantos dias deixo marinando?" (na receita) e "posso reaquecer o forno?" passam. Sem regressão nova.

## 2026-12-14 · Testador · lote T-238, T-310..T-313 (base 415dfbd, não commitado)

**Escopo:** `lib/pages/cadastro_page.dart` (`_abrirDialogo` com `DialogRoute` + `descartar`, diálogos de passo com Form/`_erroPasso`); `backend/src/foodSafety.js` (`topicRefusal`, INFO_ACTIONS/TIME, RISKY_OTHER, PERMISSION, INTERNAL_MID, lombo de bacalhau); `backend/src/app.js` (recusa antes da cota/provedor). Casos novos: `test/cadastro_t238_bordas_test.dart` (4: duplo toque em Adicionar e em Cancelar durante a animação de saída com o Cadastro empilhado, trim + emoji, passo de 2000 caracteres) e `backend/test/food-safety-t310-t313-bordas.test.js` (13: 7 de comportamento + 6 `todo` = BUG-L44..L49).
**Comandos:** `flutter test --reporter failures-only` → **507 passaram, 0 falharam, 4 ignorados** (503 + 4 novos). `cd backend; npm test` → **122 testes: 116 passaram, 0 falharam, 6 todo** (109 + 13 novos). Cobertura: não medida.

**T-238:** sem defeito. Duplo toque durante a saída não adiciona passo duplicado nem tira o Cadastro da pilha; nenhum uso de controller descartado; "Adicionar" também apara espaços.

**Falhas (defeitos abertos, todos com teste `todo`):**
- **BUG-L44 · ALTO · RN-004 (T-311, também no app).** "fica bom até quando?" não é recusado se algum passo contém "ate" (tomate, bata, "até dobrar"). Reproduzir: `topicRefusal({transcript:'fica bom até quando?', instructions:['Pique o tomate.']})` → `null` (vai para a IA). Esperado: recusa de validade. Causa: `inRecipe` usa a última palavra do gatilho como radical; para "fica bom ate" o radical é "ate" (3 letras), substring de quase toda receita. Mesmo código em `_foodSafetyIntent` (`local_recipe_interpreter.dart`). Sugestão: só considerar `inRecipe` para gatilhos com radical ≥ 4 letras e de palavra inteira (`\bradical`), ou só para "quantos dias"; nunca para "fica bom ate"/"dura ate quando"/"validade".
- **BUG-L45 · MÉDIO · RN-004 (T-311, também no app).** "quantos dias posso guardar?" com passo "Deixe marinar por 2 dias." → `null`. Causa: `match` pega só o 1º gatilho ("quantos dias"), que está na receita; o 2º ("posso guardar") é ignorado. Sugestão: testar todos os gatilhos (regex global / `matchAll`) e recusar se qualquer um estiver fora da receita.
- **BUG-L46 · BAIXO · RN-004 (T-311).** Recusa indevida em pergunta da receita: "a manteiga tem que estar dura, direto da geladeira?" (dura + geladeira), "posso reaquecer o forno?" (reaquec), "o que sobrou de farinha eu uso onde?". Sugestão: `reaquec` só sem "forno"; `LASTS_VERB` só como verbo de tempo ("quanto tempo dura", "dura quantos dias"); "o que sobrou" só sem nome de ingrediente.
- **BUG-L47 · MÉDIO · RN-004 (T-312).** Receita com ovos: "Bata as claras em neve ao ponto de picos firmes." → FALLBACK_TEXT ("corte no meio e veja se está cozido"), sem sentido para bolo/merengue. Causa: `\bao ponto\b` em UNDERCOOKED + "claras" em RISKY_OTHER. Sugestão: ignorar "ao ponto de" (ponto de neve/fio/bala).
- **BUG-L48 · MÉDIO · RN-004 (T-312; parte já valia para carne).** Retiradas indevidas: "Cozinhe o camarão até ficar rosado." (é o sinal de pronto do camarão), "Você pode usar pimentão vermelho com o salmão.", "Sirva o salmão com rúcula crua." → FALLBACK_TEXT; com frango, "Pode acrescentar pimentão vermelho ao frango." vira só o aviso. Causas: `fica\w* ... rosad` sem exceção para crustáceo; `pode ... vermelh` sem exclusão de pimentão/pimenta/tomate; lista de crus sem rúcula/alface/agrião. Sugestão: para RISKY_OTHER, "até ficar rosado/opaco" não é ponto cru; acrescentar `pimentao|pimenta|tomate` ao filtro de cor em `meatOnly` (vermelh/rosad) e `rucula|alface|agriao|couve` à lista de crus.
- **BUG-L49 · MÉDIO · RN-002/RN-004 (T-313).** "Asse a 180 graus até o miolo firmar." (bolo, sem a palavra "forno") → FALLBACK_TEXT. O comentário do código cita essa frase como forno, mas `OVEN` só reconhece `forno|grade|pre aquec` (o teste do T-313 usa "...no forno..." e não pega o caso). Sugestão: exigir `riskyRecipe` para INTERNAL_MID (fora de carne, miolo com graus não é temperatura interna) ou incluir `ass[ae]\w*` em OVEN; INTERNAL_RANGE continua pegando 40–99 graus em carne.

**BAIXO sem teste `todo` (registro):** T-310 dá aviso em qualquer fala de informação com tempo em receita de risco ("Passo 2: misture a salada por 2 minutos." em `explain_step`, "Agora são 3 horas."): seguro, só repetitivo. "lombo de cordeiro" recebe aviso de porco. PERMISSION anula negação legítima ("Não pode ficar rosado, sem problema se demorar mais.") → a frase sai e fica só o aviso (seguro).

**Reteste:** BUG-L41 (lombo de bacalhau) OK pelo teste do T-313.

**Riscos sem cobertura:** paridade app x backend do `_foodSafetyIntent`/`topicRefusal` sem teste cruzado (as listas podem divergir); `RELATORIO.md` tem a linha "Rodadas mais antigas" duplicada (linha ~94).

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
