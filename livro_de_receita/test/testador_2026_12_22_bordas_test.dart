// Testador 2026-12-22: bordas do lote T-409 / T-387 / T-410 que ainda faltavam.
// - BUG-L79 (duas referências na mesma fala → vale a primeira) fora de "ingredientes", com "último" e "primeiro"
// - regressões de navegação (RN-005): "pula para o passo 3", "volta pro primeiro passo", "começar de novo"
// - "o que vai pro passo N" no modo ingredientes (DONO 2026-12-20: pergunta, não move)
// - fala nova do último passo (TEXTOS.md)
// - RN-025 / T-409: e-mail preenchido no login não reaparece depois de outro login
// - _askedNextStep (P16/P17) fora e dentro do preparo; _moveToStepOrder com frases mistas; foco da senha
// Só testes; não altera produção. Casos com skip: 'BUG-Lnn' documentam defeito aberto (docs/testes/RELATORIO.md).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/pages/login_page.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

const _ingredientes = [
  '1 xícara de açúcar',
  '100 gramas de manteiga',
  '3 ovos',
  '2 xícaras de farinha',
  '1 colher de fermento',
];
const _passos = [
  'Bata os ovos.',
  'Junte o açúcar e a manteiga.',
  'Acrescente a farinha e o fermento.',
  'Leve ao forno por 40 minutos.',
];
const _passo3 = 'O passo 3 usa 2 xícaras de farinha e 1 colher de fermento.';
const _passo4 = 'O passo 4 não usa ingrediente da lista. Ele diz: Leve ao forno por 40 minutos.';
const _foraDoIntervalo = 'Essa receita tem só 4 passos.';

LocalRecipeInterpreter _i({
  int passo = 0,
  String? modo = RecipeAssistantModes.passos,
  List<bool>? concluidos,
}) =>
    LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Bolo simples',
      ingredients: _ingredientes,
      instructions: _passos,
      currentStepIndex: passo,
      instructionChecked: concluidos,
      mode: modo,
    ));

