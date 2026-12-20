# Relatório de testes — Livro de receitas

> Rodadas mais antigas: `RELATORIO-HISTORICO.md` (rotate-report.js).

## 2026-12-20 · Testador · Reteste aeeadea (BUG-L69..L71, L73, L74)

**Comandos:** `flutter test test/testador_lote_2026_12_20_baixos_test.dart test/cadastro_importacao_t368_bordas_test.dart` → 46 ok / 1 skip (BUG-L72, aguarda regra) · `cd backend; npm test` → 162/162, 0 skip.
**Evidência do commit (rodada pelo agente principal):** suíte completa 959 ok / 1 skip, `flutter analyze` limpo, backend 162/162.

| Bug | Status |
|---|---|
| BUG-L69 (DOURADO_FISH) | Corrigido, reteste OK (sem skip em `food-safety-dourado-bordas.test.js`) |
| BUG-L70 (DOURADO_FISH bordas) | Corrigido, reteste OK |
| BUG-L71 (`_temperatureAnswer` "sem") | Corrigido, reteste OK |
| BUG-L73 (`_repeatIntent` ingrediente anterior) | Corrigido, reteste OK |
| BUG-L74 ("sal \| a gosto") | Corrigido, reteste OK |
| BUG-L72 | Aberto (skip, aguarda regra) |

## 2026-12-20 · Testador · Lote BAIXOS (T-366, T-368, T-369, T-370, T-372, T-377, T-378, SEC-LB-02/03; T-371 tentado) · base aed26d3 + working tree

**Escopo:** `backend/src/foodSafety.js` (RISKY_OTHER, DOURADO_FISH); `local_recipe_interpreter.dart` (`_temperatureAnswer`, `_repeatIntent`, `_wantsReadOther`); `cadastro_page.dart` (`parseIngredienteLinha`); `quantidade.dart` (`_valorEscrito`, `lerQuantidade`, `erroQuantidade`); `auth_gate.dart` (`_verificarConta`).
**Comandos:** `flutter test --reporter failures-only` (2x) · `flutter test` nos 2 arquivos novos · `cd backend; npm test`.
**Resumo:** Flutter 960 testes: 956 ok, 0 falhas, 4 ignorados (BUG-L71..L74). Backend 162: 157 ok, 0 falhas, 5 ignorados (BUG-L69, BUG-L70). Cobertura não medida.
Testes novos: `test/testador_lote_2026_12_20_baixos_test.dart`, `test/cadastro_importacao_t368_bordas_test.dart`, `backend/test/food-safety-dourado-bordas.test.js`.

- T-377: a suíte inteira rodou 2x nesta rodada (913 e 956 ok); "falha do seletor" de `cadastro_reteste_ce0b74c` não apareceu.
- T-371 (P24 no emulador): **não executado**. O AVD Pixel_8_API_36 não chegou ao adb em ~8 min (máquina carregada); emuladores do Firebase subiram (8080/9099/4400) e foram encerrados. Só havia um aparelho físico conectado (não usado). Falta: emulador Android que inicialize; repetir em máquina livre.
- OK: tucunaré, "douradas cruas", "filé de dourada", cor dourada em frango e rabanada; "manteiga/ovos em temperatura ambiente" nos 3 modos; "ingrediente anterior" com indicador -1, 0, fim e 99; ponto de milhar e "-0/-0,0/-0.000/-00"; 400 dígitos; "leite|2", "leite | 2 |", "leite | -0 | ml", emoji no nome; T-372 coberto pelos testes do desenvolvedor.

### BUG-L69 · MÉDIO · RN-004 / SEC-LB-02 — receita de dourado com título comum não ativa o contexto de peixe
- Teste: `backend/test/food-safety-dourado-bordas.test.js` (3 casos, skip).
- Passos: receita "Dourado na brasa" (ou "Moqueca de dourado", "Dourado ao forno"), ingredientes "1 dourado inteiro", passo "Limpe o peixe"; IA responde "Pode servir o dourado malpassado.".
- Esperado: frase sai (FALLBACK_TEXT). Obtido: fica.
- Causa: `DOURADO_FISH` só casa "filé/posta/lombo de dourado", "dourado assado/grelhado/frito" e "dourado cru"; "dourado na brasa/ao forno/inteiro", "moqueca de dourado" ficam fora.
- Sugestão: `douradoFish` também verdadeiro quando o contexto tem "dourado" e outra palavra de peixe (`peixe`, `RISKY_OTHER` sem a parte do dourado) ou padrões "de dourado", "dourado (na|ao|inteiro|em postas)".

