// RN-023 (P12, P22) na tela da receita: restaurar, faixa "Recomeçar", avisos.
// Spec: docs/design/TELA-PROGRESSO-PREPARO.md.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/progresso_preparo.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/models/ingrediente.dart';
import 'package:livro_de_receita/models/passo_preparo.dart';
import 'package:livro_de_receita/models/quantidade.dart';
import 'package:livro_de_receita/pages/recipe_details_page.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const tts = MethodChannel('flutter_tts');
  const fala = MethodChannel('plugin.csdcorp.com/speech_to_text');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory docs;
  late RepositorioDeTeste repo;
  late String id;

  setUp(() {
    messenger.setMockMethodCallHandler(tts, (call) async => 1);
    messenger.setMockMethodCallHandler(fala, (call) async => false);
    docs = Directory.systemTemp.createTempSync('rn023_tela_');
    ArquivosDaConta.pastaDoApp = () async => docs;
    ProgressoPreparoStore.reiniciarFila();
    ArquivosDaConta.reiniciarExcluidas();
    repo = RepositorioDeTeste();
    ReceitaRepository.conectar(repo);
    id = repo.save(receitaExemplo());
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(tts, null);
    messenger.setMockMethodCallHandler(fala, null);
    ReceitaRepository.desconectar();
    if (docs.existsSync()) docs.deleteSync(recursive: true);
  });

  // Arquivo real + Firestore falso: deixa o I/O terminar fora do relógio falso
  // T-358: espera de condição, não de tempo fixo. Roda o I/O real fora do
  // relógio falso até a fila do ProgressoPreparoStore ficar parada por duas
  // voltas seguidas (nada novo entrou na fila depois do pump).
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

  Future<void> abrir(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: RecipeDetailsPage(title: 'Bolo de cenoura', imageUrl: '', ingredients: const [], instructions: const [], recipeId: id),
    ));
    await esperarIo(tester);
  }

  Future<void> fechar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await esperarIo(tester);
  }

  List<bool?> marcas(WidgetTester tester) =>
      tester.widgetList<Checkbox>(find.byType(Checkbox)).map((c) => c.value).toList();

  // Progresso gravado no aparelho, lido com as listas como a tela as monta
  Future<ProgressoPreparo?> guardado(WidgetTester tester) async {
    final receita = receitaExemplo();
    final ingredientes = receita.ingredientes
        .map((i) => textoDoIngrediente(nome: i.nome, quantidade: i.quantidade, unidade: i.unidadeMedida))
        .toList();
    final passos = receita.passos.map((p) => p.descricao).toList();
    ProgressoPreparo? p;
    await tester.runAsync(() async {
      p = (await ProgressoPreparoStore.carregar(id, ingredientes, passos)).progresso;
    });
    return p;
  }

  testWidgets('sem progresso: tudo desmarcado, sem faixa e sem aviso', (tester) async {
    await abrir(tester);
    expect(marcas(tester), [false, false, false, false]);
    expect(find.text('Recomeçar'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('marca, fecha e reabre: as marcações voltam com aviso', (tester) async {
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.tap(find.byType(Checkbox).at(2));
    await tester.pump();
    expect(find.text('Ingredientes: 1 de 2 · Passos: 1 de 2'), findsOneWidget);
    expect(find.text('Recomeçar'), findsOneWidget);
    await esperarIo(tester);
    await fechar(tester);

    await abrir(tester);
    expect(marcas(tester), [true, false, true, false]);
    expect(find.text('Continuando de onde você parou.'), findsOneWidget);
  });

  testWidgets('Recomeçar zera na hora; Desfazer restaura e grava de novo', (tester) async {
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pump();
    await esperarIo(tester);

    await tester.tap(find.text('Recomeçar'));
    await tester.pump();
    expect(marcas(tester), [false, false, false, false]);
    expect(find.text('Preparo recomeçado.'), findsOneWidget);
    expect(find.text('Recomeçar'), findsNothing);
    await esperarIo(tester);
    expect(await guardado(tester), isNull);

    // Espera a SnackBar terminar de entrar para o toque acertar o botão
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Desfazer'));
    await tester.pump();
    expect(marcas(tester), [false, true, false, false]);
    await tester.pump(const Duration(milliseconds: 500)); // a SnackBar anterior sai antes
    expect(find.text('Marcações restauradas.'), findsOneWidget);
    await esperarIo(tester);
    expect((await guardado(tester))!.ingredientes, [false, true]);
  });

  testWidgets('último passo marcado: avisa e na próxima abertura vem desmarcada', (tester) async {
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(2));
    await tester.pump();
    await tester.tap(find.byType(Checkbox).at(3));
    await tester.pump();
    expect(find.text('Receita concluída. Da próxima vez, ela abre desmarcada.'), findsOneWidget);
    // Na tela, as marcações ficam até sair
    expect(marcas(tester), [false, false, true, true]);
    await esperarIo(tester);
    await fechar(tester);

    await abrir(tester);
    expect(marcas(tester), [false, false, false, false]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('receita editada (texto de um passo) abre do zero com aviso (P22)', (tester) async {
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(2));
    await tester.pump();
    await esperarIo(tester);
    await fechar(tester);

    final editada = receitaExemplo(id: id);
    editada.passos[1] = PassoPreparo(ordem: 2, descricao: 'Assar por 45 minutos');
    repo.save(editada);
    await abrir(tester);
    expect(marcas(tester), [false, false, false, false]);
    expect(find.text('A receita foi editada. O preparo recomeçou do zero.'), findsOneWidget);
  });

  testWidgets('trocar só o nome mantém o progresso (P22)', (tester) async {
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pump();
    await esperarIo(tester);
    await fechar(tester);

    repo.save(receitaExemplo(id: id, titulo: 'Bolo de cenoura da vó'));
    await abrir(tester);
    expect(marcas(tester), [true, false, false, false]);
  });

  testWidgets('ingrediente com outra quantidade descarta (P22)', (tester) async {
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pump();
    await esperarIo(tester);
    await fechar(tester);

    final editada = receitaExemplo(id: id);
    editada.ingredientes[0] = Ingrediente(nome: 'cenoura', quantidade: 4, unidadeMedida: 'un');
    repo.save(editada);
    await abrir(tester);
    expect(marcas(tester), [false, false, false, false]);
  });

  testWidgets('faixa tem rótulo para o TalkBack', (tester) async {
    final semantics = tester.ensureSemantics();
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pump();
    expect(find.bySemanticsLabel('Progresso: 1 de 2 ingredientes separados, 0 de 2 passos feitos.'), findsOneWidget);
    expect(find.byTooltip('Desmarcar tudo e recomeçar o preparo'), findsOneWidget);
    await esperarIo(tester);
    semantics.dispose();
  });

  testWidgets('M2: botão Recomeçar tem a dica própria no TalkBack', (tester) async {
    final semantics = tester.ensureSemantics();
    await abrir(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pump();
    expect(
      tester.getSemantics(find.byType(TextButton)),
      matchesSemantics(
        label: 'Recomeçar',
        hint: 'Desmarca todos os ingredientes e passos',
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
        hasEnabledState: true,
        isEnabled: true,
        hasFocusAction: true,
      ),
    );
    await esperarIo(tester);
    semantics.dispose();
  });

  testWidgets('M1: faixa em uma linha com fonte normal num celular de 360dp', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 1600));
    await tester.pumpWidget(MaterialApp(
      home: RecipeDetailsPage(title: 'Bolo', imageUrl: '', ingredients: const [], instructions: const [], recipeId: id),
    ));
    await esperarIo(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pump();
    final texto = tester.getCenter(find.text('Ingredientes: 1 de 2 · Passos: 0 de 2'));
    final botao = tester.getCenter(find.text('Recomeçar'));
    expect((texto.dy - botao.dy).abs(), lessThan(4));
    await esperarIo(tester);
  });

  testWidgets('M3: fonte em 200% não estoura e o botão mantém 48dp', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(size: Size(360, 2400), textScaler: TextScaler.linear(2.0)),
        child: RecipeDetailsPage(title: 'Bolo', imageUrl: '', ingredients: const [], instructions: const [], recipeId: id),
      ),
    ));
    await esperarIo(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final tamanho = tester.getSize(find.byType(TextButton));
    expect(tamanho.height, greaterThanOrEqualTo(48));
    // Botão embaixo do texto
    expect(tester.getCenter(find.text('Recomeçar')).dy,
        greaterThan(tester.getCenter(find.textContaining('Ingredientes: 1 de 2')).dy));
    await esperarIo(tester);
  });

  testWidgets('A1: voltar fecha o aviso de Desfazer', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => RecipeDetailsPage(title: 'Bolo', imageUrl: '', ingredients: const [], instructions: const [], recipeId: id),
          )),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await esperarIo(tester);
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pump();
    await tester.tap(find.text('Recomeçar'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Desfazer'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('abrir'), findsOneWidget);
    expect(find.text('Desfazer'), findsNothing);
    await esperarIo(tester);
  });
}
