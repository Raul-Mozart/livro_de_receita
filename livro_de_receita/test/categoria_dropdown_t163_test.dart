// T-163: o campo Categoria passou de `value` para `initialValue` + `key: ValueKey(_categoriaId)`.
// Risco: categoria carregada por código (edição, rascunho) não aparecer selecionada.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/models/receita.dart';
import 'package:livro_de_receita/pages/cadastro_page.dart';

import 'fakes.dart';

class _RepoComReceita extends RepositorioDeTeste {
  _RepoComReceita(this.receita);
  final Receita? receita;

  @override
  Future<Receita?> getById(String id) async => receita;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const imagePicker = MethodChannel('plugins.flutter.io/image_picker');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messenger.setMockMethodCallHandler(imagePicker, (call) async => null);
    // P21: rascunho e unidades ficam na pasta da conta logada (u1)
    ReceitaRepository.conectar(RepositorioDeTeste());
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(imagePicker, null);
    messenger.setMockMethodCallHandler(pathProvider, null);
    ReceitaRepository.desconectar();
  });

  int? valorDoCampo(WidgetTester tester) =>
      tester
          .widget<DropdownButton<int>>(find.byType(DropdownButton<int>))
          .value;

  // Abre a tela deixando o I/O real (path_provider, arquivos) completar
  Future<void> abrir(
    WidgetTester tester,
    Widget tela, {
    Directory? docs,
  }) async {
    final dir = docs ?? Directory.systemTemp.createTempSync('t163_');
    if (docs == null) addTearDown(() => dir.deleteSync(recursive: true));
    messenger.setMockMethodCallHandler(pathProvider, (call) async => dir.path);
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // BUG-L84: com rascunho no disco, espera o "Continuar o rascunho?" aparecer (até 5 s de tempo real);
    // os 300 ms fixos falhavam com a máquina carregada (suíte inteira)
    final temRascunho = _arquivoDaConta(dir, 'rascunho_receita.json').existsSync();
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: tela));
      for (var i = 0; i < (temRascunho ? 500 : 30); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (i >= 30 && find.text('Continuar o rascunho?').evaluate().isNotEmpty) break;
      }
    });
    await tester.pumpAndSettle();
  }

  testWidgets(
    'P20 receita nova pelo "+" da tela inicial: nenhuma categoria selecionada',
    (tester) async {
      await abrir(tester, const Cadastro());
      expect(valorDoCampo(tester), isNull);
      expect(find.text('Bebidas'), findsNothing);
    },
  );

  testWidgets(
    'P9 i receita nova pelo "+" da página Doces: começa em Doces',
    (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      expect(valorDoCampo(tester), 2);
      expect(find.text('Doces'), findsOneWidget);
    },
  );

  testWidgets(
    'T-163 edição: categoria da receita (Salgados) aparece selecionada',
    (tester) async {
      ReceitaRepository.conectar(
        _RepoComReceita(receitaExemplo(id: 'r1', categoriaId: 1)),
      );
      await abrir(tester, const Cadastro(recipeId: 'r1'));

      expect(valorDoCampo(tester), 1);
      expect(find.text('Salgados'), findsOneWidget);
      expect(find.text('Bebidas'), findsNothing);
    },
  );

  testWidgets(
    'T-163 edição: usuário troca a categoria depois de carregada e o form valida',
    (tester) async {
      ReceitaRepository.conectar(
        _RepoComReceita(receitaExemplo(id: 'r1', categoriaId: 1)),
      );
      await abrir(tester, const Cadastro(recipeId: 'r1'));

      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Doces').last);
      await tester.pumpAndSettle();

      expect(valorDoCampo(tester), 2);
      expect(find.text('Doces'), findsOneWidget);
      final form = tester.state<FormState>(find.byType(Form));
      expect(form.validate(), isTrue);
      await tester.pump();
      expect(find.text('Escolha a categoria da receita.'), findsNothing);
    },
  );

  testWidgets('R-01 (T-172): escolher a categoria no menu não recria o campo', (tester) async {
    await abrir(tester, const Cadastro());
    final antes = tester.element(find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Doces').last);
    await tester.pumpAndSettle();
    expect(valorDoCampo(tester), 2);
    expect(identical(tester.element(find.byType(DropdownButtonFormField<int>)), antes), isTrue,
        reason: 'o campo recriado perde o foco do TalkBack');
  });

  testWidgets('T-163 rascunho: categoria salva (Doces) aparece selecionada', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('t163_');
    addTearDown(() => dir.deleteSync(recursive: true));
    _arquivoDaConta(dir, 'rascunho_receita.json').writeAsStringSync(
      jsonEncode({
        'nome': 'Brigadeiro',
        'categoriaId': 2,
        'ingredientes': [],
        'passos': [],
      }),
    );
    await abrir(tester, const Cadastro(), docs: dir);
    // P10: pergunta antes de restaurar
    expect(find.text('Continuar o rascunho?'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.runAsync(() async {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();

    expect(find.text('Brigadeiro'), findsOneWidget);
    expect(valorDoCampo(tester), 2);
    expect(find.text('Doces'), findsOneWidget);
    expect(find.text('Bebidas'), findsNothing);
  });

  testWidgets('P10 rascunho: "Descartar" apaga e abre o cadastro vazio', (tester) async {
    final dir = Directory.systemTemp.createTempSync('t163_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final arquivo = _arquivoDaConta(dir, 'rascunho_receita.json')
      ..writeAsStringSync(jsonEncode({'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []}));
    await abrir(tester, const Cadastro(), docs: dir);

    await tester.tap(find.text('Descartar'));
    await tester.runAsync(() async {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();

    expect(find.text('Pudim'), findsNothing);
    expect(valorDoCampo(tester), isNull);
    expect(arquivo.existsSync(), isFalse);
  });

  testWidgets('P10 rascunho vazio não pergunta', (tester) async {
    final dir = Directory.systemTemp.createTempSync('t163_');
    addTearDown(() => dir.deleteSync(recursive: true));
    _arquivoDaConta(dir, 'rascunho_receita.json')
        .writeAsStringSync(jsonEncode({'nome': ' ', 'categoriaId': 2, 'ingredientes': [], 'passos': []}));
    await abrir(tester, const Cadastro(), docs: dir);
    expect(find.text('Continuar o rascunho?'), findsNothing);
  });

  // BUG-L03 (anterior ao T-163): o DropdownButton exige exatamente um item com o valor; id fora do catálogo
  // dispara assert em debug. A tela ignora o id desconhecido e fica com a categoria atual.
  testWidgets(
    'T-163 limite: receita com categoria fora do catálogo não quebra a tela',
    (tester) async {
      ReceitaRepository.conectar(
        _RepoComReceita(receitaExemplo(id: 'r9', categoriaId: 99)),
      );
      await abrir(tester, const Cadastro(recipeId: 'r9'));
      expect(tester.takeException(), isNull);
      expect(find.text('Editar Receita'), findsOneWidget);
    },
  );
}

// P21: arquivo da conta "u1" dentro da pasta de documentos do teste
File _arquivoDaConta(Directory dir, String nome) {
  final pasta = Directory('${dir.path}/contas/u1')..createSync(recursive: true);
  return File('${pasta.path}/$nome');
}