### BUG-L70 · BAIXO · RN-004 / SEC-LB-02 — "dourada assada"/"dourado frito" de batata ou pão viram peixe
- Teste: `backend/test/food-safety-dourado-bordas.test.js` (2 casos, skip).
- Passos: receita "Batatas douradas assadas"; IA: "Sirva a batata dourada com molho vermelho." (ou "Pão dourado frito" + "Sirva o pão dourado com geleia vermelha.").
- Esperado: frase fica. Obtido: troca pelo FALLBACK_TEXT ("Esse detalhe eu não consigo te passar com segurança...").
- Causa: `dourad[ao]s? (assad|grelhad|frit)[ao]s?` casa a cor; com `douradoFish` todo "dourado" da frase vira peixe e o `sirva ... vermelh` do UNDERCOOKED derruba a frase.
- Sugestão: excluir quando "dourado" vem logo depois de batata/pão/frango/legume/rabanada/torrada etc., ou exigir que o contexto não tenha esses alimentos antes do "dourad".

### BUG-L71 · BAIXO · RN-003 / T-366 — "o sal é em temperatura ambiente?" responde a manteiga sem sal
- Teste: `test/testador_lote_2026_12_20_baixos_test.dart` (skip).
- Passos: ingrediente "200 g de manteiga sem sal em temperatura ambiente"; pergunta "o sal é em temperatura ambiente?".
- Esperado: não citar a manteiga. Obtido: "A receita pede 200 gramas de manteiga sem sal em temperatura ambiente.".
- Causa: casa qualquer palavra do ingrediente, inclusive depois de "sem". Sugestão: ignorar palavras precedidas de "sem" (ou casar pelo nome principal do `ParsedIngredient`).

### BUG-L72 · BAIXO · RN-005 / T-378 — "repete o ingrediente do passo anterior" lê o ingrediente anterior da lista
- Teste: `test/testador_lote_2026_12_20_baixos_test.dart` (skip).
- Obtido (modo passos, indicador em ovos): "O ingrediente anterior é açúcar.". Esperado: não tratar como T-378 (o "anterior" qualifica o passo); regra sem caso definido, confirmar com o analista.
- Sugestão: no ramo T-378 exigir "ingrediente anterior/de antes" adjacentes (ou recusar quando houver "passo|etapa").

### BUG-L73 · BAIXO · RN-005 / T-378 — "não entendi o ingrediente anterior" explica o passo anterior
- Teste: `test/testador_lote_2026_12_20_baixos_test.dart` (skip).
- Obtido: `explain_step` "No passo 1: Misture.". Esperado: ler o ingrediente anterior (ou ao menos não falar do passo).
- Causa: `if (_wantsExplanation(u)) return null;` vem antes do ramo T-378. Sugestão: tratar o ramo do ingrediente anterior antes desse retorno.

### BUG-L74 · BAIXO · RN-013 / T-368 — "sal | a gosto" agora conta como quantidade inválida
- Teste: `test/cadastro_importacao_t368_bordas_test.dart` (skip).
- Obtido: item "• sal | a gosto a gosto" e aviso "1 ingrediente ficou "a gosto" porque a quantidade não foi entendida". Antes do T-368 não havia aviso (o nome já ficava errado).
- Esperado: "• sal a gosto", sem aviso (como "sal | |"). Sugestão: `partes[1]` normalizado igual a "a gosto" → quantidade 0 e nome `partes[0]`.

**Observação (sem bug, decisão do analista):** T-372 ignora a limpeza quando outra conta B já entrou; a pasta do aparelho da conta A excluída (rascunho, unidades, progresso, fotos) e o cache dela ficam até... nunca (A não entra mais). RN-025 diz que os dados daquela conta são apagados. Sugestão: no ramo T-372, apagar só a pasta da conta A, sem sair de B nem limpar o Firestore.
**Riscos sem cobertura:** T-371 no Android; "qual era o ingrediente anterior?" e "volta para o ingrediente anterior" listam todos os ingredientes (fora do T-378); frase com duas perguntas ("temperatura do forno? a manteiga é ambiente?") responde só a manteiga; "Pode servir levemente cru por dentro" sem nome do alimento não sai em receita de peixe (já era assim).

## 2026-12-20 · Testador · Reteste T-367 / BUG-L65 (RN-005) · commit 29c0ad2 (base b1e3569)

