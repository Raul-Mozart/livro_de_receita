# Relatório de testes — Livro de receitas

## 2026-12-07 · Testador · assistente: sem-info vai para IA, INFO_ONLY e Gemini em paralelo (commits 6fc13f5 e 4ed8d7c + árvore de trabalho)

**Escopo:** `lib/assistant/local_recipe_interpreter.dart` (confiança média 0,6 para "receita não informa tempo/temperatura", abaixo de `backendConfidenceThreshold` 0,75), `backend/src/contract.js` (`INFO_ONLY_ACTIONS`), `backend/src/providers.js` (`callGemini` com hedge, `assertJson`, `thinkingLevel: minimal`, 2ª tentativa sem schema após 400), `backend/src/config.js`, `backend/src/prompt.js`.
Durante a rodada a árvore de trabalho mudou (não commitado): `HEDGE_DELAY_MS` 1500 → 2500, 400 retryable, `guardTimer` limpo em `finish`, cada reserva consome 1 da cota (`consumeAiQuota`). Os testes finais refletem a **árvore de trabalho**; a 1ª execução (32/32) refletia os commits.

**Comandos e resultado:**
- `flutter test --reporter failures-only` → **+35, All tests passed** (inclui `test/assistente_sem_info_vai_para_ia_test.dart`).
- `flutter analyze` → **No issues found**.
- `cd backend; npm test` (script novo `"test": "node --test"`) → **37 testes: 36 passaram, 0 falharam, 1 todo (BUG-AS-03), 0 ignorados** (~12 s; timers reais).
- Cobertura: não medida.

**Testes criados** (sem dependência nova, sem rede, sem chave real; `dotenv` trocado por no-op no `require.cache`, então `backend/.env` não é carregado):
- `backend/test/contract.test.js` (15): as 8 ações INFO_ONLY zeram check/uncheck de ingredientes e passos; ação desconhecida/ausente vira `general` sem marcações; `complete_step`, `uncheck_steps`, `check_ingredients`, `uncheck_ingredients` mantêm; índices inválidos (negativo, fora do limite, não inteiro, string, duplicado) filtrados; não-array vira `[]`.
- `backend/test/providers.test.js` (19; a constante `HEDGE = 2500` do teste deve acompanhar `HEDGE_DELAY_MS`, que não é exportado): principal OK (1 chamada, thinking minimal, schema, chave no header); 503/429/500/404 → reserva na hora vence; principal lento → fb1 após HEDGE vence e o principal é abortado; principal responde antes da reserva → reserva abortada; todos 503 → rejeita rápido; todos lentos → escalonados a cada HEDGE, rejeição em ~PROVIDER_TIMEOUT_MS; JSON inválido, resposta vazia, erro de rede → reserva vence; JSON em bloco de código aceito; 401 e 403 → rejeita sem reservas; 400 → 2ª tentativa sem schema/thinking; 400 duplo → reserva vence; nenhum timer pendente após vencer.
- `backend/test/providers-quota.test.js` (3): reserva consome 1 da cota; cota esgotada → reservas não disparam e rejeita; BUG-AS-03 (todo).

**Achados:**
- **BUG-AS-01 · BAIXO · corrigido na árvore (reteste OK):** nos commits, 400 persistente do principal rejeitava tudo e cancelava as reservas em voo. Árvore atual: 400 é retryable.
- **BUG-AS-02 · BAIXO · corrigido na árvore (reteste OK):** nos commits, o `setTimeout` de garantia não era limpo e ficava vivo ~7 s por chamada. Árvore atual: `guardTimer` limpo.
- **BUG-AS-03 · BAIXO · aberto** (`providers.js`, `startNext` + `consumeAiQuota`): com a cota diária esgotada, se o principal falha (ex.: 503), `startNext` retorna sem disparar reserva e nenhuma condição de rejeição é reavaliada; a chamada só rejeita no `guardTimer` (PROVIDER_TIMEOUT_MS + 100, ~7,1 s em produção). Reproduzir: `providers-quota.test.js`, teste todo BUG-AS-03 (rejeitou em 3114 ms com prazo 3000). Esperado: rejeitar na hora; obtido: espera o prazo inteiro (o app espera 8 s antes do fallback local). Sugestão: `startNext` devolver se disparou; no `catch`, se nada foi disparado e `failed >= started`, `finish(reject, lastError)`. Mesmo efeito quando `remaining < 500`.
- **Risco (não testável offline):** `thinkingLevel` é parâmetro dos Gemini 3; se `gemini-flash-lite-latest` for 2.x e responder 400, toda chamada paga uma ida extra. Conferir nos logs.

**Riscos sem cobertura:** `prompt.js` (referência geral; segurança alimentar para carnes/ovos) depende do modelo real; `app.js`/`security.js` (token, rate limit, rotas), `server.js` (HOST 127.0.0.1) e `callOpenAI` sem testes; integração app → backend com confiança média coberta só pelo teste Dart do interpretador.

## 2026-11-02 · Testador · T-163 infos de `cadastro_page.dart` e CI sem `--no-fatal-infos` (sem commit sobre 03b4867)

- Escopo: `lib/pages/cadastro_page.dart` (catch com comentário; `if (!mounted) return` antes do SnackBar da foto
  recuperada; `DropdownButtonFormField` `value` → `initialValue` + `key: ValueKey(_categoriaId)`); `../.github/workflows/ci.yml`
  (`flutter analyze` sem `--no-fatal-infos`).
