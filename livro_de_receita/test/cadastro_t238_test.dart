// T-238: passo vazio avisa nos diálogos Adicionar/Editar Passo; controllers e
// focus nodes dos diálogos são descartados depois da animação de saída.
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

  Future<void> abrir(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: Cadastro()));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  final campoPasso = find.widgetWithText(TextFormField, 'Descrição do passo');
  const erro = 'Digite a descrição do passo.';

  Future<void> adicionarPasso(WidgetTester tester, String texto) async {
    await tocar(tester, find.text('Adicionar Passo'));
    await tester.enterText(campoPasso, texto);
    await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
  }

  testWidgets('Adicionar Passo vazio avisa e não fecha', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Adicionar Passo'));
    await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));

    expect(find.text(erro), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('Adicionar Passo só com espaços avisa e não fecha', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Adicionar Passo'));
    await tester.enterText(campoPasso, '   ');
    await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));

    expect(find.text(erro), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('Editar Passo vazio avisa; com texto salva sem espaços nas pontas', (tester) async {
    await abrir(tester);
    await adicionarPasso(tester, 'Espremer');
    expect(find.text('1. Espremer'), findsOneWidget);

    await tocar(tester, find.byIcon(Icons.edit).last);
    await tester.enterText(campoPasso, '  ');
    await tocar(tester, find.widgetWithText(TextButton, 'Salvar'));
    expect(find.text(erro), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(campoPasso, '  Coar o suco  ');
    await tocar(tester, find.widgetWithText(TextButton, 'Salvar'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('1. Coar o suco'), findsOneWidget);
  });

  testWidgets('abrir e fechar diálogos várias vezes não usa controller descartado', (tester) async {
    await abrir(tester);
    await adicionarPasso(tester, 'Espremer');
    for (var i = 0; i < 3; i++) {
      await tocar(tester, find.text('Adicionar Ingrediente'));
      await tocar(tester, find.widgetWithText(TextButton, 'Cancelar'));
      await tocar(tester, find.byIcon(Icons.edit).last);
      await tocar(tester, find.widgetWithText(TextButton, 'Cancelar'));
      await tocar(tester, find.text('Adicionar Passo'));
      await tocar(tester, find.widgetWithText(TextButton, 'Cancelar'));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });

  // designer-ux (A2): com o erro, o foco vai para o campo para o TalkBack ler rótulo + erro
  bool campoComFoco(WidgetTester tester) => tester
      .widget<EditableText>(find.descendant(of: campoPasso, matching: find.byType(EditableText)))
      .focusNode
      .hasFocus;

  testWidgets('erro no Adicionar Passo leva o foco ao campo', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Adicionar Passo'));
    // T-321: o campo já abre com foco (autofocus); tira o foco para provar o retorno no erro
    expect(campoComFoco(tester), isTrue);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(campoComFoco(tester), isFalse);
    await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
    expect(campoComFoco(tester), isTrue);
  });

  testWidgets('erro no Editar Passo leva o foco ao campo', (tester) async {
    await abrir(tester);
    await adicionarPasso(tester, 'Espremer');
    await tocar(tester, find.byIcon(Icons.edit).last);
    await tester.enterText(campoPasso, '');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tocar(tester, find.widgetWithText(TextButton, 'Salvar'));
    expect(campoComFoco(tester), isTrue);
  });
}