**Escopo:** `_wantsReadOther` e `_repeatIntent` em `lib/assistant/local_recipe_interpreter.dart`.
**Comandos:** `flutter test --reporter failures-only` · `flutter test test/cadastro_reteste_ce0b74c_test.dart` (isolado, 3x).
**Resumo:** 896 testes: 894 ok, 0 falhas, 2 ignorados (antes 883 ok; +11 em `test/reteste_29c0ad2_t367_test.dart`). Cobertura não medida.

- Achado 1 (modo passos movia o indicador do ingrediente): **corrigido**. "lê/repete/leia ... o próximo ingrediente" em passos e ingredientes: lê o próximo, `ingredientIndex` nulo, passo inalterado.
- Achado 2 ("repete o próximo ingrediente" no modo passos lia o passo): **corrigido**.
- Separando: "lê o próximo, por favor" só lê (OK). Regressões OK: "lê o próximo passo" (P26 lê sem avançar), "qual o próximo ingrediente?" (P25 move para 1), "qual o próximo?" no preparo (P16 avança). Receita sem ingredientes: não quebra, não lê passo, não muda o passo.
- `cadastro_reteste_ce0b74c_test.dart` "falha do seletor": passou na suíte e 3x isolado. Falha anterior não reproduzida; tratar como intermitente sob carga (suspeita: espera por tempo/pump na suíte paralela) e observar.

**Bugs novos:** nenhum. **Riscos sem cobertura:** variações livres ("me fala qual vem depois do açúcar") fora do regex.

## 2026-12-20 · Testador · P24 (RN-025 outro aparelho) + P28 "micro" · commit 4067d33 (base c5073b8)

**Escopo:** `FirebaseAuthService.contaExcluida`, `LimpezaDeContaExcluida`, `apagarFotosDaConta` (extraída de `ExclusaoDeConta`), `ReceitaRepository.fotosNoAparelho`, `AuthGate` (verificação ao entrar e em resumed, SEC-P24-01, espera do onSignedIn, `msgContaExcluidaFora`); P28 regex `micro(?: ?ondas)?` em `local_recipe_interpreter.dart`; regressão da exclusão neste aparelho.
**Comandos:** `flutter test --reporter failures-only` · `flutter test test/exclusao_conta_rn025_bordas_test.dart` (isolado) · `flutter analyze`.
**Resumo:** **882 = 877 passaram, 0 falharam, 5 ignorados** (BUG-L68 novo + 4 skips antigos documentados). Suíte em 37 s. Analyze limpo. Cobertura não medida.
**BUG-L31 (401 receitas) sob carga:** isolado o arquivo inteiro roda em 2 s e na suíte passou; o estouro de 30 s anterior foi carga da máquina, não regressão.

**Casos novos:**
- `test/conta_excluida_p24_bordas_test.dart` (27): `contaExcluida` com FirebaseAuth/User falsos: user-not-found = true; reload ok, network-request-failed, user-disabled, user-token-expired, too-many-requests, internal-error, tempo esgotado, SocketException/StateError = false; SEC-P24-03 uid diferente = false sem chamar reload; sem usuário = false. `fotosNoAparelho` só fotos locais da própria conta (sem assets/web/vazio), conta sem receitas = vazio. Limpeza: conta sem receitas; lista vazia de fotos; signOut que lança; pasta do app que lança (banco ainda apagado); `..` para outra conta/raiz, prefixo `u10` não apagados (S-05); foto sumida do disco; `apagarFotosDaConta` (regressão S-05 da exclusão neste aparelho). AuthGate: resumed 3x durante a limpeza = 1 limpeza; limpeza que lança sai do carregando com aviso; pergunta ao servidor sai antes do fim do onSignedIn e a limpeza espera por ele; troca rápida A (excluída, limpando) → B: só A limpa, carregando até o fim, depois a tela inicial de B; sem `aoContaExcluida` não consulta.
- `test/assistente_p28_micro_bordas_test.dart` (7: 6 passam + 1 skip): "micro"/"Micro"/"MICRO-ONDAS"/"micro ondas" = 1 min 30 s; 1:30+2:00 = "3 minutos e 30 segundos"; 9:30+0:40 = "10 minutos"; "microverdes", "microfone", "microrralador" = 1 h 30 min; "micro" em outro passo não muda "Deixe gelar por 1:30.".

