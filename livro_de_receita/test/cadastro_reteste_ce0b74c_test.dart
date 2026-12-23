// Reteste do commit ce0b74c (2026-12-13), cadastro:
// A2 (RN-013) — diálogo de ingrediente com nome vazio mostra erro e não salva.
// M4 (RN-017) — formulário vazio não vira rascunho; rascunho recuperado e
//   esvaziado some; rascunho mantido pelo "voltar" (P10) não é apagado.
// P10 — corpo do "Continuar o rascunho?" cita o nome.
// Textos do designer — SnackBar da galeria sem a mensagem técnica da exceção.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/receita_repository.dart';

import 'fakes.dart';
import 'package:livro_de_receita/pages/cadastro_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const imagePicker = MethodChannel('plugins.flutter.io/image_picker');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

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

  Future<void> deixarIoTerminar(WidgetTester tester) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
  }

  Directory pasta({Map<String, Object?>? rascunho}) {
    final dir = Directory.systemTemp.createTempSync('cad_ce0b_');
    addTearDown(() => _apagar(dir));
    if (rascunho != null) {
      _arquivoDaConta(dir, 'rascunho_receita.json').writeAsStringSync(jsonEncode(rascunho));
    }
    return dir;
  }

  File arquivoRascunho(Directory dir) => _arquivoDaConta(dir, 'rascunho_receita.json');

  Future<void> abrir(WidgetTester tester, Directory dir, {int? categoriaInicial}) async {
    messenger.setMockMethodCallHandler(pathProvider, (call) async => dir.path);
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // BUG-L84: com rascunho no disco, espera o "Continuar o rascunho?" aparecer (até 5 s de tempo real);
    // os 300 ms fixos falhavam com a máquina carregada (suíte inteira)
    final temRascunho = arquivoRascunho(dir).existsSync();
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: Cadastro(categoriaInicial: categoriaInicial)));
      for (var i = 0; i < (temRascunho ? 500 : 30); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (i >= 30 && find.text('Continuar o rascunho?').evaluate().isNotEmpty) break;
      }
    });
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> tocarGaleria(WidgetTester tester) async {
    final botao = find.text('Galeria');
    await tester.ensureVisible(botao);
    await tester.pumpAndSettle();
    await tester.tap(botao);
    await deixarIoTerminar(tester);
  }

  final campoNomeReceita = find.widgetWithText(TextFormField, 'Digite o nome da receita');
  final campoNomeIngrediente = find.widgetWithText(TextFormField, 'Nome do ingrediente');
  final campoQuantidade = find.widgetWithText(TextFormField, 'Quantidade');
  final dialogo = find.byType(AlertDialog);

  group('A2 nome do ingrediente obrigatório (RN-013)', () {
    for (final nome in ['', '   ']) {
      testWidgets('nome "${nome.isEmpty ? 'vazio' : 'só espaços'}": erro no campo, diálogo não fecha', (tester) async {
        await abrir(tester, pasta());
        await tocar(tester, find.text('Adicionar Ingrediente'));
        await tester.enterText(campoNomeIngrediente, nome);
        await tester.enterText(campoQuantidade, '2');
        await tester.tap(find.widgetWithText(TextButton, 'Adicionar'));
        await tester.pumpAndSettle();

        expect(find.text('Digite o nome do ingrediente.'), findsOneWidget);
        expect(dialogo, findsOneWidget);
        final foco = tester.widget<EditableText>(
          find.descendant(of: campoNomeIngrediente, matching: find.byType(EditableText)),
        );
        expect(foco.focusNode.hasFocus, isTrue, reason: 'o foco vai ao campo inválido');
      });
    }

    testWidgets('nome e quantidade inválidos: foco vai ao nome (primeiro campo)', (tester) async {
      await abrir(tester, pasta());
      await tocar(tester, find.text('Adicionar Ingrediente'));
      await tester.enterText(campoQuantidade, 'abc');
      await tester.tap(find.widgetWithText(TextButton, 'Adicionar'));
      await tester.pumpAndSettle();
      expect(find.text('Digite o nome do ingrediente.'), findsOneWidget);
      final foco = tester.widget<EditableText>(
        find.descendant(of: campoNomeIngrediente, matching: find.byType(EditableText)),
      );
      expect(foco.focusNode.hasFocus, isTrue);
    });

    testWidgets('editar ingrediente: apagar o nome mostra erro e mantém o original', (tester) async {
      await abrir(tester, pasta());
      await tocar(tester, find.text('Adicionar Ingrediente'));
      await tester.enterText(campoNomeIngrediente, 'Leite');
      await tester.enterText(campoQuantidade, '2');
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
      expect(find.text('• 2 Leite'), findsOneWidget);

      await tocar(tester, find.text('• 2 Leite'));
      if (dialogo.evaluate().isEmpty) {
        await tocar(tester, find.byIcon(Icons.edit).first);
      }
      expect(find.text('Editar Ingrediente'), findsOneWidget);
      await tester.enterText(campoNomeIngrediente, '');
      await tester.tap(find.widgetWithText(TextButton, 'Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Digite o nome do ingrediente.'), findsOneWidget);
      expect(dialogo, findsOneWidget);
    });
  });

  group('M4 rascunho só com conteúdo (RN-017)', () {
    testWidgets('formulário vazio + Galeria: não grava rascunho', (tester) async {
      final dir = pasta();
      await abrir(tester, dir, categoriaInicial: 1);
      await tocarGaleria(tester);
      expect(arquivoRascunho(dir).existsSync(), isFalse);
    });

    testWidgets('só espaços no nome + Galeria: não grava rascunho', (tester) async {
      final dir = pasta();
      await abrir(tester, dir);
      await tester.enterText(campoNomeReceita, '   ');
      await tocarGaleria(tester);
      expect(arquivoRascunho(dir).existsSync(), isFalse);
    });

    testWidgets('nome digitado + Galeria: grava rascunho com o nome', (tester) async {
      final dir = pasta();
      await abrir(tester, dir);
      await tester.enterText(campoNomeReceita, 'Bolo de cenoura 🥕');
      await tocarGaleria(tester);
      expect(arquivoRascunho(dir).existsSync(), isTrue);
      final dados = jsonDecode(arquivoRascunho(dir).readAsStringSync()) as Map;
      expect(dados['nome'], 'Bolo de cenoura 🥕');
    });

    testWidgets('rascunho recuperado e esvaziado: some ao ir para a Galeria', (tester) async {
      final dir = pasta(rascunho: {'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []});
      await abrir(tester, dir);
      await tester.tap(find.text('Continuar'));
      await deixarIoTerminar(tester);
      expect(find.text('Pudim'), findsOneWidget);

      await tester.enterText(campoNomeReceita, '');
      await tocarGaleria(tester);
      expect(arquivoRascunho(dir).existsSync(), isFalse);
    });

    testWidgets('rascunho mantido pelo voltar (P10): formulário vazio + Galeria não apaga', (tester) async {
      final dir = pasta(rascunho: {'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []});
      await abrir(tester, dir);
      await tester.binding.handlePopRoute();
      await deixarIoTerminar(tester);

      await tocarGaleria(tester);
      expect(arquivoRascunho(dir).existsSync(), isTrue);
      final dados = jsonDecode(arquivoRascunho(dir).readAsStringSync()) as Map;
      expect(dados['nome'], 'Pudim');
    });
  });

  group('P10 texto do "Continuar o rascunho?"', () {
    testWidgets('cita o nome do rascunho', (tester) async {
      await abrir(tester, pasta(rascunho: {'nome': '  Pudim  ', 'ingredientes': [], 'passos': []}));
      expect(find.text('Você começou "Pudim" e não salvou. Se descartar, o rascunho será apagado.'), findsOneWidget);
    });

    testWidgets('sem nome: texto genérico', (tester) async {
      await abrir(tester, pasta(rascunho: {
        'nome': '',
        'ingredientes': [
          {'nome': 'Leite', 'quantidade': 1.5, 'unidadeMedida': 'xícara'},
        ],
        'passos': [],
      }));
      expect(find.text('Você começou uma receita e não salvou. Se descartar, o rascunho será apagado.'), findsOneWidget);
    });

    testWidgets('nome que não é texto no JSON: não quebra e usa o texto genérico', (tester) async {
      await abrir(tester, pasta(rascunho: {
        'nome': 123,
        'ingredientes': [
          {'nome': 'Leite', 'quantidade': 1, 'unidadeMedida': ''},
        ],
        'passos': [],
      }));
      expect(find.text('Você começou uma receita e não salvou. Se descartar, o rascunho será apagado.'), findsOneWidget);
    });
  });

  group('SnackBar da galeria sem detalhe técnico', () {
    testWidgets('falha do seletor: mensagem amigável, sem texto da exceção', (tester) async {
      messenger.setMockMethodCallHandler(imagePicker, (call) async {
        if (call.method == 'retrieve') return null; // lost data na abertura
        throw PlatformException(code: 'no_access', message: 'segredo-tecnico-xyz');
      });
      await abrir(tester, pasta());
      await tocarGaleria(tester);
      expect(find.text('Não foi possível abrir a galeria. Tente de novo.'), findsOneWidget);
      expect(find.textContaining('segredo-tecnico-xyz'), findsNothing);
      expect(find.textContaining('PlatformException'), findsNothing);
    });

    // BUG-L30 (BAIXO, anterior a ce0b74c): _recuperarDeLostData sem try/catch
    testWidgets('BUG-L30 falha do retrieveLostData ao abrir não vaza exceção', (tester) async {
      messenger.setMockMethodCallHandler(imagePicker, (call) async {
        throw PlatformException(code: 'no_access', message: 'falha');
      });
      await abrir(tester, pasta());
      expect(find.text('Cadastro'), findsOneWidget);
    }); // BUG-L30 corrigido
  });
}

void _apagar(Directory dir) {
  try {
    dir.deleteSync(recursive: true);
  } on FileSystemException {
    // fica para a limpeza do sistema
  }
}

// P21: arquivo da conta "u1" dentro da pasta de documentos do teste
File _arquivoDaConta(Directory dir, String nome) {
  final pasta = Directory('${dir.path}/contas/u1')..createSync(recursive: true);
  return File('${pasta.path}/$nome');
}
