// Bug relatado pelo dono (2026-12-13): tocar fora do diálogo de ingrediente ou
// de passo fechava a janela e apagava o que foi digitado. Toque fora não fecha.
// RN-028 (T-237, DONO 2026-12-20): "voltar" sem alteração fecha como Cancelar;
// com alteração pergunta "Descartar o que digitou?".
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/pages/cadastro_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const imagePicker = MethodChannel('plugins.flutter.io/image_picker');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(imagePicker, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(imagePicker, null);
  });

  Future<void> abrirDialogo(WidgetTester tester, String botao) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Cadastro()));
    await tester.pumpAndSettle();
    final alvo = find.widgetWithText(ElevatedButton, botao);
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  for (final caso in [
    ('Adicionar Ingrediente', 'Nome do ingrediente', 'Farinha'),
    ('Adicionar Passo', null, 'Misture tudo'),
  ]) {
    final (botao, rotulo, texto) = caso;

    testWidgets('$botao: toque fora não fecha; "voltar" com texto pergunta e "Continuar editando" mantém', (tester) async {
      await abrirDialogo(tester, botao);
      final campo = rotulo == null
          ? find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).first
          : find.widgetWithText(TextField, rotulo);
      await tester.enterText(campo, texto);

      await tester.tapAt(const Offset(5, 5)); // fora do diálogo
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.binding.handlePopRoute(); // "voltar" do Android
      await tester.pumpAndSettle();
      expect(find.text('Descartar o que digitou?'), findsOneWidget);
      await tester.tap(find.text('Continuar editando'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text(texto), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  }

  // --- Cobertura complementar (testador, 2026-12-13) ---

  Future<void> tocarBotao(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder botaoDialogo(String texto) => find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, texto),
      );

  Finder campoDialogo() => find
      .descendant(of: find.byType(AlertDialog), matching: find.byType(TextField))
      .first;

  // Toque fora + "voltar" com alteração (RN-028): pergunta; toque fora na
  // pergunta = continuar editando; o diálogo continua aberto e o texto fica.
  Future<void> tentarFecharSemBotao(WidgetTester tester, String texto) async {
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Descartar o que digitou?'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Descartar o que digitou?'), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(texto), findsOneWidget);
  }

  Future<void> cadastrarIngrediente(WidgetTester tester, String nome) async {
    await abrirDialogo(tester, 'Adicionar Ingrediente');
    await tester.enterText(find.widgetWithText(TextField, 'Nome do ingrediente'), nome);
    await tocarBotao(tester, botaoDialogo('Adicionar'));
    expect(find.byType(AlertDialog), findsNothing);
  }

  Future<void> cadastrarPasso(WidgetTester tester, String descricao) async {
    await abrirDialogo(tester, 'Adicionar Passo');
    await tester.enterText(campoDialogo(), descricao);
    await tocarBotao(tester, botaoDialogo('Adicionar'));
    expect(find.byType(AlertDialog), findsNothing);
  }

  group('Editar Ingrediente', () {
    testWidgets('toque fora e "voltar" não fecham; Cancelar fecha sem alterar', (tester) async {
      await cadastrarIngrediente(tester, 'Farinha');
      await tocarBotao(tester, find.byIcon(Icons.edit).first);
      expect(find.text('Editar Ingrediente'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Nome do ingrediente'), 'Açúcar 🍬');
      await tentarFecharSemBotao(tester, 'Açúcar 🍬');

      await tocarBotao(tester, botaoDialogo('Cancelar'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Farinha'), findsOneWidget);
      expect(find.textContaining('Açúcar'), findsNothing);
    });

    testWidgets('Salvar fecha e aplica o texto digitado', (tester) async {
      await cadastrarIngrediente(tester, 'Farinha');
      await tocarBotao(tester, find.byIcon(Icons.edit).first);
      await tester.enterText(find.widgetWithText(TextField, 'Nome do ingrediente'), 'Açúcar');
      await tentarFecharSemBotao(tester, 'Açúcar');

      await tocarBotao(tester, botaoDialogo('Salvar'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Açúcar'), findsOneWidget);
      expect(find.textContaining('Farinha'), findsNothing);
    });
  });

  group('Editar Passo', () {
    testWidgets('toque fora e "voltar" não fecham; Cancelar fecha sem alterar', (tester) async {
      await cadastrarPasso(tester, 'Misture tudo');
      await tocarBotao(tester, find.byIcon(Icons.edit).last);
      expect(find.text('Editar Passo'), findsOneWidget);
      await tester.enterText(campoDialogo(), 'Asse por 40 min');
      await tentarFecharSemBotao(tester, 'Asse por 40 min');

      await tocarBotao(tester, botaoDialogo('Cancelar'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Misture tudo'), findsOneWidget);
      expect(find.textContaining('Asse por 40 min'), findsNothing);
    });

    testWidgets('Salvar fecha e aplica o texto digitado', (tester) async {
      await cadastrarPasso(tester, 'Misture tudo');
      await tocarBotao(tester, find.byIcon(Icons.edit).last);
      await tester.enterText(campoDialogo(), 'Asse por 40 min');
      await tentarFecharSemBotao(tester, 'Asse por 40 min');

      await tocarBotao(tester, botaoDialogo('Salvar'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Asse por 40 min'), findsOneWidget);
      expect(find.textContaining('Misture tudo'), findsNothing);
    });
  });

  group('RN-028 "voltar" nos diálogos do cadastro', () {
    testWidgets('sem alteração: "voltar" fecha como Cancelar, sem perguntar', (tester) async {
      await abrirDialogo(tester, 'Adicionar Passo');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Descartar o que digitou?'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('editar 30 → 40, voltar, Descartar: o passo fica com 30', (tester) async {
      await cadastrarPasso(tester, 'Asse por 30 minutos');
      await tocarBotao(tester, find.byIcon(Icons.edit).last);
      await tester.enterText(campoDialogo(), 'Asse por 40 minutos');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Asse por 30 minutos'), findsOneWidget);
      expect(find.textContaining('Asse por 40 minutos'), findsNothing);
    });

    testWidgets('digitar e apagar até o valor inicial não é alteração', (tester) async {
      await cadastrarPasso(tester, 'Misture tudo');
      await tocarBotao(tester, find.byIcon(Icons.edit).last);
      await tester.enterText(campoDialogo(), 'Misture');
      await tester.enterText(campoDialogo(), 'Misture tudo');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Descartar o que digitou?'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('Importar receita', () {
    const texto = 'Receita: Bolo simples\nModo de preparo:\n1. Bata os ovos';

    testWidgets('toque fora e "voltar" não fecham; Cancelar fecha sem importar', (tester) async {
      await abrirDialogo(tester, 'Importar receita');
      await tester.enterText(campoDialogo(), texto);
      await tentarFecharSemBotao(tester, texto);

      await tocarBotao(tester, botaoDialogo('Cancelar'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Bolo simples'), findsNothing);
      expect(find.textContaining('Bata os ovos'), findsNothing);
    });

    testWidgets('Importar fecha e aplica o texto colado', (tester) async {
      await abrirDialogo(tester, 'Importar receita');
      await tester.enterText(campoDialogo(), texto);
      await tentarFecharSemBotao(tester, texto);

      await tocarBotao(tester, botaoDialogo('Importar'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Bolo simples'), findsOneWidget);
      expect(find.textContaining('Bata os ovos'), findsOneWidget);
    });
  });

  group('"Voltar" da tela de cadastro (sem diálogo aberto)', () {
    Future<void> abrirCadastroPorRota(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const Cadastro()),
                ),
                child: const Text('Tela anterior'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Tela anterior'));
      await tester.pumpAndSettle();
      expect(find.byType(Cadastro), findsOneWidget);
    }

    testWidgets('continua voltando para a tela anterior', (tester) async {
      await abrirCadastroPorRota(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(Cadastro), findsNothing);
      expect(find.text('Tela anterior'), findsOneWidget);
    });

    testWidgets('continua voltando depois de abrir e cancelar um diálogo', (tester) async {
      await abrirCadastroPorRota(tester);
      await tocarBotao(tester, find.widgetWithText(ElevatedButton, 'Adicionar Passo'));
      expect(find.byType(AlertDialog), findsOneWidget);
      await tocarBotao(tester, botaoDialogo('Cancelar'));
      expect(find.byType(AlertDialog), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(Cadastro), findsNothing);
      expect(find.text('Tela anterior'), findsOneWidget);
    });
  });
}
