// Testador 2026-12-23 · bordas de T-389 (RN-025, limpeza parcial de A com B conectada),
// T-390 (RN-013, nome vazio e partes extras no formato com "|") e P18 (RN-005, "o que faço
// agora?" com a receita só aberta). Só testes: nenhum código de produção alterado.
import 'dart:async';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/pages/cadastro_page.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

// Repositório com a lista de fotos controlada pelo teste (o banco local real é do Firestore)
class _RepoComFotos extends ReceitaRepository {
  _RepoComFotos(FakeFirebaseFirestore firestore, String uid, this.fotos) : super(firestore: firestore, uid: uid);
  final List<String> fotos;
  @override
  Future<List<String>> fotosNoAparelho() async => fotos;
}

// Banco local que lança na leitura (o real captura; aqui a defesa é do chamador)
class _RepoQueLanca extends ReceitaRepository {
  _RepoQueLanca(FakeFirebaseFirestore firestore) : super(firestore: firestore, uid: 'a');
  @override
  Future<List<String>> fotosNoAparelho() async => throw StateError('banco terminado');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ───────────────────────────── T-389 ─────────────────────────────
  group('T-389 (RN-025) limpeza parcial de A com B conectada · bordas', () {
    late Directory pasta;
    late FakeFirebaseFirestore firestore;

    setUp(() async {
      pasta = await Directory.systemTemp.createTemp('t389_borda_');
      firestore = FakeFirebaseFirestore();
      ArquivosDaConta.reiniciarExcluidas();
    });
    tearDown(() async {
      ArquivosDaConta.reiniciarExcluidas();
      if (await pasta.exists()) await pasta.delete(recursive: true);
    });

    Future<Directory> app() async => pasta;

    test('foto de A apontando para contas/<uid B>/ não é apagada', () async {
      final fotoB = await File('${pasta.path}/contas/b/fotos/torta.jpg').create(recursive: true);
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'Falsa', imagem: fotoB.path));
      await limparPastaDeContaExcluida(ReceitaRepository(firestore: firestore, uid: 'a'), pastaDoApp: app);
      expect(await fotoB.exists(), isTrue, reason: 'pasta de outra conta nunca (S-05 / SEC-T285-01)');
    });

    test('foto de A com "../" saindo de receitas_images para contas/<uid B>/ não é apagada', () async {
      final fotoB = await File('${pasta.path}/contas/b/fotos/torta.jpg').create(recursive: true);
      final truque = '${pasta.path}/receitas_images/../contas/b/fotos/torta.jpg';
      await limparPastaDeContaExcluida(_RepoComFotos(firestore, 'a', [truque]), pastaDoApp: app);
      expect(await fotoB.exists(), isTrue);
    });

    test('foto de A fora da pasta do app e na raiz do app não é apagada', () async {
      final externo = await Directory.systemTemp.createTemp('t389_fora_');
      addTearDown(() => externo.delete(recursive: true));
      final fora = await File('${externo.path}/x.jpg').create();
      final naRaiz = await File('${pasta.path}/unidades_salvas.json').create();
      final banco = await File('${pasta.path}/receitas_images_falsa/y.jpg').create(recursive: true);
      await limparPastaDeContaExcluida(
        _RepoComFotos(firestore, 'a', [fora.path, naRaiz.path, banco.path]),
        pastaDoApp: app,
      );
      expect(await fora.exists(), isTrue);
      expect(await naRaiz.exists(), isTrue, reason: 'arquivo antigo da raiz pode ser de B');
      expect(await banco.exists(), isTrue, reason: 'prefixo parecido não é a pasta comum');
    });

    test('foto antiga de A em subpasta de receitas_images é apagada; foto citada que não existe não quebra', () async {
      final sub = await File('${pasta.path}/receitas_images/sub/1.jpg').create(recursive: true);
      final rascunho = await File('${pasta.path}/contas/a/rascunho_receita.json').create(recursive: true);
      await limparPastaDeContaExcluida(
        _RepoComFotos(firestore, 'a', ['${pasta.path}/receitas_images/nao_existe.jpg', sub.path]),
        pastaDoApp: app,
      );
      expect(await sub.exists(), isFalse);
      expect(await rascunho.exists(), isFalse, reason: 'falha num arquivo não interrompe os outros');
    });

