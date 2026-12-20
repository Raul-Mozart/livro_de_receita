// Testador 2026-12-20, lote BAIXOS: bordas da importação de ingredientes (RN-013)
// T-368 ("nome | qtd" sem unidade) e T-369 (ponto de milhar no formato "1.000 g de ...").
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/pages/cadastro_page.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  // Abre o cadastro, importa "Receita: Pudim / Ingredientes: <linha>" e devolve as linhas "•" da lista
  Future<List<String>> importar(WidgetTester tester, String linha) async {
    final dir = Directory.systemTemp.createTempSync('imp_t368_');
    addTearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
    messenger.setMockMethodCallHandler(pathProvider, (call) async => dir.path);
    await tester.binding.setSurfaceSize(const Size(800, 2400));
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
    await tester.enterText(find.widgetWithText(TextField, 'Cole a receita aqui'), 'Receita: Pudim\nIngredientes:\n$linha');
    await tocar(tester, find.widgetWithText(TextButton, 'Importar'));
    return find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data ?? '')
        .where((t) => t.startsWith('•'))
        .toList();
  }

  final casos = <String, String>{
    'leite | 2 |': '• 2 leite',
    'leite|2': '• 2 leite',
    'leite | 1.000 | ml': '• 1000 ml de leite',
    'leite | 0': '• leite a gosto',
    'leite | -0 | ml': '• leite a gosto',
    'leite 🥛 | 2 | ml': '• 2 ml de leite 🥛',
    '1.000,5 g de farinha': '• 1000,5 g de farinha',
    '100.000 g de farinha': '• 100000 g de farinha',
    '1,000 g de farinha': '• 1 g de farinha',
  };
  casos.forEach((linha, esperado) {
    testWidgets('T-368/T-369 (RN-013): "$linha" → "$esperado", sem aviso', (tester) async {
      final itens = await importar(tester, linha);
      expect(itens, [esperado]);
      expect(find.textContaining(aviso), findsNothing);
    });
  });

  for (final linha in ['leite | 😀', '1.2.3 xícaras de farinha', '100.001 g de farinha']) {
    testWidgets('RN-013: "$linha" entra inteira a gosto e conta no aviso', (tester) async {
      final itens = await importar(tester, linha);
      expect(itens, ['• $linha a gosto']);
      expect(find.textContaining(aviso), findsOneWidget);
    });
  }

  testWidgets('BUG-L74 (RN-013): "sal | a gosto" vira "sal a gosto", sem aviso de quantidade inválida', (tester) async {
    final itens = await importar(tester, 'sal | a gosto');
    expect(itens, ['• sal a gosto']);
    expect(find.textContaining(aviso), findsNothing);
  }); // BUG-L74 corrigido
}