void main() {
  // ------------------------------------------------ BUG-L79 fora de "ingredientes"
  group('RN-005 / BUG-L79: duas referências de passo numa fala de navegação → vale a primeira', () {
    final casos = <(String, int, int)>[
      // (fala, passo atual, passo esperado — índice 0)
      ('vai para o último passo e depois o 2', 0, 3),
      ('vai para o último passo e depois o passo 2', 0, 3),
      ('vai para o passo 2 e depois o último', 0, 1),
      ('vai para o primeiro passo e depois o último', 2, 0),
      ('vai para o último passo e depois o primeiro', 1, 3),
      ('pula para a etapa final e depois o passo 2', 0, 3),
      ('volta para o passo 1 e depois vai para o passo 3', 3, 0),
      ('vai para o segundo passo e depois o último', 0, 1),
      ('vai para o passo 3 ou para o passo 2', 0, 2),
    ];
    for (final (fala, atual, esperado) in casos) {
      test('"$fala" (no passo ${atual + 1}) → passo ${esperado + 1}', () {
        final r = _i(passo: atual).interpret(fala);
        expect(r.action, 'go_to_step', reason: r.responseText);
        expect(r.stepIndex, esperado, reason: r.responseText);
      });
    }
  });

  // ------------------------------------------------ regressões de navegação
  group('RN-005: regressões de navegação depois do T-387/T-410', () {
    final casos = <(String, int, int)>[
      ('pula para o passo 3', 0, 2),
      ('pula pro passo 3', 0, 2),
      ('vai pro passo 3', 0, 2),
      ('vai para o passo três', 0, 2),
      ('volta pro primeiro passo', 3, 0),
      ('volta para a primeira etapa', 2, 0),
      ('vai para o último passo', 0, 3),
      ('vai pra última etapa', 1, 3),
      ('vai para o passo 4', 0, 3),
    ];
    for (final (fala, atual, esperado) in casos) {
      test('"$fala" (no passo ${atual + 1}) → go_to_step passo ${esperado + 1}', () {
        final r = _i(passo: atual).interpret(fala);
        expect(r.action, 'go_to_step', reason: r.responseText);
        expect(r.stepIndex, esperado, reason: r.responseText);
      });
    }

    for (final fala in ['começar de novo', 'recomeçar', 'volta para o começo', 'do zero']) {
      test('"$fala" no passo 4 → volta ao passo 1', () {
        final r = _i(passo: 3).interpret(fala);
        expect(r.stepIndex, 0, reason: '${r.action}: ${r.responseText}');
      });
    }

    for (final fala in ['vai para o passo zero', 'pula para o passo 0', 'vai para a etapa zero']) {
      test('BUG-L78: "$fala" → fora do intervalo, não move', () {
        final r = _i(passo: 2).interpret(fala);
        expect(r.responseText, startsWith(_foraDoIntervalo));
        expect(r.stepIndex, 2);
        expect(r.action, isNot('go_to_step'));
      });
    }

    test('"vai para o passo 5" → fora do intervalo, não move', () {
      final r = _i(passo: 1).interpret('vai para o passo 5');
      expect(r.responseText, startsWith(_foraDoIntervalo));
      expect(r.stepIndex, 1);
    });

    test('"vai para o passo zero e depois o 2" → vale a primeira (zero) → fora do intervalo', () {
      final r = _i(passo: 2).interpret('vai para o passo zero e depois o 2');
      expect(r.responseText, startsWith(_foraDoIntervalo));
      expect(r.stepIndex, 2);
    });

    test('"começar do zero" não vira "passo zero" (fora do intervalo)', () {
      final r = _i(passo: 3).interpret('começar do zero');
      expect(r.responseText, isNot(startsWith(_foraDoIntervalo)));
      expect(r.stepIndex, 0);
    });

    test('"passo zero de açúcar na forma" ("passo" verbo) não vira referência de passo', () {
      final r = _i(passo: 1).interpret('passo zero de açúcar na forma?');
      expect(r.responseText, isNot(startsWith(_foraDoIntervalo)));
    });
  });

  // ------------------------------------------------ fala nova do último passo
  group('TEXTOS.md / RN-005: fala nova no último passo', () {
    const esperada = 'Você está no último passo, não tem passo depois dele. Quer que eu repita o passo 4?';
    // A ordem de avançar ("próximo passo", "qual o próximo passo?") no último passo segue com a fala de navegação
    // "Esse já é o último passo. Passo 4: ..." (comportamento anterior ao lote, igual ao "passo anterior" no passo 1)
    for (final fala in ['próximo passo', 'qual o próximo passo?', 'avança']) {
      test('navegação: "$fala" no último passo → não move e não usa a fala antiga', () {
        final r = _i(passo: 3).interpret(fala);
        expect(r.stepIndex, 3);
        expect(r.responseText, startsWith('Esse já é o último passo.'));
        expect(r.responseText.contains('Este é o último passo, não há próximo'), isFalse);
      });
    }

    for (final fala in ['quais os ingredientes do próximo passo?', 'o que vai no próximo passo?']) {
      test('"$fala" no último passo → fala exata, não move', () {
        final r = _i(passo: 3).interpret(fala);
        expect(r.responseText, esperada);
        expect(r.stepIndex, 3);
        expect(r.responseText.contains('Este é o último passo'), isFalse);
      });
    }

    test('"explica o próximo passo" no último passo → mesma fala nova', () {
      final r = _i(passo: 3).interpret('explica o próximo passo');
      expect(r.responseText, esperada);
    });
  });

  // ------------------------------------------------ "o que vai pro passo N" no modo ingredientes
  group('RN-005 (DONO 2026-12-20): "o que vai pro passo N" é pergunta, não ordem de mover', () {
    for (final fala in ['o que vai pro passo 3?', 'o que vai para o passo 3?', 'o que vai para passo 3', 'o que vai pra etapa 3?']) {
      test('modo ingredientes: "$fala" → lista o passo 3 sem mover nem mudar o modo', () {
        final r = _i(passo: 0, modo: RecipeAssistantModes.ingredientes).interpret(fala);
        expect(r.responseText, _passo3);
        expect(r.stepIndex, 0);
        expect(r.action, isNot('go_to_step'));
        expect(r.mode, anyOf(isNull, RecipeAssistantModes.ingredientes));
      });
      test('cozinhando no passo 1: "$fala" → lista o passo 3 sem mover', () {
        final r = _i(passo: 0).interpret(fala);
        expect(r.responseText, _passo3);
        expect(r.stepIndex, 0);
      });
    }

    test('"o que vai pro último passo?" → passo 4 sem ingrediente lê o texto', () {
      final r = _i(passo: 0, modo: RecipeAssistantModes.ingredientes).interpret('o que vai pro último passo?');
      expect(r.responseText, _passo4);
      expect(r.stepIndex, 0);
    });

    test('"o que vai pro passo 9?" → fora do intervalo, não move', () {
      final r = _i(passo: 0, modo: RecipeAssistantModes.ingredientes).interpret('o que vai pro passo 9?');
      expect(r.responseText, startsWith(_foraDoIntervalo));
      expect(r.stepIndex, 0);
    });

    test('BUG-L79: "quais os ingredientes do último passo e do primeiro?" → vale o último', () {
      final r = _i(passo: 1).interpret('quais os ingredientes do último passo e do primeiro?');
      expect(r.responseText, _passo4);
    });

    test('BUG-L79: "quais os ingredientes do primeiro passo e do último?" → vale o primeiro', () {
      final r = _i(passo: 1).interpret('quais os ingredientes do primeiro passo e do último?');
      expect(r.responseText, startsWith('O passo 1 usa'));
    });

    test('"vai pro passo 3" (sem "o que") continua movendo', () {
      final r = _i(passo: 0).interpret('vai pro passo 3');
      expect(r.action, 'go_to_step');
      expect(r.stepIndex, 2);
    });
  });

  // ------------------------------------------------ T-409: e-mail preenchido
  group('RN-025 / T-409: e-mail preenchido no login', () {
    setUp(() => avisoDoLogin.value = null);
    tearDown(() {
      avisoDoLogin.value = null;
      ReceitaRepository.desconectar();
    });

    Widget app(FakeAuthService auth, {List<String>? limpezas}) => MaterialApp(
          home: AuthGate(
            auth: auth,
            onSignedIn: (uid) async {},
            onSignedOut: () {},
            home: const Text('Tela inicial'),
            aoContaExcluida: (uid) async {
              limpezas?.add(uid);
              await auth.signOut();
            },
          ),
        );

    String campoEmail(WidgetTester tester) =>
        tester.widget<TextFormField>(find.byType(TextFormField).first).controller!.text;

    testWidgets('sessão de A recusada → e-mail de A; B entra e depois sai → campo vazio, sem e-mail de A',
        (tester) async {
      final auth = FakeAuthService(email: 'ana@exemplo.test')..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth));
      await tester.pumpAndSettle();
      auth.emitir('A');
      await tester.pumpAndSettle();
      expect(campoEmail(tester), 'ana@exemplo.test');

      auth
        ..sessaoFoiInvalidada = false
        ..email = 'bia@exemplo.test';
      await tester.enterText(find.byType(TextFormField).at(0), 'bia@exemplo.test');
      await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      auth.emitir('B');
      await tester.pumpAndSettle();
      expect(find.text('Tela inicial'), findsOneWidget);

      await auth.signOut();
      await tester.pumpAndSettle();
      expect(campoEmail(tester), isEmpty);
      expect(find.text('ana@exemplo.test'), findsNothing);
      expect(find.text(msgSessaoInvalida), findsNothing);
    });

    testWidgets('A entra de novo e depois sai normalmente → campo vazio (o preenchimento é de uma vez só)',
        (tester) async {
      final auth = FakeAuthService(email: 'ana@exemplo.test')..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth));
      await tester.pumpAndSettle();
      auth.emitir('A');
      await tester.pumpAndSettle();
      auth.sessaoFoiInvalidada = false;
      auth.emitir('A');
      await tester.pumpAndSettle();
      expect(find.text('Tela inicial'), findsOneWidget);
      await auth.signOut();
      await tester.pumpAndSettle();
      expect(campoEmail(tester), isEmpty);
    });

    testWidgets('conta excluída (não sessão) → e-mail NÃO é preenchido', (tester) async {
      final auth = FakeAuthService(email: 'ana@exemplo.test')..contaFoiExcluida = true;
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas: limpezas));
      await tester.pumpAndSettle();
      auth.emitir('A');
      await tester.pumpAndSettle();
      expect(limpezas, ['A']);
      expect(campoEmail(tester), isEmpty);
    });

    testWidgets('sessão recusada sem e-mail conhecido → campo vazio, sem erro', (tester) async {
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth));
      await tester.pumpAndSettle();
      auth.emitir('A');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(campoEmail(tester), isEmpty);
      expect(find.text(msgSessaoInvalida), findsOneWidget);
    });

    testWidgets('e-mail com caracteres especiais vem preenchido sem alteração', (tester) async {
      final auth = FakeAuthService(email: "o'brien+receitas@exemplo.com.br")..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth));
      await tester.pumpAndSettle();
      auth.emitir('A');
      await tester.pumpAndSettle();
      expect(campoEmail(tester), "o'brien+receitas@exemplo.com.br");
    });
  });

  // ------------------------------------------------ _askedNextStep (P16/P17)
  group('RN-005 P16/P17: "ingredientes do próximo passo" fora e dentro do preparo', () {
    const todos = [true, true, true, true];
    const ultimoPasso = 'Você está no último passo, não tem passo depois dele. Quer que eu repita o passo 4?';
    const todosConcluidos = 'Todos os passos já foram concluídos, não tem passo depois do último.';
    const fala = 'quais os ingredientes do próximo passo?';

    for (final modo in [null, RecipeAssistantModes.ingredientes]) {
      test('fora do preparo ($modo), nada concluído e marcador no 4 → passo 1 (P16), não move', () {
        final r = _i(passo: 3, modo: modo, concluidos: [false, false, false, false]).interpret(fala);
        expect(r.responseText, startsWith('O passo 1 usa'));
        expect(r.stepIndex, 3);
        expect(r.action, isNot('go_to_step'));
      });
      test('fora do preparo ($modo), só o passo 2 marcado à mão, marcador no 1 → passo atual (1)', () {
        final r = _i(passo: 0, modo: modo, concluidos: [false, true, false, false]).interpret(fala);
        expect(r.responseText, startsWith('O passo 1 usa'));
      });
      test('fora do preparo ($modo), todos concluídos, marcador no 2 → "todos concluídos", não oferece passo', () {
        final r = _i(passo: 1, modo: modo, concluidos: todos).interpret(fala);
        expect(r.responseText, todosConcluidos);
        expect(r.stepIndex, 1);
      });
      test('fora do preparo ($modo), todos concluídos, marcador no último → fala do último passo', () {
        final r = _i(passo: 3, modo: modo, concluidos: todos).interpret(fala);
        expect(r.responseText, ultimoPasso);
      });
      test('fora do preparo ($modo), lista de concluídos mais curta que os passos → não trata como "todos"', () {
        final r = _i(passo: 2, modo: modo, concluidos: [true, true, true]).interpret(fala);
        expect(r.responseText, startsWith('O passo 3 usa'));
      });
      test('fora do preparo ($modo), lista de concluídos mais longa (5 de 4), tudo marcado → "todos concluídos"', () {
        final r = _i(passo: 1, modo: modo, concluidos: [true, true, true, true, true]).interpret(fala);
        expect(r.responseText, todosConcluidos);
      });
    }

    test('no preparo, todos concluídos e marcador no 2 → passo 3 (atual + 1), ignora os concluídos', () {
      final r = _i(passo: 1, concluidos: todos).interpret(fala);
      expect(r.responseText, startsWith('O passo 3 usa'));
      expect(r.stepIndex, 1);
    });
    test('no preparo, nada concluído, no último: "repete o próximo passo" → fala do último passo', () {
      final r = _i(passo: 3, concluidos: [false, false, false, false]).interpret('repete o próximo passo');
      expect(r.responseText, ultimoPasso);
    });
    test('no preparo, todos concluídos, no 3: "explica a próxima etapa" explica o passo 4', () {
      final r = _i(passo: 2, concluidos: todos).interpret('explica a próxima etapa');
      expect(r.responseText, contains('Leve ao forno'));
      expect(r.stepIndex, 2);
    });
    test('fora do preparo, todos concluídos, marcador no 3: "explica a próxima etapa" → "todos concluídos"', () {
      final r = _i(passo: 2, modo: null, concluidos: todos).interpret('explica a próxima etapa');
      expect(r.responseText, todosConcluidos);
    });
  });

  // ------------------------------------------------ _moveToStepOrder com frases mistas
  group('RN-005 (conferência 2026-12-22 BAIXO 1): ordem de mover numa fala com "o que vai ..."', () {
    test('"vai pro passo 2 e o que vai no passo 3" (no 1) → vai ao passo 2 (primeira referência)', () {
      final r = _i(passo: 0).interpret('vai pro passo 2 e o que vai no passo 3');
      expect(r.action, 'go_to_step');
      expect(r.stepIndex, 1);
    });
    test('"o que vai no passo 3, vai lá" ("vai lá" não é ordem de passo) → só lista', () {
      final r = _i(passo: 1).interpret('o que vai no passo 3, vai lá');
      expect(r.responseText, _passo3);
      expect(r.stepIndex, 1);
    });
    test('"o que vai no próximo passo e vai pro próximo" (no 2) → avança ao 3', () {
      final r = _i(passo: 1).interpret('o que vai no próximo passo e vai pro próximo');
      expect(r.stepIndex, 2);
    });

    // BUG-L82: a ordem é reconhecida no resto da fala, mas o destino sai da fala inteira (1ª referência = a da pergunta)
    final destinoDaOrdem = <(String, int, int)>[
      ('volta pro passo anterior e me diz o que vai no passo 3', 1, 0),
      ('o que vai no passo 3? volta pro anterior', 1, 0),
      ('o que vai no passo 3 e pula pra etapa final', 1, 3),
      ('o que vai no passo 3 e segue pro passo 4', 1, 3),
      ('o que vai no passo 3 e depois vamos pro passo 1', 1, 0),
      ('o que vai no passo 3 vai pro passo 2', 0, 1),
    ];
    for (final (fala, atual, esperado) in destinoDaOrdem) {
      test('BUG-L82: "$fala" (no ${atual + 1}) → vai ao passo ${esperado + 1} (destino da ordem)', () {
        final r = _i(passo: atual).interpret(fala);
        final acoes = fala.contains('anterior') ? ['previous_step', 'go_to_step'] : ['go_to_step'];
        expect(acoes, contains(r.action), reason: r.responseText);
        expect(r.stepIndex, esperado, reason: r.responseText);
      });
    }

    test('BUG-L83: "o que leva pro forno no passo 4" ("leva pro forno" não é ordem) → lista o passo 4 sem mover', () {
      final r = _i(passo: 1).interpret('o que leva pro forno no passo 4');
      expect(r.responseText, _passo4);
      expect(r.stepIndex, 1);
    });

    test('não-regressão BUG-L82: "o que vai no passo 3" sozinho → só lista, não move', () {
      final r = _i(passo: 0).interpret('o que vai no passo 3');
      expect(r.responseText, _passo3);
      expect(r.stepIndex, 0);
    });
    test('não-regressão BUG-L83: "o que vai no forno" sem passo → não lista o passo nem move', () {
      final r = _i(passo: 1).interpret('o que vai no forno');
      expect(r.responseText, isNot(_passo3));
      expect(r.responseText, isNot(_passo4));
      expect(r.stepIndex, 1);
    });
  });

  // ------------------------------------------------ foco da senha / didUpdateWidget
  group('RN-025 / T-409: LoginPage emailInicial e foco da senha', () {
    setUp(() => avisoDoLogin.value = null);
    tearDown(() => avisoDoLogin.value = null);

    Widget pagina(FakeAuthService auth, String? email) =>
        MaterialApp(home: LoginPage(auth: auth, aviso: avisoDoLogin, emailInicial: email));

    String campoEmail(WidgetTester tester) =>
        tester.widget<TextFormField>(find.byType(TextFormField).first).controller!.text;
    bool senhaComFoco(WidgetTester tester) => tester
        .widget<EditableText>(find.descendant(
          of: find.widgetWithText(TextFormField, 'Senha'),
          matching: find.byType(EditableText),
        ))
        .focusNode
        .hasFocus;

    testWidgets('emailInicial chega com a tela já aberta (didUpdateWidget) → preenche e foca a senha',
        (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(pagina(auth, null));
      await tester.pumpAndSettle();
      expect(senhaComFoco(tester), isFalse);
      await tester.pumpWidget(pagina(auth, 'ana@exemplo.test'));
      await tester.pumpAndSettle();
      expect(campoEmail(tester), 'ana@exemplo.test');
      expect(senhaComFoco(tester), isTrue);
    });

    testWidgets('didUpdateWidget não sobrescreve o que a pessoa já digitou', (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(pagina(auth, null));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'bia@exemplo.test');
      await tester.pumpWidget(pagina(auth, 'ana@exemplo.test'));
      await tester.pumpAndSettle();
      expect(campoEmail(tester), 'bia@exemplo.test');
    });

    testWidgets('mesmo emailInicial reconstruído não repõe o e-mail apagado nem apaga a senha', (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(pagina(auth, 'ana@exemplo.test'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'segredo1');
      await tester.pumpWidget(pagina(auth, 'ana@exemplo.test'));
      await tester.pumpAndSettle();
      expect(campoEmail(tester), isEmpty);
      expect(find.text('segredo1'), findsOneWidget);
    });

    testWidgets('emailInicial vazio ("") não quebra e deixa o campo vazio', (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(pagina(auth, ''));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(campoEmail(tester), isEmpty);
    });

    testWidgets('e-mail preenchido + senha → Entrar usa o e-mail preenchido', (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(pagina(auth, 'ana@exemplo.test'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'senha123');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      expect(auth.chamadas, contains('signIn:ana@exemplo.test:senha123'));
    });

    testWidgets('sair da tela com o foco agendado não gera erro (mounted)', (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(pagina(auth, 'ana@exemplo.test'));
      await tester.pumpWidget(const MaterialApp(home: Text('outra tela')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