    test('fotos com espaço, acento e emoji no nome são apagadas', () async {
      final f = await File('${pasta.path}/receitas_images/pudim de leite ção 🍮.jpg').create(recursive: true);
      await limparPastaDeContaExcluida(_RepoComFotos(firestore, 'a', [f.path]), pastaDoApp: app);
      expect(await f.exists(), isFalse);
    });

    test('foto em URL ou asset não é tratada como arquivo', () async {
      final r = ReceitaRepository(firestore: firestore, uid: 'a');
      r.save(receitaExemplo(titulo: 'Web', imagem: 'https://exemplo.invalid/x.jpg'));
      r.save(receitaExemplo(titulo: 'Asset', imagem: 'assets/images/bolo.jpg'));
      expect(await r.fotosNoAparelho(), isEmpty);
      await limparPastaDeContaExcluida(r, pastaDoApp: app);
    });

    test('uid A inválido ("..", "", "a/b"): pasta de B e raiz ficam', () async {
      final deB = await File('${pasta.path}/contas/b/progresso_preparo.json').create(recursive: true);
      final raiz = await File('${pasta.path}/rascunho_receita.json').create(recursive: true);
      for (final uid in ['..', '../contas', 'a/../b', '.']) {
        await ArquivosDaConta.apagarPastaDaConta(uid, pastaDoApp: app);
      }
      expect(await deB.exists(), isTrue);
      expect(await raiz.exists(), isTrue);
      expect(await pasta.exists(), isTrue);
    });

    test('SEC-T389-03: apagarFotosDaConta com uid "" ou ".." não libera a pasta de outra conta', () async {
      final fotoB = await File('${pasta.path}/contas/b/fotos/torta.jpg').create(recursive: true);
      for (final uid in ['', '..']) {
        await apagarFotosDaConta([fotoB.path], uid: uid, pastaDoApp: app);
      }
      // Esperado (S-05): nunca apagar na pasta de outra conta, nem com uid estranho
      expect(await fotoB.exists(), isTrue, reason: 'uid vazio viraria <app>/contas e ".." viraria <app>');
    });

    test('leitura do banco local que LANÇA (fora do try do repositório) ainda apaga a pasta de A', () async {
      final rascunho = await File('${pasta.path}/contas/a/rascunho_receita.json').create(recursive: true);
      // BUG-L85 corrigido (2026-12-23): a leitura falha vira lista vazia e a limpeza segue
      await limparPastaDeContaExcluida(_RepoQueLanca(firestore), pastaDoApp: app);
      expect(await rascunho.exists(), isFalse);
    });

    test('fotosNoAparelho real com uid inválido (doc vazio) devolve lista vazia, sem exceção', () async {
      expect(await ReceitaRepository(firestore: firestore, uid: '').fotosNoAparelho(), isEmpty);
    });

    test('resposta de A duas vezes (em sequência e em paralelo): idempotente, sem exceção', () async {
      final foto = await File('${pasta.path}/receitas_images/1.jpg').create(recursive: true);
      final deB = await File('${pasta.path}/contas/b/fotos/2.jpg').create(recursive: true);
      await File('${pasta.path}/contas/a/fotos/3.jpg').create(recursive: true);
      final repo = _RepoComFotos(firestore, 'a', [foto.path]);
      await Future.wait([
        limparPastaDeContaExcluida(repo, pastaDoApp: app),
        limparPastaDeContaExcluida(repo, pastaDoApp: app),
      ]);
      await limparPastaDeContaExcluida(repo, pastaDoApp: app);
      expect(await foto.exists(), isFalse);
      expect(await Directory('${pasta.path}/contas/a').exists(), isFalse);
      expect(await deB.exists(), isTrue);
    });