**Bugs:**
- **BUG-L68** (BAIXO, RN-003/P28) — `lib/assistant/local_recipe_interpreter.dart` `_clockTimes` (e `_processes`/nota de carne). Passo "Decore com micro-verdes e deixe gelar por 1:30." → esperado "1 hora e 30 minutos"; obtido "1 minuto e 30 segundos". Causa: `RecipeLanguage.normalize` troca "-" por espaço e `\bmicro\b` casa com "micro" de "micro-verdes" (idem "micro-ralador" etc.). Sugestão: aceitar "micro" sozinho só quando não seguido de hífen + letra no texto original (ex.: testar `\bmicro(?:[- ]?ondas)?\b(?!-\p{L})` no texto em minúsculas antes do normalize), ou excluir "micro <palavra>" exceto "ondas". Teste: `test/assistente_p28_micro_bordas_test.dart` (skip).

**Bugs anteriores:** nenhum reteste pedido nesta rodada.

**Riscos sem cobertura:**
- `ReceitaRepository.apagarBancoLocal` (`terminate` + `clearPersistence`) não roda no Firestore falso: falta teste em aparelho/emulador. Pontos a conferir: repositório de outra conta (troca rápida A→B) ainda segura a instância terminada; `clearPersistence` apaga também gravações **não enviadas de outra conta** do mesmo aparelho (a regra diz "alterações não enviadas daquele aparelho são descartadas", mas não cita outra conta — confirmar com o analista).
- Código real devolvido pelo Firebase Android para conta apagada com token vencido (> 1 h): se vier `user-token-expired` em vez de `user-not-found`, a P24 não dispara. Conferir no emulador do Auth.
- Com B entrando durante a limpeza de A, o anúncio `msgContaExcluidaFora` sai com a tela de B aberta e `avisoDoLogin` fica guardado para o próximo login (cenário raro; só observado no código, sem teste de asserção).

## 2026-12-20 · Testador · bordas do lote da26359 + a5a33ed (base fbdc859) + T-358

**Escopo:** T-357 famílias (`_foodFamilies`, `_unknownFoodAnswer`), P4 `_temperatureAnswer`, T-283 `_repeatIntent`, BUG-L25, MÉDIO 6 (`_importarReceitaTexto`), RN-028 (`_abrirDialogo`), J-04 (`links.dart`, menu da conta), T-322 backend (`RISKY_OTHER`). Testado sobre a árvore de trabalho, que já tinha correções do agente principal ainda não commitadas (dourado/pintado fora da família peixe, "frutos do mar" na fala, texto novo do aviso do MÉDIO 6, `RISKY_OTHER` com "claras" sempre).
**Comandos:** `flutter test --reporter failures-only` · `flutter test --run-skipped` (confere os skips) · `flutter analyze` · `cd backend; npm test`.
**Resumo:** Flutter **838 = 831 passaram, 0 falharam, 7 ignorados** (todos BUG-L63..L67, conferidos com `--run-skipped`: falham como descrito). Rodada 2x seguidas: mesmo resultado. Analyze limpo. Backend **153/153**. Cobertura não medida.
**T-358 (testes instáveis):** `esperarIo` de `test/progresso_preparo_rn023_bordas_test.dart` e `test/recipe_details_progresso_rn023_test.dart` trocou 60×10 ms fixos por espera de condição: a fila do `ProgressoPreparoStore` (`esvaziarFila()`) concluída e sem tarefa nova por 2 voltas (runAsync 2 ms + pump; teto 500 voltas). Esperar a fila dentro do `runAsync` trava (a continuação do I/O roda na zona do relógio falso), por isso a conclusão é lida por `whenComplete` + pump. Os 2 arquivos: **32 s → 8,7 s** (3 execuções iguais); suíte inteira: **63 s → 31 s**.

**Casos novos:**
- `test/testador_lote_2026_12_20_bordas_test.dart` (21: 16 passam + 5 skip): famílias com plural/caixa alta, mariscos no plural, porco (pernil de cordeiro, lombo bovino, "lombos de boi", calabresa), cogumelos/shimeji×champignon, sinônimos no sentido inverso, "dourar/dourado/dourados/pintado" como adjetivo (BUG-L62, já corrigido na árvore); P4 fogo do passo, "quantos graus", "preaquecer"; T-283 "me lê o próximo", "lê a próxima", "leia o seguinte", receita sem passos.
- `test/cadastro_dialogos_p7_p9_p10_test.dart` (+5): MÉDIO 6 "1,5"/"0"/100000 sem aviso; gigante (linha e "|"), 100001, "1e5", emoji = 3 (plural); categoria desconhecida + quantidade numa SnackBar só; BUG-L66 (skip); RN-028 só trocar a unidade pelo chip = alteração, "voltar" na pergunta = continuar, Descartar mantém a lista.
- `test/politica_privacidade_j04_test.dart` (+3): fonte 2x/3x em 320 px (BUG-L67, skip); abridor que lança exceção mostra a SnackBar de copiar.
- `backend/test/testador-t322-bordas.test.js` (3): "claras cruas" sem artigo, "quatro claras", "só clara", "2 claras", gema; adjetivo (calda/cor clara) fica; cação, pescadinhas, vieiras, polvo.

