// T-390 (DONO 2026-12-22, RN-013): formato "nome | qtd | unidade" com nome vazio e partes extras.
// Nome vazio → linha inteira a gosto, sem aviso; 4ª parte em diante → junto do nome com ", ".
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
    final dir = Directory.systemTemp.createTempSync('imp_t390_');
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

  final semAviso = <String, List<String>>{
    '| |': [],
    '|': [],
    '|  |  |': [],
    '| 2 | xícara': ['• | 2 | xícara a gosto'],
    '| abc | g': ['• | abc | g a gosto'],
    '- | 2 | xícara': ['• | 2 | xícara a gosto'],
    'leite | 2 | xícara | morno': ['• 2 xícara de leite, morno'],
    'manteiga | 100 | g | sem sal | em temperatura ambiente': ['• 100 g de manteiga, sem sal, em temperatura ambiente'],
    'ovos | 3 | | grandes': ['• 3 ovos, grandes'],
    'leite | 2 | xícara | | ': ['• 2 xícara de leite'],
    'leite | 2 | xícara |  | morno': ['• 2 xícara de leite, morno'],
    'sal | a gosto | | fino': ['• sal, fino a gosto'],
  };
  semAviso.forEach((linha, esperado) {
    testWidgets('T-390 (RN-013): "$linha" → $esperado, sem aviso', (tester) async {
      final itens = await importar(tester, linha);
      expect(itens, esperado);
      expect(find.textContaining(aviso), findsNothing);
    });
  });

  testWidgets('T-390 (RN-013): quantidade inválida com 4 partes entra inteira e conta no aviso', (tester) async {
    final itens = await importar(tester, 'leite | abc | xícara | morno');
    expect(itens, ['• leite | abc | xícara | morno a gosto']);
    expect(find.textContaining(aviso), findsOneWidget);
  });
}
