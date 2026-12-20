// Reteste T-367 / BUG-L65 (RN-005, commit 29c0ad2): "lê/repete o próximo ingrediente" só lê.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

LocalRecipeInterpreter ctx(String mode, {List<String> ing = const ['1 xícara de leite', '2 xícaras de açúcar', '3 ovos'], int passo = 0}) =>
    LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Bolo',
      ingredients: ing,
      instructions: const ['Misture tudo.', 'Leve ao forno por 30 minutos.'],
      currentStepIndex: passo,
      ingredientChecked: ing.isEmpty ? const [] : List.generate(ing.length, (i) => i == 0),
      currentIngredientIndex: 0,
      mode: mode,
    ));

void main() {
  for (final mode in [RecipeAssistantModes.passos, RecipeAssistantModes.ingredientes]) {
    for (final f in ['lê o próximo ingrediente', 'repete o próximo ingrediente', 'leia o próximo ingrediente pra mim']) {
      test('RN-005 T-367 [$mode] "$f": só lê, sem mover indicador nem passo', () {
        final r = ctx(mode).interpret(f);
        expect(r.responseText, contains('açúcar'));
        expect(r.responseText, isNot(contains('forno')));
        expect(r.ingredientIndex, isNull);
        expect(r.stepIndex, 0);
      });
    }
  }
  test('RN-005 separando: "lê o próximo, por favor" só lê', () {
    final r = ctx(RecipeAssistantModes.ingredientes).interpret('lê o próximo, por favor');
    expect(r.responseText, contains('açúcar'));
    expect(r.ingredientIndex, isNull);
  });
  test('P26 "lê o próximo passo" no preparo lê o passo sem avançar', () {
    final r = ctx(RecipeAssistantModes.passos).interpret('lê o próximo passo');
    expect(r.responseText, contains('forno'));
    expect(r.stepIndex, 0);
  });
  test('P25 "qual o próximo ingrediente?" ainda move', () {
    final r = ctx(RecipeAssistantModes.ingredientes).interpret('qual o próximo ingrediente?');
    expect(r.responseText, contains('açúcar'));
    expect(r.ingredientIndex, 1);
  });
  test('P16 "qual o próximo?" no preparo ainda avança', () {
    final r = ctx(RecipeAssistantModes.passos).interpret('qual o próximo?');
    expect(r.stepIndex, 1);
  });
  test('Receita sem ingredientes: "lê o próximo ingrediente" não inventa nem quebra', () {
    final r = ctx(RecipeAssistantModes.passos, ing: const []).interpret('lê o próximo ingrediente');
    expect(r.responseText, isNotEmpty);
    expect(r.responseText, isNot(contains('forno')));
    expect(r.stepIndex, 0);
  });
}
