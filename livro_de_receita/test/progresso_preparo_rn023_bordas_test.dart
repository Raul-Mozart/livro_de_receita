// RN-023 (P12, P21, P22), RN-019, RN-025 · bordas do progresso do preparo.
// 7a rodada (commit 0273b5c). Complementa progresso_preparo_rn023_test.dart e
// recipe_details_progresso_rn023_test.dart. Spec: docs/design/TELA-PROGRESSO-PREPARO.md.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/progresso_preparo.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/models/passo_preparo.dart';
import 'package:livro_de_receita/models/quantidade.dart';
import 'package:livro_de_receita/models/receita.dart';
import 'package:livro_de_receita/pages/recipe_details_page.dart';

import 'fakes.dart';

void main() {
  late Directory docs;

  File arquivoDe(String uid, String nome) => File('${docs.path}/contas/$uid/$nome');

  ProgressoPreparo prog(List<bool> ing, List<bool> pas, {int atual = 0, String modo = 'passos'}) =>
      ProgressoPreparo(ingredientes: ing, passos: pas, passoAtual: atual, modo: modo);

  group('Store: bordas (RN-023)', () {
    setUp(() {
      docs = Directory.systemTemp.createTempSync('rn023_bordas_');
      ArquivosDaConta.pastaDoApp = () async => docs;
      ProgressoPreparoStore.reiniciarFila();
      ArquivosDaConta.reiniciarExcluidas();
      ReceitaRepository.conectar(RepositorioDeTeste(uid: 'u1'));
    });

    tearDown(() {
      ReceitaRepository.desconectar();
      if (docs.existsSync()) docs.deleteSync(recursive: true);
    });

    test('RN-023 receita sem passos: todos os ingredientes marcados é guardado (nunca concluída)', () async {
      const ing = ['2 ovos', 'sal a gosto'];
      await ProgressoPreparoStore.guardar('r1', ing, const [], prog([true, true], const [], modo: 'ingredientes'));
      final lido = await ProgressoPreparoStore.carregar('r1', ing, const []);
      expect(lido.progresso!.ingredientes, [true, true]);
      expect(lido.progresso!.passos, isEmpty);
      expect(lido.editada, isFalse);
    });

    test('RN-023 receita sem ingredientes: passo parcial guarda; todos os passos apagam', () async {
      const pas = ['Ferver a água', 'Servir'];
      await ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [true, false], atual: 1));
      expect((await ProgressoPreparoStore.carregar('r1', const [], pas)).progresso!.passoAtual, 1);
      await ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [true, true], atual: 1));
      expect((await ProgressoPreparoStore.carregar('r1', const [], pas)).progresso, isNull);
      expect(arquivoDe('u1', arquivoProgresso).existsSync(), isFalse);
    });

    test('RN-023 receita vazia (sem listas): modo passos guarda; passo atual 1 é inválido', () async {
      await ProgressoPreparoStore.guardar('r1', const [], const [], prog(const [], const []));
      expect((await ProgressoPreparoStore.carregar('r1', const [], const [])).progresso!.modo, 'passos');
      final dados = {
        'r2': {
          'impressao': ProgressoPreparoStore.impressao(const [], const []),
          'ingredientes': [],
          'passos': [],
          'passoAtual': 1,
          'modo': 'passos',
        },
      };
      arquivoDe('u1', arquivoProgresso).writeAsStringSync(jsonEncode(dados));
      final lido = await ProgressoPreparoStore.carregar('r2', const [], const []);
      expect(lido.progresso, isNull);
      expect(lido.editada, isFalse);
    });

    test('RN-023 passo atual no limite (último) vale; negativo é descartado', () async {
      const pas = ['a', 'b', 'c'];
      await ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [true, false, false], atual: 2));
      expect((await ProgressoPreparoStore.carregar('r1', const [], pas)).progresso!.passoAtual, 2);
      final dados = jsonDecode(arquivoDe('u1', arquivoProgresso).readAsStringSync()) as Map<String, dynamic>;
      (dados['r1'] as Map)['passoAtual'] = -1;
      arquivoDe('u1', arquivoProgresso).writeAsStringSync(jsonEncode(dados));
      expect((await ProgressoPreparoStore.carregar('r1', const [], pas)).progresso, isNull);
    });

    test('RN-023 modo desconhecido ou registro que não é objeto: descarta sem aviso de edição', () async {
      const pas = ['a', 'b'];
      final dados = {
        'r1': {
          'impressao': ProgressoPreparoStore.impressao(const [], pas),
          'ingredientes': [],
          'passos': [true, false],
          'passoAtual': 0,
          'modo': 'cozinhar',
        },
        'r2': 'lixo',
        'r3': {'impressao': ProgressoPreparoStore.impressao(const [], pas), 'ingredientes': [], 'passos': [1, 0],
          'passoAtual': 0, 'modo': 'passos'},
      };
      arquivoDe('u1', arquivoProgresso)
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode(dados));
      for (final id in ['r1', 'r2', 'r3']) {
        final lido = await ProgressoPreparoStore.carregar(id, const [], pas);
        expect(lido.progresso, isNull, reason: id);
        expect(lido.editada, isFalse, reason: id);
      }
      // Registros inválidos saem do arquivo (nada sobrou → arquivo apagado)
      expect(arquivoDe('u1', arquivoProgresso).existsSync(), isFalse);
    });

    test('RN-023 arquivo JSON que não é objeto (lista) conta como vazio e é sobrescrito', () async {
      arquivoDe('u1', arquivoProgresso)
        ..createSync(recursive: true)
        ..writeAsStringSync('[1,2,3]');
      expect((await ProgressoPreparoStore.carregar('r1', const ['x'], const ['y'])).progresso, isNull);
      await ProgressoPreparoStore.guardar('r1', const ['x'], const ['y'], prog([true], [false], modo: 'ingredientes'));
      expect((await ProgressoPreparoStore.carregar('r1', const ['x'], const ['y'])).progresso!.ingredientes, [true]);
    });

    test('P22 impressão: texto movido entre listas, vírgula e emoji mudam a impressão', () {
      final base = ProgressoPreparoStore.impressao(const ['a,b'], const []);
      expect(ProgressoPreparoStore.impressao(const ['a', 'b'], const []), isNot(base));
      expect(ProgressoPreparoStore.impressao(const [], const ['a,b']), isNot(base));
      expect(ProgressoPreparoStore.impressao(const ['a,b 🍰'], const []), isNot(base));
      expect(ProgressoPreparoStore.impressao(const ['a,b'], const []), base);
      expect(base, matches(RegExp(r'^[0-9a-f]{8}$')));
    });

    test('RN-023 emoji, aspas, quebra de linha e texto enorme: guarda e volta igual', () async {
      final ing = ['1 🥚 "caipira"', 'açúcar\nrefinado', 'x' * 20000];
      final pas = ['Misture 🍫 \\ e / {}', 'Asse ☀️'];
      await ProgressoPreparoStore.guardar('r1', ing, pas, prog([true, false, true], [true, false], atual: 1));
      final lido = await ProgressoPreparoStore.carregar('r1', ing, pas);
      expect(lido.progresso!.ingredientes, [true, false, true]);
      expect(lido.progresso!.passoAtual, 1);
    });

    test('RN-023 id de receita com caracteres especiais e várias receitas no mesmo arquivo', () async {
      const pas = ['a', 'b'];
      await ProgressoPreparoStore.guardar('id/../"x"🍰', const [], pas, prog(const [], [true, false]));
      await ProgressoPreparoStore.guardar('r2', const [], pas, prog(const [], [false, true], atual: 0));
      // Concluir r2 não mexe na outra
      await ProgressoPreparoStore.guardar('r2', const [], pas, prog(const [], [true, true]));
      expect((await ProgressoPreparoStore.carregar('id/../"x"🍰', const [], pas)).progresso!.passos, [true, false]);
      expect((await ProgressoPreparoStore.carregar('r2', const [], pas)).progresso, isNull);
      // Nada fora da pasta da conta
      expect(docs.listSync().map((e) => e.path.split(Platform.pathSeparator).last).toList(), ['contas']);
    });

    test('RN-023 apagar receita sem registro não cria arquivo', () async {
      await ProgressoPreparoStore.apagar('nao-existe');
      expect(arquivoDe('u1', arquivoProgresso).existsSync(), isFalse);
    });

    test('RN-023 gravação atômica: não sobra .tmp; .tmp antigo (gravação cortada) não atrapalha', () async {
      const pas = ['a', 'b'];
      File('${arquivoDe('u1', arquivoProgresso).path}.tmp')
        ..createSync(recursive: true)
        ..writeAsStringSync('{cortad');
      await ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [true, false]));
      expect(File('${arquivoDe('u1', arquivoProgresso).path}.tmp').existsSync(), isFalse);
      expect((await ProgressoPreparoStore.carregar('r1', const [], pas)).progresso, isNotNull);
    });

    test('RN-023 falha de disco não trava a fila: depois dela, as gravações seguem', () async {
      const pas = ['a', 'b'];
      // Uma pasta no lugar do arquivo: ler e gravar falham
      final bloqueio = Directory(arquivoDe('u1', arquivoProgresso).path)..createSync(recursive: true);
      await ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [true, false]));
      final lido = await ProgressoPreparoStore.carregar('r1', const [], pas);
      expect(lido.progresso, isNull);
      bloqueio.deleteSync(recursive: true);
      await ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [true, false]));
      expect((await ProgressoPreparoStore.carregar('r1', const [], pas)).progresso!.passos, [true, false]);
    });

    test('RN-023 repetição: 50 gravações sem await, alternando, terminam na última', () async {
      const pas = ['a', 'b'];
      final futuros = <Future<void>>[];
      for (var i = 0; i < 50; i++) {
        futuros.add(ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [i.isEven, false])));
      }
      await Future.wait(futuros);
      // i = 49 (ímpar): nada marcado, modo passos → ainda guardado
      expect((await ProgressoPreparoStore.carregar('r1', const [], pas)).progresso!.passos, [false, false]);
    });

    // Revisto na correção do BUG-L33: a conta é fixada no pedido, então a
    // gravação feita por u1 antes do logout termina na pasta de u1 (dado dela)
    test('P21 logout com gravação na fila: grava só na pasta da conta que pediu e não quebra', () async {
      final f = ProgressoPreparoStore.guardar('r1', const [], const ['a', 'b'], prog(const [], [true, false]));
      ReceitaRepository.desconectar();
      await f;
      expect(Directory('${docs.path}/contas').listSync().map((e) => e.path.split(RegExp(r'[\\/]')).last), ['u1']);
    });

    test('BUG-L33 (BAIXO) P21: troca de conta com gravação na fila grava na conta nova', () async {
      // Ação feita pela conta u1; a troca de conta acontece antes de a fila rodar
      final f = ProgressoPreparoStore.guardar('r1', const [], const ['a', 'b'], prog(const [], [true, false]));
      ReceitaRepository.conectar(RepositorioDeTeste(uid: 'u2'));
      await f;
      expect(arquivoDe('u2', arquivoProgresso).existsSync(), isFalse,
          reason: 'progresso da conta u1 não pode cair na pasta da conta u2 (P21)');
    });

    test('RN-025 apagarDaConta de u1 deixa o progresso de u2 intacto', () async {
      const pas = ['a', 'b'];
      await ProgressoPreparoStore.guardar('r1', const [], pas, prog(const [], [true, false]));
      ReceitaRepository.conectar(RepositorioDeTeste(uid: 'u2'));
      await ProgressoPreparoStore.guardar('r9', const [], pas, prog(const [], [false, true]));
      await ArquivosDaConta.apagarDaConta('u1');
      expect(Directory('${docs.path}/contas/u1').existsSync(), isFalse);
      expect((await ProgressoPreparoStore.carregar('r9', const [], pas)).progresso!.passos, [false, true]);
    });
  });

  group('Adoção de arquivos antigos com duas contas (P21)', () {
    setUp(() {
      docs = Directory.systemTemp.createTempSync('rn023_adocao_');
      ArquivosDaConta.pastaDoApp = () async => docs;
    });

    tearDown(() {
      if (docs.existsSync()) docs.deleteSync(recursive: true);
    });

    test('primeira conta adota tudo; a segunda não recebe nada e não mexe na primeira', () async {
      for (final nome in arquivosLocaisDaConta) {
        File('${docs.path}/$nome').writeAsStringSync('{"de":"antigo $nome"}');
      }
      await ArquivosDaConta.adotarArquivosAntigos('uA');
      await ArquivosDaConta.adotarArquivosAntigos('uB');
      for (final nome in arquivosLocaisDaConta) {
        expect(File('${docs.path}/$nome').existsSync(), isFalse, reason: nome);
        expect(arquivoDe('uA', nome).readAsStringSync(), '{"de":"antigo $nome"}');
        expect(arquivoDe('uB', nome).existsSync(), isFalse, reason: nome);
      }
    });

    test('adoção repetida (login de novo) é idempotente', () async {
      File('${docs.path}/$arquivoUnidades').writeAsStringSync('["pitada"]');
      await ArquivosDaConta.adotarArquivosAntigos('uA');
      await ArquivosDaConta.adotarArquivosAntigos('uA');
      expect(arquivoDe('uA', arquivoUnidades).readAsStringSync(), '["pitada"]');
    });

    test('só parte dos arquivos antigos existe: adota só esses, sem criar os outros', () async {
      File('${docs.path}/$arquivoRascunho').writeAsStringSync('{}');
      await ArquivosDaConta.adotarArquivosAntigos('uA');
      expect(arquivoDe('uA', arquivoRascunho).existsSync(), isTrue);
      expect(arquivoDe('uA', arquivoUnidades).existsSync(), isFalse);
      expect(arquivoDe('uA', arquivoProgresso).existsSync(), isFalse);
    });

    test('uid inválido: não adota nem perde os arquivos antigos', () async {
      File('${docs.path}/$arquivoUnidades').writeAsStringSync('["pitada"]');
      await ArquivosDaConta.adotarArquivosAntigos('../fora');
      expect(File('${docs.path}/$arquivoUnidades').readAsStringSync(), '["pitada"]');
      expect(Directory('${docs.path}/contas').existsSync(), isFalse);
    });

    test('sem arquivos antigos: não cria a pasta da conta', () async {
      await ArquivosDaConta.adotarArquivosAntigos('uA');
      expect(Directory('${docs.path}/contas').existsSync(), isFalse);
    });
  });

  group('Tela: bordas (RN-023, RN-019)', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const tts = MethodChannel('flutter_tts');
    const fala = MethodChannel('plugin.csdcorp.com/speech_to_text');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late RepositorioDeTeste repo;

    setUp(() {
      messenger.setMockMethodCallHandler(tts, (call) async => 1);
      messenger.setMockMethodCallHandler(fala, (call) async => false);
      docs = Directory.systemTemp.createTempSync('rn023_tela_bordas_');
      ArquivosDaConta.pastaDoApp = () async => docs;
      ProgressoPreparoStore.reiniciarFila();
      ArquivosDaConta.reiniciarExcluidas();
      repo = RepositorioDeTeste();
      ReceitaRepository.conectar(repo);
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(tts, null);
      messenger.setMockMethodCallHandler(fala, null);
      ReceitaRepository.desconectar();
      if (docs.existsSync()) docs.deleteSync(recursive: true);
    });

    // T-358: espera de condição, não de tempo fixo (fila do store parada
    // por duas voltas seguidas depois do pump)
    Future<void> esperarIo(WidgetTester tester) async {
      var paradas = 0;
      for (var i = 0; i < 500 && paradas < 2; i++) {
        final fila = ProgressoPreparoStore.esvaziarFila();
        var pronta = false;
        // A continuação do I/O roda na zona do relógio falso e só anda no pump:
        // esperar a fila dentro do runAsync trava o teste
        fila.whenComplete(() => pronta = true);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
        await tester.pump();
        paradas = pronta && identical(ProgressoPreparoStore.esvaziarFila(), fila) ? paradas + 1 : 0;
      }
      await tester.pump();
    }

    RecipeDetailsPage pagina(String id) =>
        RecipeDetailsPage(title: 'Receita', imageUrl: '', ingredients: const [], instructions: const [], recipeId: id);

    Future<void> abrir(WidgetTester tester, String id) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(home: pagina(id)));
      await esperarIo(tester);
    }

    // Tela inicial falsa que empilha a receita (para sair dela pelo voltar)
    Future<void> abrirPorCima(WidgetTester tester, String id) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute<bool>(builder: (_) => pagina(id))),
                child: const Text('abrir receita'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('abrir receita'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await esperarIo(tester);
    }

    Future<void> fechar(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await esperarIo(tester);
    }

    List<bool?> marcas(WidgetTester tester) =>
        tester.widgetList<Checkbox>(find.byType(Checkbox)).map((c) => c.value).toList();

    Future<ProgressoPreparo?> guardado(WidgetTester tester, String id, Receita receita) async {
      final ing = receita.ingredientes
          .map((i) => textoDoIngrediente(nome: i.nome, quantidade: i.quantidade, unidade: i.unidadeMedida))
          .toList();
      final pas = receita.passos.map((p) => p.descricao).toList();
      ProgressoPreparo? p;
      await tester.runAsync(() async {
        p = (await ProgressoPreparoStore.carregar(id, ing, pas)).progresso;
      });
      return p;
    }

    testWidgets('RN-023 receita sem passos: marca todos os ingredientes, sem aviso de concluída, volta ao reabrir',
        (tester) async {
      final semPassos = receitaExemplo()..passos.clear();
      final id = repo.save(semPassos);
      await abrir(tester, id);
      expect(marcas(tester), [false, false]);
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pump();
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump();
      expect(find.textContaining('Receita concluída'), findsNothing);
      await esperarIo(tester);
      await fechar(tester);

      await abrir(tester, id);
      expect(marcas(tester), [true, true]);
      expect(find.text('Continuando de onde você parou.'), findsOneWidget);
    });

    testWidgets('RN-023 receita sem ingredientes: último passo conclui e reabre desmarcada', (tester) async {
      final semIngredientes = receitaExemplo()..ingredientes.clear();
      final id = repo.save(semIngredientes);
      await abrir(tester, id);
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pump();
      await esperarIo(tester);
      expect((await guardado(tester, id, semIngredientes))!.passos, [true, false]);
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump();
      expect(find.text('Receita concluída. Da próxima vez, ela abre desmarcada.'), findsOneWidget);
      await esperarIo(tester);
      expect(await guardado(tester, id, semIngredientes), isNull);
    });

    testWidgets('RN-023 concluída e depois desmarcada antes de sair: volta a guardar', (tester) async {
      final r = receitaExemplo();
      final id = repo.save(r);
      await abrir(tester, id);
      await tester.tap(find.byType(Checkbox).at(2));
      await tester.pump();
      await tester.tap(find.byType(Checkbox).at(3));
      await tester.pump();
      await tester.tap(find.byType(Checkbox).at(3)); // desmarca o último
      await tester.pump();
      await esperarIo(tester);
      expect((await guardado(tester, id, r))!.passos, [true, false]);
    });

    testWidgets('RN-023 duplo toque (marca e desmarca): nada guardado', (tester) async {
      final r = receitaExemplo();
      final id = repo.save(r);
      await abrir(tester, id);
      // Dois toques seguidos, um quadro entre eles (como no aparelho)
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pump();
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pump();
      await esperarIo(tester);
      expect(marcas(tester), [false, false, false, false]);
      expect(await guardado(tester, id, r), isNull);
      expect(arquivoDe('u1', arquivoProgresso).existsSync(), isFalse);
    });

    testWidgets('RN-019/RN-023 excluir a receita pela tela apaga o progresso dela', (tester) async {
      final r = receitaExemplo();
      final id = repo.save(r);
      final outra = repo.save(receitaExemplo(titulo: 'Pudim'));
      await tester.runAsync(() => ProgressoPreparoStore.guardar(outra, const ['a'], const [], prog([true], const [], modo: 'ingredientes')));
      await abrirPorCima(tester, id);
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pump();
      await esperarIo(tester);
      expect(await guardado(tester, id, r), isNotNull);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
      await tester.pump();
      await esperarIo(tester);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('abrir receita'), findsOneWidget);
      expect(await guardado(tester, id, r), isNull);
      // A outra receita continua com o progresso
      ProgressoPreparo? daOutra;
      await tester.runAsync(() async {
        daOutra = (await ProgressoPreparoStore.carregar(outra, const ['a'], const [])).progresso;
      });
      expect(daOutra, isNotNull);
    });

    testWidgets('Spec 3: sair com a SnackBar aberta = Recomeçar confirmado (nada restaurado)', (tester) async {
      final r = receitaExemplo();
      final id = repo.save(r);
      await abrirPorCima(tester, id);
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump();
      await esperarIo(tester);
      await tester.tap(find.text('Recomeçar'));
      await tester.pump();
      await esperarIo(tester);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final desfazer = find.text('Desfazer');
      if (desfazer.evaluate().isNotEmpty) {
        await tester.tap(desfazer, warnIfMissed: false);
        await tester.pump();
      }
      await esperarIo(tester);
      expect(await guardado(tester, id, r), isNull);
    });

    testWidgets('BUG-L34 (BAIXO) Spec 3: depois de sair, o botão Desfazer não pode continuar na tela inicial',
        (tester) async {
      final r = receitaExemplo();
      final id = repo.save(r);
      await abrirPorCima(tester, id);
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump();
      await esperarIo(tester);
      await tester.tap(find.text('Recomeçar'));
      await tester.pump();
      await esperarIo(tester);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('abrir receita'), findsOneWidget);
      // O Desfazer fica visível na tela inicial por até 10 s e o toque não faz nada
      expect(find.text('Desfazer'), findsNothing);
      await tester.pump(const Duration(seconds: 11));
    });

    Future<void> editarPelaTela(WidgetTester tester, Receita editada) async {
      await tester.tap(find.byIcon(Icons.edit));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await esperarIo(tester);
      repo.save(editada);
      // Simula o "Salvar" do cadastro: a tela de edição devolve true
      tester.state<NavigatorState>(find.byType(Navigator)).pop(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await esperarIo(tester);
    }

    testWidgets('P22 edição pela própria tela mudando um passo: recarrega do zero com aviso', (tester) async {
      final id = repo.save(receitaExemplo());
      await abrirPorCima(tester, id);
      await tester.tap(find.byType(Checkbox).at(2));
      await tester.pump();
      await esperarIo(tester);

      final editada = receitaExemplo(id: id);
      editada.passos[0] = PassoPreparo(ordem: 1, descricao: 'Bater a cenoura com o óleo');
      await editarPelaTela(tester, editada);
      expect(marcas(tester), [false, false, false, false]);
      expect(find.text('A receita foi editada. O preparo recomeçou do zero.'), findsOneWidget);
      expect(find.text('Recomeçar'), findsNothing);
      expect(await guardado(tester, id, editada), isNull);
    });

    testWidgets('P22 edição pela própria tela só do título: mantém as marcações, sem aviso de "continuando"',
        (tester) async {
      final id = repo.save(receitaExemplo());
      await abrirPorCima(tester, id);
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pump();
      await esperarIo(tester);
      // Deixa o aviso da marcação (nenhum) e a fila terminarem
      await editarPelaTela(tester, receitaExemplo(id: id, titulo: 'Bolo de cenoura fofinho'));
      expect(marcas(tester), [true, false, false, false]);
      expect(find.text('Continuando de onde você parou.'), findsNothing);
      expect(find.text('A receita foi editada. O preparo recomeçou do zero.'), findsNothing);
      expect(find.text('Bolo de cenoura fofinho'), findsOneWidget);
    });

    // Revisto na correção do BUG-L33: a tela grava na conta dona dela (fixada
    // ao abrir), nunca em outra; depois do logout continua sendo a u1
    testWidgets('P21 tela aberta e sessão encerrada: marcar grava só na conta dona da tela e não quebra', (tester) async {
      final id = repo.save(receitaExemplo());
      await abrir(tester, id);
      ReceitaRepository.desconectar();
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pump();
      await esperarIo(tester);
      expect(tester.takeException(), isNull);
      expect(Directory('${docs.path}/contas').listSync().map((e) => e.path.split(RegExp(r'[\\/]')).last), ['u1']);
    });
  });
}
