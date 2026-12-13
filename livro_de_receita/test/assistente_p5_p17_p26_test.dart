// Decisões do dono 2026-12-13:
// P5  — pergunta só de informação não muda o ingrediente atual (local e IA).
// P17 — "explica o anterior/próximo" no primeiro/último passo avisa sem mover.
// P26 — "repete o anterior/próximo" e "repete o passo N" só leem, sem mover.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];

  LocalRecipeInterpreter interpretador({int passo = 0, String? modo = RecipeAssistantModes.passos}) =>
      LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['farinha', 'ovos', 'leite'],
        instructions: passos,
        currentStepIndex: passo,
        mode: modo,
        lastResponse: 'Passo anterior lido.',
      ));

  group('P17 limites do explicar', () {
    test('primeiro passo: "explica o anterior" avisa e oferece repetir', () {
      final r = interpretador(passo: 0).interpret('explica o passo anterior');
      expect(r.responseText, contains('primeiro passo'));
      expect(r.responseText, contains('repita o passo 1'));
      expect(r.pendingAction, 'repeat_step');
      expect(r.stepIndex, 0);
      expect(r.mode, isNull);
    });

    test('último passo: "explica o próximo" avisa e oferece repetir', () {
      final r = interpretador(passo: 2).interpret('explica o próximo passo');
      expect(r.responseText, contains('último passo'));
      expect(r.pendingAction, 'repeat_step');
      expect(r.stepIndex, 2);
    });

    test('no meio: "explica o próximo" explica o passo seguinte sem mover', () {
      final r = interpretador(passo: 0).interpret('explica o próximo passo');
      expect(r.action, 'explain_step');
      expect(r.responseText, contains('passo 2'));
      expect(r.stepIndex, 0);
      expect(r.mode, isNull);
    });
  });

  group('P26 repetir só lê', () {
    test('"repete o anterior" lê o passo anterior sem mover', () {
      final r = interpretador(passo: 1).interpret('repete o passo anterior');
      expect(r.responseText, contains('Misture tudo'));
      expect(r.stepIndex, 1);
      expect(r.mode, isNull);
    });

    test('"repete o próximo" lê o passo seguinte sem mover', () {
      final r = interpretador(passo: 1).interpret('repete o próximo passo');
      expect(r.responseText, contains('Sirva quente'));
      expect(r.stepIndex, 1);
    });

    test('"repete o anterior" no primeiro passo avisa', () {
      final r = interpretador(passo: 0).interpret('repete o anterior');
      expect(r.responseText, contains('primeiro passo'));
      expect(r.stepIndex, 0);
    });

    test('"repete o 3" lê o passo 3 sem mover', () {
      final r = interpretador(passo: 0).interpret('repete o 3');
      expect(r.responseText, contains('Sirva quente'));
      expect(r.stepIndex, 0);
    });

    test('controle: "vai para o 3" continua navegando', () {
      final r = interpretador(passo: 0).interpret('vai para o 3');
      expect(r.stepIndex, 2);
    });

    test('controle: "próximo passo" continua avançando', () {
      final r = interpretador(passo: 0).interpret('próximo passo');
      expect(r.stepIndex, 1);
    });
  });

  group('P5 ingrediente atual', () {
    test('local: ação de informação não traz ingredientIndex', () {
      final r = interpretador(modo: RecipeAssistantModes.ingredientes).interpret('o que é untar?');
      expect(infoOnlyActions.contains(r.action), isTrue);
      expect(r.ingredientIndex, isNull);
    });

    test('IA: ação de informação com ingredientIndex é ignorada', () {
      final ctx = RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['farinha', 'ovos', 'leite'],
        instructions: passos,
        currentStepIndex: 0,
        mode: RecipeAssistantModes.ingredientes,
      );
      for (final action in infoOnlyActions) {
        final r = RecipeAssistantService.intentFromBackendJsonForTest(
          {'action': action, 'ingredientIndex': 2, 'responseText': 'ok'},
          context: ctx,
        );
        expect(r!.ingredientIndex, isNull, reason: action);
      }
    });

    test('IA (controle): next_ingredient continua mudando o ingrediente', () {
      final ctx = RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['farinha', 'ovos', 'leite'],
        instructions: passos,
        currentStepIndex: 0,
        mode: RecipeAssistantModes.ingredientes,
      );
      final r = RecipeAssistantService.intentFromBackendJsonForTest(
        {'action': 'next_ingredient', 'ingredientIndex': 2, 'responseText': 'ok'},
        context: ctx,
      );
      expect(r!.ingredientIndex, 2);
    });
  });

  group('P16/P18/P25 navegação', () {
    LocalRecipeInterpreter nav(String modo) => LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Bolo',
          ingredients: const ['farinha', 'ovos', 'leite'],
          instructions: passos,
          currentStepIndex: 1,
          mode: modo,
          ingredientChecked: [true, false, false],
          currentIngredientIndex: 1,
        ));

    for (final fala in ['qual o próximo?', 'o que faço depois?', 'o que eu faço em seguida?', 'e depois?']) {
      test('P16 no preparo "$fala" avança', () {
        final r = nav(RecipeAssistantModes.passos).interpret(fala);
        expect(r.action, 'next_step');
        expect(r.stepIndex, 2);
      });
    }

    test('P18 "o que faço agora?" lê o atual sem avançar', () {
      final r = nav(RecipeAssistantModes.passos).interpret('o que faço agora?');
      expect(r.action, 'current_step');
      expect(r.stepIndex, 1);
    });

    test('P16 separando ingredientes "o que faço depois?" não pula de passo', () {
      final r = nav(RecipeAssistantModes.ingredientes).interpret('o que faço depois?');
      expect(r.action, isNot('next_step'));
    });

    test('P25 próximo ingrediente e o que falta continuam navegação', () {
      final a = nav(RecipeAssistantModes.ingredientes).interpret('qual o próximo ingrediente?');
      expect(a.action, 'next_ingredient');
      expect(a.ingredientIndex, 1);
      final b = nav(RecipeAssistantModes.ingredientes).interpret('o que falta pegar?');
      expect(b.action, 'missing_ingredients');
      expect(b.ingredientIndex, 1);
      expect(infoOnlyActions.contains('next_ingredient'), isFalse);
      expect(infoOnlyActions.contains('missing_ingredients'), isFalse);
    });
  });
}