- Comandos: `flutter analyze` (como no CI, sem a flag) e `flutter test --reporter failures-only` (suíte inteira).
- Resumo: **32 testes; 31 passaram, 0 falharam, 1 ignorado (BUG-L03)**. Analyze: **No issues found** (os 8 infos
  zeraram; o CI sem a flag passa). Cobertura não medida.
- Teste novo: `test/categoria_dropdown_t163_test.dart` (5). Risco do briefing conferido: categoria carregada por
  código aparece selecionada.
  | Caso | Resultado |
  |---|---|
  | Receita nova: 1ª categoria do catálogo (Bebidas) selecionada | OK |
  | Edição: receita com Salgados → campo mostra Salgados (valor 1) | OK |
  | Edição: trocar para Doces depois de carregada → valor 2 e o form valida | OK |
  | Rascunho com `categoriaId: 2` (arquivo real via `path_provider` simulado) → Doces e o nome do rascunho | OK |
  | Receita com categoria fora do catálogo (99) | ignorado: BUG-L03 |
  Obs. de teste: o carregamento da edição só termina depois do `path_provider` (unidades salvas); sem simular o
  canal e sem `runAsync` o teste vê a categoria padrão. Não é defeito do app.

### Bugs
- **BUG-L03 · BAIXO** (anterior ao T-163, o `value` antigo tinha o mesmo assert) · `cadastro_page.dart:911`. Passos:
  abrir a edição de uma receita cujo `categoriaId` não está em `Categoria.todas` (ex.: 99, dado antigo ou editado no
  Firestore). Esperado: tela abre e pede para escolher a categoria. Obtido: em debug, assert do `DropdownButton`
  ("There should be exactly one item with [DropdownButton]'s value"); em release o campo fica sem item e o salvar
  regrava o id desconhecido. Causa: `_categoriaId` vem da receita sem conferir o catálogo. Sugestão: em
  `_carregarReceitaParaEdicao` e `_recuperarRascunho`, usar o id só se `Categoria.porId(id) != null` (senão `null`,
  e o validador pede a categoria). Teste pronto: tirar o `skip` em `test/categoria_dropdown_t163_test.dart`.
- BUG-L01 e BUG-L02 (BAIXO) seguem abertos.

### Riscos
- A `key` muda a cada escolha da categoria: o campo é recriado (perde o foco). Sem efeito visível no teste; conferir
  com TalkBack que o foco não pula para o topo depois de escolher (designer-ux).

## 2026-11-01 · Testador · auditoria D-009 do agente reserva (sem commit sobre c04dca8)

- Escopo: remoção de `lib/data/migracao_sqlite.dart` (`migrarBancoAntigo`, `repararFotosDoAppAntigo`) e de
  `test/migracao_sqlite_test.dart`; `main.dart` `_conectarUsuarioFirebase` só conecta o `ReceitaRepository`.
- Comandos: `flutter test --reporter failures-only` (suíte inteira), `flutter analyze`.
- Resumo: 27 passaram, 0 falharam, 0 ignorados. Cobertura não medida. Analyze: 8 infos antigos em `cadastro_page.dart`.
- Dependências do código removido: nenhuma referência restante em `lib/` ou `test/` (`migrarBancoAntigo`,
  `repararFotosDoAppAntigo`, `idMigrado`, `receitasDoBancoAntigo`, `package:sqflite`). `path` e `path_provider` seguem em uso
  (`cadastro_page.dart`). A ligação login → repositório continua coberta por `test/auth_test.dart` (injeção de `conectarUsuario`).
- Teste novo: `test/recipe_image_fallback_d009_test.dart` (2): receita que ainda aponta para a foto do app anterior
  (`/data/user/0/com.example.lista_de_compras/...`, que deixou de ser reparada) mostra o ícone de reserva sem exceção;
  caminho nulo ou vazio idem.

### Bugs
- **BUG-L01 · BAIXO** · `pubspec.yaml:12` mantém `sqflite: ^2.0.0+4` sem nenhum uso. Esperado: removido (`flutter pub remove
  sqflite`), menos código nativo no APK e uma licença a menos para o juridico. O reserva não pôde mexer no pubspec.
- **BUG-L02 · BAIXO** · documentação desatualizada cita a migração removida: `CLAUDE.md`, `README.md`, `docs/DATABASE.md`,
  `docs/DIAGRAMAS.md`, `docs/FIREBASE.md` (busca por `migracao_sqlite|migrarBancoAntigo|repararFotos|receitas.db`).

### Riscos
- **RISCO-L03 · MÉDIO** · a D-009 tinha a condição "quando não houver mais aparelho com `receitas.db` a migrar"; não há
  evidência registrada de que a condição foi atendida. Aparelho que ainda tenha o banco antigo (ou fotos em
  `<documentos>/fotos_app_antigo` não reparadas) perde a cópia automática: os dados ficam no aparelho, invisíveis no app,
  e as fotos antigas passam a mostrar o ícone de reserva. Confirmar com o dono antes do commit. Os arquivos antigos
  (`receitas.db`, `fotos_app_antigo/`, marcas `.json`) ficam órfãos no aparelho: avaliar limpeza (juridico/LGPD, BAIXO).
- Sem teste de ponta a ponta do primeiro login com Firebase real (só com fakes).