    test('depois da limpeza parcial, nada mais é gravado para A; B continua gravando (M-02)', () async {
      final antes = ArquivosDaConta.pastaDoApp;
      ArquivosDaConta.pastaDoApp = app;
      addTearDown(() => ArquivosDaConta.pastaDoApp = antes);
      ReceitaRepository.conectar(ReceitaRepository(firestore: firestore, uid: 'b'));
      addTearDown(ReceitaRepository.desconectar);
      await limparPastaDeContaExcluida(ReceitaRepository(firestore: firestore, uid: 'a'), pastaDoApp: app);
      expect(await ArquivosDaConta.arquivo(arquivoRascunho, uid: 'a'), isNull);
      expect(await ArquivosDaConta.pastaDeFotos(uid: 'a'), isNull);
      expect(await Directory('${pasta.path}/contas/a').exists(), isFalse, reason: 'não recria a pasta de A');
      final deB = await ArquivosDaConta.arquivo(arquivoRascunho);
      expect(deB, isNotNull);
      expect(deB!.path, contains('${Platform.pathSeparator}b${Platform.pathSeparator}'));
    });

    test('SEC-T389-01: foto antiga citada por A e pela conta conectada B fica; só de A sai', () async {
      final comum = await File('${pasta.path}/receitas_images/compartilhada.jpg').create(recursive: true);
      final soA = await File('${pasta.path}/receitas_images/so_a.jpg').create(recursive: true);
      final repoB = ReceitaRepository(firestore: firestore, uid: 'b');
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'A', imagem: comum.path));
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'A2', imagem: soA.path));
      repoB.save(receitaExemplo(titulo: 'B', imagem: comum.path));
      ReceitaRepository.conectar(repoB);
      addTearDown(ReceitaRepository.desconectar);
      await limparPastaDeContaExcluida(ReceitaRepository(firestore: firestore, uid: 'a'), pastaDoApp: app);
      expect(await comum.exists(), isTrue, reason: 'B ainda usa a foto');
      expect(await soA.exists(), isFalse);
    });

    test('SEC-T389-01: caminho de A escrito diferente ("./", "sub/../") ainda bate com a foto em uso por B', () async {
      final comum = await File('${pasta.path}/receitas_images/c.jpg').create(recursive: true);
      final variante = '${pasta.path}/receitas_images/./sub/../c.jpg';
      await limparPastaDeContaExcluida(
        _RepoComFotos(firestore, 'a', [variante]),
        contaConectada: _RepoComFotos(firestore, 'b', [comum.path]),
        pastaDoApp: app,
      );
      expect(await comum.exists(), isTrue);
    });

    test('SEC-T389-01: leitura das fotos de B que falha (lista vazia) não impede apagar a pasta de A', () async {
      final rascunho = await File('${pasta.path}/contas/a/rascunho_receita.json').create(recursive: true);
      await limparPastaDeContaExcluida(
        ReceitaRepository(firestore: firestore, uid: 'a'),
        contaConectada: ReceitaRepository(firestore: firestore, uid: ''),
        pastaDoApp: app,
      );
      expect(await rascunho.exists(), isFalse);
    });

    test('SEC-T389-02: A fica marcada como excluída logo no início (nada recria a pasta)', () async {
      final fim = limparPastaDeContaExcluida(ReceitaRepository(firestore: firestore, uid: 'a'), pastaDoApp: app);
      expect(ArquivosDaConta.estaExcluida('a'), isTrue);
      await fim;
    });
  });

  group('T-389 (RN-025) AuthGate · bordas', () {
    setUp(() => avisoDoLogin.value = null);
    tearDown(() => avisoDoLogin.value = null);

    Widget gate(FakeAuthService auth, List<String> limpezas, Future<void> Function(String uid)? parcial) => MaterialApp(
      home: AuthGate(
        auth: auth,
        onSignedIn: (uid) async {},
        onSignedOut: () {},
        home: const Text('Tela inicial'),
        aoContaExcluida: (uid) async {
          limpezas.add(uid);
          await auth.signOut();
        },
        aoContaExcluidaComOutraConectada: parcial,
      ),
    );

    Future<Completer<EstadoDaConta>> aEntraSaiEBEntra(WidgetTester tester, FakeAuthService auth) async {
      final respostaA = Completer<EstadoDaConta>();
      auth.estadoDaConta = (uid) => uid == 'a' ? respostaA.future : Future.value(EstadoDaConta.ativa);
      auth.emitir('a');
      await tester.pumpAndSettle();
      auth.emitir(null);
      await tester.pumpAndSettle();
      auth.emitir('b');
      await tester.pumpAndSettle();
      return respostaA;
    }

    testWidgets('limpeza parcial que falha (exceção) não derruba B nem mostra aviso', (tester) async {
      final auth = FakeAuthService();
      final limpezas = <String>[];
      var chamadas = 0;
      await tester.pumpWidget(gate(auth, limpezas, (uid) async {
        chamadas++;
        throw const FileSystemException('disco');
      }));
      await tester.pumpAndSettle();
      final respostaA = await aEntraSaiEBEntra(tester, auth);
      respostaA.complete(EstadoDaConta.excluida);
      await tester.pumpAndSettle();
      expect(chamadas, 1);
      expect(limpezas, isEmpty);
      expect(auth.chamadas.where((c) => c == 'signOut'), isEmpty, reason: 'B continua conectada');
      expect(avisoDoLogin.value, isNull);
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('resposta "ativa" de A com B conectada não apaga nada', (tester) async {
      final auth = FakeAuthService();
      final parciais = <String>[];
      await tester.pumpWidget(gate(auth, [], (uid) async => parciais.add(uid)));
      await tester.pumpAndSettle();
      final respostaA = await aEntraSaiEBEntra(tester, auth);
      respostaA.complete(EstadoDaConta.ativa);
      await tester.pumpAndSettle();
      expect(parciais, isEmpty);
    });

    testWidgets('resposta de A com erro (sem internet) e B conectada: nada é apagado', (tester) async {
      final auth = FakeAuthService();
      final parciais = <String>[];
      await tester.pumpWidget(gate(auth, [], (uid) async => parciais.add(uid)));
      await tester.pumpAndSettle();
      final respostaA = await aEntraSaiEBEntra(tester, auth);
      respostaA.completeError(const SocketException('sem rede'));
      await tester.pumpAndSettle();
      expect(parciais, isEmpty);
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('sem o callback parcial (null), B segue sem limpeza nem aviso (comportamento T-372)', (tester) async {
      final auth = FakeAuthService();
      final limpezas = <String>[];
      await tester.pumpWidget(gate(auth, limpezas, null));
      await tester.pumpAndSettle();
      final respostaA = await aEntraSaiEBEntra(tester, auth);
      respostaA.complete(EstadoDaConta.excluida);
      await tester.pumpAndSettle();
      expect(limpezas, isEmpty);
      expect(avisoDoLogin.value, isNull);
    });

    testWidgets('limpeza parcial é de A (não do uid conectado B) e roda uma vez; voltar ao app confere só B', (tester) async {
      final auth = FakeAuthService();
      final parciais = <String>[];
      await tester.pumpWidget(gate(auth, [], (uid) async => parciais.add(uid)));
      await tester.pumpAndSettle();
      final respostaA = await aEntraSaiEBEntra(tester, auth);
      respostaA.complete(EstadoDaConta.excluida);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(parciais, ['a']);
      expect(find.text('Tela inicial'), findsOneWidget);
    });
  });

  // ───────────────────────────── T-390 ─────────────────────────────
  group('T-390 (RN-013) importação "nome | qtd | unidade" · bordas', () {
    const imagePicker = MethodChannel('plugins.flutter.io/image_picker');
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const aviso = 'não foi entendida';

    setUp(() {
      messenger.setMockMethodCallHandler(imagePicker, (call) async => null);
      ReceitaRepository.conectar(RepositorioDeTeste());
    });
    tearDown(() {
      messenger.setMockMethodCallHandler(imagePicker, null);
      messenger.setMockMethodCallHandler(pathProvider, null);
      ReceitaRepository.desconectar();
    });

    Future<void> tocar(WidgetTester tester, Finder alvo) async {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    Future<List<String>> importar(WidgetTester tester, String linhas) async {
      final dir = Directory.systemTemp.createTempSync('imp_t390b_');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } catch (_) {}
      });
      messenger.setMockMethodCallHandler(pathProvider, (call) async => dir.path);
      await tester.binding.setSurfaceSize(const Size(800, 4000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() async {
        await tester.pumpWidget(const MaterialApp(home: Cadastro(categoriaInicial: 2)));
        for (var i = 0; i < 30; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Importar receita').first);
      await tester.enterText(find.widgetWithText(TextField, 'Cole a receita aqui'), 'Receita: Pudim\nIngredientes:\n$linhas');
      await tocar(tester, find.widgetWithText(TextButton, 'Importar'));
      return find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data ?? '')
          .where((t) => t.startsWith('•'))
          .toList();
    }

    final semAviso = <String, List<String>>{
      // marcadores
      '* | 2 | xícara': ['• | 2 | xícara a gosto'],
      '• | 2 | xícara': ['• | 2 | xícara a gosto'],
      '- leite | 2 | xícara | morno': ['• 2 xícara de leite, morno'],
      '* leite | 2 | xícara | morno': ['• 2 xícara de leite, morno'],
      '• leite | 2 | xícara | morno': ['• 2 xícara de leite, morno'],
      '- | |': [],
      '* |': [],
      '•  |  |  |  ': [],
      '|||||': [],
      // a gosto
      '| a gosto': ['• | a gosto a gosto'],
      'sal | A GOSTO': ['• sal a gosto'],
      // extras
      'leite | 2 | xícara | morno | ': ['• 2 xícara de leite, morno'],
      'leite | 2 | xícara | morno | | quente': ['• 2 xícara de leite, morno, quente'],
      'leite | | | morno': ['• leite, morno a gosto'],
      '| | | morno': ['• | | | morno a gosto'],
      // emoji e caracteres especiais
      '🥛 leite | 2 | xícara | 🔥 quente': ['• 2 xícara de 🥛 leite, 🔥 quente'],
      'açúcar "refinado" | 1 | colher | <b>cheia</b>': ['• 1 colher de açúcar "refinado", <b>cheia</b>'],
    };
    semAviso.forEach((linha, esperado) {
      testWidgets('T-390 borda: "$linha" → $esperado, sem aviso', (tester) async {
        final itens = await importar(tester, linha);
        expect(itens, esperado);
        expect(find.textContaining(aviso), findsNothing);
      });
    });

    testWidgets('T-390 borda: ponto de milhar com 4 partes ("farinha | 1.000 | g | peneirada")', (tester) async {
      final itens = await importar(tester, 'farinha | 1.000 | g | peneirada');
      expect(itens, hasLength(1));
      expect(itens.single, contains('farinha, peneirada'));
      expect(itens.single, contains('1000'));
      expect(itens.single, isNot(contains('1.000 g de farinha')), reason: 'não é 1,0');
      expect(find.textContaining(aviso), findsNothing);
    });

    testWidgets('T-390 borda: milhar com vírgula decimal e 5 partes', (tester) async {
      final itens = await importar(tester, 'água | 1.000,5 | ml | fria | filtrada');
      expect(itens.single, contains('água, fria, filtrada'));
      expect(find.textContaining(aviso), findsNothing);
    });

    for (final linha in ['leite | 1,000.5 | ml | frio', 'leite | -1 | g | frio', 'leite | 1/2 | xícara | morno']) {
      testWidgets('T-390 borda: quantidade inválida com 4 partes ("$linha") entra inteira e conta no aviso', (tester) async {
        final itens = await importar(tester, linha);
        expect(itens, ['• $linha a gosto']);
        expect(find.textContaining(aviso), findsOneWidget);
      });
    }

    testWidgets('T-390 borda: nome vazio com quantidade inválida não conta no aviso; mistura conta só a válida', (tester) async {
      final itens = await importar(tester, '| abc | g | x\nleite | abc | g\n| |\novos | 3 | | grandes');
      expect(itens, ['• | abc | g | x a gosto', '• leite | abc | g a gosto', '• 3 ovos, grandes']);
      expect(find.textContaining(aviso), findsOneWidget);
    });

    testWidgets('T-390 borda: nome enorme ao juntar (3000 + 3000 caracteres) não quebra nem trunca', (tester) async {
      final a = 'a' * 3000;
      final b = 'b' * 3000;
      final itens = await importar(tester, '$a | 2 | g | $b');
      expect(itens, hasLength(1));
      expect(itens.single, contains('$a, $b'));
    });

    testWidgets('T-390 borda: 250 linhas só com "|" são ignoradas (não contam no limite de 200)', (tester) async {
      final linhas = [for (var i = 0; i < 250; i++) '| |', 'sal | |'].join('\n');
      final itens = await importar(tester, linhas);
      expect(itens, ['• sal a gosto']);
    });
  });

  // ───────────────────────────── P18 ─────────────────────────────
  group('P18 (RN-005) "o que faço agora?" fora do preparo · bordas', () {
    const passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];

    LocalRecipeInterpreter em({
      String? modo,
      int atual = 0,
      List<bool>? feitos,
      List<bool>? separados,
      List<String> instrucoes = passos,
    }) =>
        LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Bolo',
          ingredients: const ['farinha', 'ovos', 'leite'],
          instructions: instrucoes,
          currentStepIndex: atual,
          mode: modo,
          ingredientChecked: separados ?? [false, false, false],
          instructionChecked: feitos ?? List.filled(instrucoes.length, false),
        ));

    void lePassoSemMudarModo(RecipeAssistantIntent r, int passo, String texto) {
      expect(r.responseText, startsWith('Passo $passo: $texto'));
      expect(r.mode, isNull, reason: 'a tela continua na receita');
      expect(RecipeAssistantService.infoOnlyActions, contains(r.action), reason: 'ação informativa');
    }

    for (final fala in [
      'qual o passo atual?',
      'onde eu parei?',
      'onde parei',
      'em que passo estou?',
      'estou perdida',
      'me lembra o que fazer',
      'O QUE FAÇO AGORA???',
      'o que fazer agora',
    ]) {
      test('receita só aberta, nada concluído: "$fala" → passo 1, sem mudar o modo', () {
        lePassoSemMudarModo(em().interpret(fala), 1, 'Misture tudo.');
      });
    }

    test('receita só aberta, passo 1 concluído e passo 2 guardado: "onde eu parei?" → passo 2', () {
      lePassoSemMudarModo(em(atual: 1, feitos: [true, false, false]).interpret('onde eu parei?'), 2, 'Leve ao forno');
    });

    test('receita só aberta, todos concluídos, passo 3 guardado: lê o passo 3 sem mudar o modo', () {
      lePassoSemMudarModo(em(atual: 2, feitos: [true, true, true]).interpret('o que faço agora?'), 3, 'Sirva quente.');
    });

    test('receita só aberta, índice guardado fora do intervalo (99 e -5) com algo concluído: não quebra', () {
      lePassoSemMudarModo(em(atual: 99, feitos: [true, false, false]).interpret('qual o passo atual?'), 3, 'Sirva quente.');
      lePassoSemMudarModo(em(atual: -5, feitos: [true, false, false]).interpret('qual o passo atual?'), 1, 'Misture tudo.');
    });

    test('receita só aberta e SEM passos: "o que faço agora?" não quebra nem inventa passo', () {
      final r = em(instrucoes: const [], feitos: const []).interpret('o que faço agora?');
      expect(r.responseText, isNot(contains('Passo 1:')));
      expect(r.mode, isNull);
    });

    test('receita só aberta com passo de carne moída: mantém o aviso de cozimento (RN-004)', () {
      final r = em(instrucoes: const ['Refogue a carne moída.', 'Sirva.']).interpret('o que faço agora?');
      lePassoSemMudarModo(r, 1, 'Refogue a carne moída.');
      expect(r.responseText, contains('rosado'));
    });

    test('"o que faço com os ovos?" não é lido como "o que faço agora?"', () {
      final r = em().interpret('o que faço com os ovos?');
      expect(r.responseText, isNot(startsWith('Passo 1: Misture tudo.')));
    });

    for (final fala in ['qual o passo atual?', 'onde eu parei?', 'me perdi']) {
      test('no preparo: "$fala" segue current_step no modo passos, sem mover', () {
        final r = em(modo: RecipeAssistantModes.passos, atual: 1, feitos: [true, false, false]).interpret(fala);
        expect(r.action, 'current_step');
        expect(r.stepIndex, 1);
        expect(r.mode, RecipeAssistantModes.passos);
      });
    }

    test('separando ingredientes: "onde eu parei?" mantém a fala de separar, sem mudar o modo', () {
      final r = em(modo: RecipeAssistantModes.ingredientes, separados: [false, true, false]).interpret('onde eu parei?');
      expect(r.responseText, startsWith('Agora é separar os ingredientes. Ainda falta: farinha'));
      expect(r.action, 'current_step');
      expect(r.mode, isNot(RecipeAssistantModes.passos));
    });
  });
}
