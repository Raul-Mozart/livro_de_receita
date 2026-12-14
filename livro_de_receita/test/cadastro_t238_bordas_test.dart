// T-238 (testador, bordas): duplo toque durante a animação de saída do diálogo,
// trim no Adicionar Passo, emoji e texto longo.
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

  // Cadastro empilhado sobre uma tela "Início": um pop a mais sairia do cadastro
  Future<void> abrir(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const Cadastro())),
            child: const Text('Início'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  final campoPasso = find.widgetWithText(TextFormField, 'Descrição do passo');

  testWidgets('duplo toque em Adicionar não adiciona 2 passos nem fecha o cadastro', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Adicionar Passo'));
    await tester.enterText(campoPasso, 'Misturar');
    final botao = find.widgetWithText(TextButton, 'Adicionar');
    await tester.tap(botao);
    await tester.pump(const Duration(milliseconds: 30)); // meio da animação de saída
    await tester.tap(botao, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Cadastro), findsOneWidget);
    expect(find.text('1. Misturar'), findsOneWidget);
    expect(find.text('2. Misturar'), findsNothing);
  });

  testWidgets('duplo toque em Cancelar do Editar Passo não fecha o cadastro', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Adicionar Passo'));
    await tester.enterText(campoPasso, 'Misturar');
    await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
    await tocar(tester, find.byIcon(Icons.edit).last);
    final cancelar = find.widgetWithText(TextButton, 'Cancelar');
    await tester.tap(cancelar);
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tap(cancelar, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Cadastro), findsOneWidget);
  });

  testWidgets('Adicionar Passo com espaços nas pontas e emoji salva aparado', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Adicionar Passo'));
    await tester.enterText(campoPasso, '  Mexer 🍳 devagar  ');
    await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('1. Mexer 🍳 devagar'), findsOneWidget);
  });

  testWidgets('passo com texto longo (2000 caracteres) não quebra o diálogo', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Adicionar Passo'));
    await tester.enterText(campoPasso, 'a' * 2000);
    await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