**Bugs:**
- **BUG-L62** (MÉDIO, RN-003) — corrigido na árvore antes do fim da rodada: "dourado/dourados/pintado" (adjetivo) no passo tornava "peixe" presente; "quanto tempo assa o peixe?" no bolo recebia o tempo do bolo. Testes sem skip, passam.
- **BUG-L63** (BAIXO, RN-003) — `lib/assistant/local_recipe_interpreter.dart` `_foodFamilies['porco']`/`_notPorkCut`. Receita "Costelinha bovina", fala "quanto tempo assa o porco?" → esperado "A receita não fala de porco."; obtido "No passo 1: Asse por 60 minutos.". Causa: `_notPorkCut` só cobre lombo/pernil. Sugestão: incluir `costelinhas?` (e bisteca) na regex, com "bovina/de boi/de vaca/de cordeiro".
- **BUG-L64** (BAIXO, RN-003) — `_temperatureAnswer` (P4). Ingrediente "manteiga em temperatura ambiente", no passo 1, "a manteiga é em temperatura ambiente?" → obtido "A receita não informa a temperatura para o passo 1…" (falso: a lista informa). Sugestão: "temperatura ambiente" na fala não entra no P4 (cai no caminho de ingrediente) ou, se algum ingrediente da fala tem "temperatura ambiente", responder com ele.
- **BUG-L65** (BAIXO, RN-005/T-283) — `_wantsReadOther` (linha ~645) exige fim de frase logo após "próximo": "lê o próximo ingrediente" e "lê o próximo, por favor" caem no P25 e **movem** o indicador (ingredientIndex 1). Sugestão: aceitar `( ingrediente| item)?` e cortesia final ("por favor") na regex.
- **BUG-L66** (BAIXO, RN-013/MÉDIO 6) — `lib/pages/cadastro_page.dart` `parseIngredienteLinha`. Linha "leite | 2" (2 partes) entra como nome "leite | 2", a gosto, sem aviso (o contador só olha `partes.length >= 3`). Sugestão: com 2 partes e a 2ª numérica, usar como quantidade sem unidade; senão contar como inválida.
- **BUG-L67** (BAIXO, acessibilidade/WCAG 1.4.4) — `lib/widgets/appbar_customizado.dart` linha ~120. Menu da conta com fonte 2x ou 3x em 320 px: "A RenderFlex overflowed by 137 px" na linha "Excluir conta" (anterior ao lote; o item novo da Política usa `Flexible` e não estoura). Sugestão: `Flexible` no texto de "Sair" e "Excluir conta"; repassar ao designer-ux.

**Bugs anteriores:** BUG-L25 sem skip, passa.
**Riscos sem cobertura:** "1.000 g" na importação vira 1 (ponto aceito como decimal, RN-013; pedir decisão ao analista); "1/2 xícara" sem "|" entra como nome sem aviso (decidido, mas pode surpreender); backend mantém "dourado"/"tucunaré cru" (fora da lista por ser cor/peixe não listado); "voltar" duplo rápido no diálogo não testado em aparelho; link da Política real (URL vazia até publicar) e navegador externo só em teste com abridor falso.

## 2026-12-15 · Testador · reteste BUG-L56..L61 (commit f533588, base 108b7b5)

**Escopo:** `lib/assistant/local_recipe_interpreter.dart` (`_unknownFoodAnswer` com lista `_commonFoods`, saída cedo de `_absentIngredientAnswer` em perguntas de tempo, `_timeMentions` hífen/"até"/faixa invertida, `_formatMinutes`, `_speakHours`), regex de carne moída (app e backend).
**Comando:** `flutter test --reporter failures-only` · `cd backend && npm test`
**Resumo:** Flutter 767 (766 passaram, 0 falharam, 1 ignorado = BUG-L25 antigo, aguarda analista). Backend 147/147. Cobertura não medida.
**Reteste:** BUG-L56, L57, L58, L59, L60, L61 corrigidos (casos de `test/testador_lote_t336_t338_bordas_test.dart` sem skip passam). Faixa invertida (vale a maior) OK. Sem regressão nas bordas de tempo/fogo das suítes anteriores.
**Riscos sem cobertura:** alimento fora de `_commonFoods` vira falso negativo (lado seguro, aceito).
