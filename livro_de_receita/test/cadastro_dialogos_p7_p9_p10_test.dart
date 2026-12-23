// Widget do cadastro (decisões do dono 2026-12-13):
// P7/P23 (RN-013) — diálogos de ingrediente: texto inválido ou negativo mostra
//   erro no campo e o botão não salva; "1,5" é aceito e aparece com vírgula.
// P9 ii (RN-016) — importação com categoria desconhecida mantém a atual e avisa.
// P7/P23 na importação — "nome | -1 | xícara" não vira 0 nem quantidade negativa.
// P10 (RN-017) — "Continuar o rascunho?": voltar do aparelho abre vazio e mantém
//   o rascunho; "Continuar" traz a categoria do rascunho, não a da origem (RN-020).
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

  // Abre a tela com uma pasta de documentos temporária (rascunho e unidades)
  Future<Directory> abrir(WidgetTester tester, Widget tela, {Directory? docs}) async {
    final dir = docs ?? Directory.systemTemp.createTempSync('cad_p7_');
    if (docs == null) addTearDown(() => _apagar(dir));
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
    return dir;
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder campo(String rotulo) => find.widgetWithText(TextField, rotulo);
  final campoQuantidade = find.widgetWithText(TextFormField, 'Quantidade');
  final dialogoAberto = find.byType(AlertDialog);

  int? categoriaSelecionada(WidgetTester tester) =>
      tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>)).value;

  Future<void> adicionarIngrediente(WidgetTester tester, {required String nome, required String qtd, String unidade = ''}) async {
    await tocar(tester, find.text('Adicionar Ingrediente'));
    await tester.enterText(campo('Nome do ingrediente'), nome);
    await tester.enterText(campoQuantidade, qtd);
    if (unidade.isNotEmpty) await tester.enterText(campo('Unidade (ex: kg, ml, xícaras)'), unidade);
    await tester.pump();
  }

  group('P7/P23 diálogo "Adicionar Ingrediente" (RN-013)', () {
    for (final caso in const [
      ('abc', 'Use números, como 0,5 ou 2. Para "1/2", digite 0,5.'),
      ('-2', 'A quantidade não pode ser negativa.'),
      ('1/2', 'Use números, como 0,5 ou 2. Para "1/2", digite 0,5.'),
      ('1,5,2', 'Use números, como 0,5 ou 2. Para "1/2", digite 0,5.'),
    ]) {
      testWidgets('"${caso.$1}": erro no campo e "Adicionar" não salva', (tester) async {
        await abrir(tester, const Cadastro());
        await adicionarIngrediente(tester, nome: 'Leite', qtd: caso.$1);

        expect(find.text(caso.$2), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Adicionar'));
        await tester.pumpAndSettle();

        expect(dialogoAberto, findsOneWidget, reason: 'o diálogo não pode fechar com quantidade inválida');
        await tocar(tester, find.widgetWithText(TextButton, 'Cancelar'));
        expect(find.textContaining('Leite'), findsNothing, reason: 'nada pode ser adicionado à lista');
      });
    }

    testWidgets('"1,5" + "xícara": salva e mostra "1,5 xícara de Leite" (P23)', (tester) async {
      await abrir(tester, const Cadastro());
      await adicionarIngrediente(tester, nome: 'Leite', qtd: '1,5', unidade: 'xícara');
      expect(find.text('Use números, como 0,5 ou 2. Para "1/2", digite 0,5.'), findsNothing);
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));

      expect(dialogoAberto, findsNothing);
      expect(find.text('• 1,5 xícara de Leite'), findsOneWidget);
    });

    testWidgets('vazio = "a gosto" (P8) e sem unidade fica sem "de" (P23)', (tester) async {
      await abrir(tester, const Cadastro());
      await adicionarIngrediente(tester, nome: 'Sal', qtd: '');
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
      await adicionarIngrediente(tester, nome: 'ovos', qtd: '2');
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));

      expect(find.text('• Sal a gosto'), findsOneWidget);
      expect(find.text('• 2 ovos'), findsOneWidget);
    });

    testWidgets('corrigir o erro libera o botão (erro some ao digitar número)', (tester) async {
      await abrir(tester, const Cadastro());
      await adicionarIngrediente(tester, nome: 'Leite', qtd: 'abc');
      expect(find.text('Use números, como 0,5 ou 2. Para "1/2", digite 0,5.'), findsOneWidget);
      await tester.enterText(campoQuantidade, '2');
      await tester.pump();
      expect(find.text('Use números, como 0,5 ou 2. Para "1/2", digite 0,5.'), findsNothing);
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
      expect(find.text('• 2 Leite'), findsOneWidget);
    });
  });

  group('P7/P23 diálogo "Editar Ingrediente" (RN-013)', () {
    Future<void> abrirEdicaoDoPrimeiro(WidgetTester tester) async {
      await tocar(tester, find.byIcon(Icons.edit).first);
    }

    for (final caso in const [
      ('abc', 'Use números, como 0,5 ou 2. Para "1/2", digite 0,5.'),
      ('-2', 'A quantidade não pode ser negativa.'),
    ]) {
      testWidgets('"${caso.$1}": erro no campo, "Salvar" não fecha nem altera', (tester) async {
        await abrir(tester, const Cadastro());
        await adicionarIngrediente(tester, nome: 'Leite', qtd: '1,5', unidade: 'xícara');
        await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
        await abrirEdicaoDoPrimeiro(tester);

        // P23: a quantidade vem com vírgula para editar
        expect(find.widgetWithText(TextFormField, '1,5'), findsOneWidget);
        await tester.enterText(campoQuantidade, caso.$1);
        await tester.pump();
        expect(find.text(caso.$2), findsOneWidget);

        await tester.tap(find.widgetWithText(TextButton, 'Salvar'));
        await tester.pumpAndSettle();
        expect(dialogoAberto, findsOneWidget);
        await tocar(tester, find.widgetWithText(TextButton, 'Cancelar'));
        expect(find.text('• 1,5 xícara de Leite'), findsOneWidget);
      });
    }

    testWidgets('"a gosto" abre com o campo vazio, não "0" nem "0.0" (P8)', (tester) async {
      await abrir(tester, const Cadastro());
      await adicionarIngrediente(tester, nome: 'Sal', qtd: '');
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
      await abrirEdicaoDoPrimeiro(tester);

      final quantidade = tester.widget<TextFormField>(campoQuantidade);
      expect(quantidade.controller!.text, '');
    });

    testWidgets('"2.5" com ponto também é aceito e exibido com vírgula (P7)', (tester) async {
      await abrir(tester, const Cadastro());
      await adicionarIngrediente(tester, nome: 'Leite', qtd: '1', unidade: 'xícara');
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
      await abrirEdicaoDoPrimeiro(tester);
      await tester.enterText(campoQuantidade, '2.5');
      await tocar(tester, find.widgetWithText(TextButton, 'Salvar'));

      expect(dialogoAberto, findsNothing);
      expect(find.text('• 2,5 xícara de Leite'), findsOneWidget);
    });
  });

  group('P9 ii / P7 importação (RN-016)', () {
    Future<void> importar(WidgetTester tester, String texto) async {
      await tocar(tester, find.text('Importar receita').first);
      await tester.enterText(campo('Cole a receita aqui'), texto);
      await tocar(tester, find.widgetWithText(TextButton, 'Importar'));
    }

    // MÉDIO 6 (RN-013, DONO 2026-12-20): aviso de quantidade inválida
    testWidgets('MÉDIO 6: quantidades inválidas contadas e avisadas junto da categoria', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester,
          '''Receita: Pudim
Ingredientes:
leite | abc | ml
sal | |
açúcar | -1 | g
1/2 xícara de açúcar
2 ovos''');
      expect(find.text('2 ingredientes ficaram "a gosto" porque a quantidade não foi entendida. Confira na lista de ingredientes.'), findsOneWidget);
    });

    testWidgets('MÉDIO 6: uma inválida, sem categoria: uma mensagem só', (tester) async {
      await abrir(tester, const Cadastro());
      await importar(tester, '''Receita: Pudim
Ingredientes:
leite | 1/2 | xícara''');
      expect(
          find.text('Receita importada. Escolha a categoria antes de salvar. 1 ingrediente ficou "a gosto" porque a quantidade não foi entendida. Confira na lista de ingredientes.'),
          findsOneWidget);
    });

    testWidgets('MÉDIO 6: quantidade vazia ou linha sem "|" não avisa', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, '''Receita: Pudim
Ingredientes:
sal | |
1/2 xícara de açúcar''');
      expect(find.textContaining('não foi entendida'), findsNothing);
    });

    testWidgets('categoria desconhecida com Doces selecionada: mantém Doces e avisa', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, 'Receita: Pudim\nCategoria: Massas\nIngredientes:\n- 2 ovos');

      expect(categoriaSelecionada(tester), 2);
      expect(find.text('A categoria "Massas" não existe no app. A receita ficou em Doces; troque se quiser.'), findsOneWidget);
      expect(find.text('Pudim'), findsOneWidget, reason: 'o resto da importação continua');
    });

    testWidgets('categoria desconhecida sem categoria selecionada: pede para selecionar', (tester) async {
      await abrir(tester, const Cadastro());
      await importar(tester, 'Receita: Pudim\nCategoria: Massas');

      expect(categoriaSelecionada(tester), isNull);
      expect(find.text('A categoria "Massas" não existe no app. Escolha uma categoria antes de salvar.'), findsOneWidget);
    });

    testWidgets('T-285 (M5): importar sem categoria marca o campo; escolher tira a marca', (tester) async {
      await abrir(tester, const Cadastro());
      await importar(tester, 'Receita: Pudim\nIngredientes:\n- 2 ovos');

      expect(find.text('Escolha a categoria da receita.'), findsOneWidget);
      expect(find.text('Receita importada. Escolha a categoria antes de salvar.'), findsOneWidget);
      expect(
        tester.widget<InputDecorator>(find.descendant(
          of: find.byType(DropdownButtonFormField<int>),
          matching: find.byType(InputDecorator),
        )).decoration.errorText,
        'Escolha a categoria da receita.',
      );

      await tocar(tester, find.byType(DropdownButtonFormField<int>));
      await tocar(tester, find.text('Doces').last);
      expect(
        tester.widget<InputDecorator>(find.descendant(
          of: find.byType(DropdownButtonFormField<int>),
          matching: find.byType(InputDecorator),
        )).decoration.errorText,
        isNull,
      );
    });

    testWidgets('T-285 (M5): importar com categoria conhecida não marca erro', (tester) async {
      await abrir(tester, const Cadastro());
      await importar(tester, 'Receita: Coxinha\nCategoria: Salgados');
      expect(
        tester.widget<InputDecorator>(find.descendant(
          of: find.byType(DropdownButtonFormField<int>),
          matching: find.byType(InputDecorator),
        )).decoration.errorText,
        isNull,
      );
    });

    testWidgets('categoria conhecida sem acento e minúscula ("salgados") troca sem aviso', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, 'Receita: Coxinha\nCategoria: salgados');

      expect(categoriaSelecionada(tester), 1);
      expect(find.textContaining('não existe no app'), findsNothing);
    });

    testWidgets('categoria com emoji/caracteres especiais não quebra e avisa', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 3));
      await importar(tester, 'Receita: X\nCategoria: Doces 🍰 <b>');

      expect(tester.takeException(), isNull);
      expect(categoriaSelecionada(tester), 3);
      expect(find.textContaining('A receita ficou em Bebidas; troque se quiser.'), findsOneWidget);
    });

    testWidgets('"leite | -1 | xícara": quantidade negativa não entra; a linha vira nome', (tester) async {
      await abrir(tester, const Cadastro());
      await importar(tester, 'Ingredientes:\nleite | -1 | xícara\nfarinha | abc | g\nóleo | 1,5 | xícara');

      expect(find.textContaining('-1 xícara'), findsNothing);
      expect(find.textContaining('-1 xícara de leite'), findsNothing);
      // A linha inteira entra como nome, sem quantidade (P7: inválido não vira número)
      expect(find.text('• leite | -1 | xícara a gosto'), findsOneWidget);
      expect(find.text('• farinha | abc | g a gosto'), findsOneWidget);
      // Formato com barra e vírgula decimal continua funcionando
      expect(find.text('• 1,5 xícara de óleo'), findsOneWidget);
    });

    testWidgets('"2 xícaras de farinha de trigo" separa no primeiro " de " (P9 iii)', (tester) async {
      await abrir(tester, const Cadastro());
      await importar(tester, 'Ingredientes:\n- 2 xícaras de farinha de trigo\n- 1 colher de sopa de açúcar');

      expect(find.text('• 2 xícaras de farinha de trigo'), findsOneWidget);
      expect(find.text('• 1 colher de sopa de açúcar'), findsOneWidget);
    });

    testWidgets('número gigante na linha não entra como quantidade (S-02)', (tester) async {
      await abrir(tester, const Cadastro());
      await importar(tester, 'Ingredientes:\n- 99999999 g de farinha');

      expect(find.textContaining('99999999 g de farinha a gosto'), findsOneWidget);
    });

    // --- Testador 2026-12-20: bordas do MÉDIO 6 (RN-013) ---
    testWidgets('MÉDIO 6: "1,5" e "0" válidos (linha e "|"), 100000 no teto: sem aviso', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, '''Receita: Pudim
Ingredientes:
1,5 xícara de leite
farinha | 1,5 | xícara
água | 0 | ml
100000 g de açúcar''');
      expect(find.textContaining('não foi entendida'), findsNothing);
      expect(find.text('• 1,5 xícara de leite'), findsOneWidget);
    });

    testWidgets('MÉDIO 6: número gigante (linha e "|"), 100001, "1e5" e emoji contam; 3 = plural', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, '''Receita: Pudim
Ingredientes:
99999999999999999999 g de farinha
açúcar | 100001 | g
🍫 chocolate | 1e5 | g''');
      expect(find.text('3 ingredientes ficaram "a gosto" porque a quantidade não foi entendida. Confira na lista de ingredientes.'), findsOneWidget);
    });

    testWidgets('MÉDIO 6: categoria desconhecida + quantidade inválida numa só mensagem', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, 'Receita: Pudim\nCategoria: Massas\nIngredientes:\nleite | abc | ml');
      expect(
          find.text('A categoria "Massas" não existe no app. A receita ficou em Doces; troque se quiser. '
              '1 ingrediente ficou "a gosto" porque a quantidade não foi entendida. Confira na lista de ingredientes.'),
          findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('BUG-L66: "leite | 2" (sem unidade) perde a quantidade sem aviso', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, 'Receita: Pudim\nIngredientes:\nleite | 2');
      // Esperado: quantidade 2 aproveitada ou, no mínimo, o aviso do MÉDIO 6
      final aproveitou = find.textContaining('2 leite').evaluate().isNotEmpty ||
          find.textContaining('2 Leite').evaluate().isNotEmpty;
      final avisou = find.textContaining('não foi entendida').evaluate().isNotEmpty;
      expect(aproveitou || avisou, isTrue);
    }); // BUG-L66 corrigido (T-368)

    testWidgets('T-369: "1.000 g de farinha" importa 1000 g, sem aviso', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await importar(tester, 'Receita: Pão\nIngredientes:\n- 1.000 g de farinha');
      expect(find.textContaining('1000 g de farinha'), findsOneWidget);
      expect(find.textContaining('não foi entendida'), findsNothing);
    });
  });

  group('RN-028 bordas: diálogo com chip de unidade (testador 2026-12-20)', () {
    testWidgets('só trocar a unidade pelo chip conta como alteração: "voltar" pergunta', (tester) async {
      await abrir(tester, const Cadastro(categoriaInicial: 2));
      await adicionarIngrediente(tester, nome: 'Leite', qtd: '2', unidade: 'xícara');
      await tocar(tester, find.widgetWithText(TextButton, 'Adicionar'));
      expect(dialogoAberto, findsNothing);
      await deixarIoTerminar(tester);

      await tocar(tester, find.text('Adicionar Ingrediente'));
      await tocar(tester, find.widgetWithText(InputChip, 'xícara'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Descartar o que digitou?'), findsOneWidget);
      await tester.binding.handlePopRoute(); // "voltar" na pergunta = continuar editando
      await tester.pumpAndSettle();
      expect(find.text('Descartar o que digitou?'), findsNothing);
      expect(dialogoAberto, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      expect(dialogoAberto, findsNothing);
      expect(find.text('• 2 xícara de Leite'), findsOneWidget);
      expect(find.textContaining('• '), findsOneWidget, reason: 'nada novo entrou na lista');
    });
  });

  group('P10 "Continuar o rascunho?" (RN-017)', () {
    Directory comRascunho(Map<String, Object?> dados) {
      final dir = Directory.systemTemp.createTempSync('cad_p10_');
      addTearDown(() => _apagar(dir));
      _arquivoDaConta(dir, 'rascunho_receita.json').writeAsStringSync(jsonEncode(dados));
      return dir;
    }

    testWidgets('voltar do aparelho: abre vazio e mantém o rascunho', (tester) async {
      final dir = comRascunho({'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []});
      await abrir(tester, const Cadastro(), docs: dir);
      expect(find.text('Continuar o rascunho?'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await deixarIoTerminar(tester);

      expect(find.text('Continuar o rascunho?'), findsNothing);
      expect(find.text('Cadastro'), findsOneWidget, reason: 'o voltar fecha só a pergunta, não a tela');
      expect(find.text('Pudim'), findsNothing);
      expect(categoriaSelecionada(tester), isNull);
      expect(_arquivoDaConta(dir, 'rascunho_receita.json').existsSync(), isTrue);
    });

    testWidgets('depois do voltar, abrir de novo pergunta de novo', (tester) async {
      final dir = comRascunho({'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []});
      await abrir(tester, const Cadastro(), docs: dir);
      await tester.binding.handlePopRoute();
      await deixarIoTerminar(tester);

      await tester.pumpWidget(const SizedBox());
      await abrir(tester, const Cadastro(), docs: dir);
      expect(find.text('Continuar o rascunho?'), findsOneWidget);
    });

    testWidgets('toque fora não fecha a pergunta', (tester) async {
      final dir = comRascunho({'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []});
      await abrir(tester, const Cadastro(), docs: dir);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Continuar o rascunho?'), findsOneWidget);
    });

    testWidgets('"Continuar" traz a categoria do rascunho, não a da página de origem', (tester) async {
      final dir = comRascunho({'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []});
      await abrir(tester, const Cadastro(categoriaInicial: 1), docs: dir);
      await tester.tap(find.text('Continuar'));
      await deixarIoTerminar(tester);

      expect(find.text('Pudim'), findsOneWidget);
      expect(categoriaSelecionada(tester), 2);
    });

    testWidgets('voltar com origem Salgados: fica em Salgados, rascunho mantido', (tester) async {
      final dir = comRascunho({'nome': 'Pudim', 'categoriaId': 2, 'ingredientes': [], 'passos': []});
      await abrir(tester, const Cadastro(categoriaInicial: 1), docs: dir);
      await tester.binding.handlePopRoute();
      await deixarIoTerminar(tester);

      expect(categoriaSelecionada(tester), 1);
      expect(_arquivoDaConta(dir, 'rascunho_receita.json').existsSync(), isTrue);
    });

    testWidgets('rascunho só com ingredientes (sem nome) pergunta e restaura com vírgula', (tester) async {
      final dir = comRascunho({
        'nome': '',
        'categoriaId': null,
        'ingredientes': [
          {'nome': 'leite', 'quantidade': 1.5, 'unidadeMedida': 'xícara'},
        ],
        'passos': [],
      });
      await abrir(tester, const Cadastro(), docs: dir);
      expect(find.text('Continuar o rascunho?'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await deixarIoTerminar(tester);
      expect(find.text('• 1,5 xícara de leite'), findsOneWidget);
    });

    testWidgets('rascunho corrompido: não pergunta e não quebra a tela', (tester) async {
      final dir = Directory.systemTemp.createTempSync('cad_p10_');
      addTearDown(() => _apagar(dir));
      _arquivoDaConta(dir, 'rascunho_receita.json').writeAsStringSync('{"nome": "Pud');
      await abrir(tester, const Cadastro(), docs: dir);

      expect(tester.takeException(), isNull);
      expect(find.text('Continuar o rascunho?'), findsNothing);
      expect(find.text('Cadastro'), findsOneWidget);
    });
  });
}

// No Windows a gravação de unidades (sem await na tela) pode manter a pasta
// aberta ao fim do teste; a limpeza da pasta temporária é best-effort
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
