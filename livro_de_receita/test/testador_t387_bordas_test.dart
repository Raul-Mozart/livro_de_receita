// Testador 2026-12-20: bordas de T-387 / BUG-L72 (RN-005, recomendação do analista
// PENDENTE DE CONFIRMAÇÃO): "repete o(s) ingrediente(s) do passo/etapa anterior".
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

const _ing = ['3 ovos', '1 xícara de leite', '2 xícaras de farinha'];
const _passos = ['Bata os ovos com o leite.', 'Acrescente a farinha.', 'Leve ao forno por 30 minutos.'];

void main() {
  RecipeAssistantIntent p(String fala, {List<String> ing = _ing, List<String> passos = _passos, String? modo, int passo = 1}) =>
      LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: ing,
        instructions: passos,
        currentStepIndex: passo,
        currentIngredientIndex: 1,
        mode: modo,
      )).interpret(fala);

  const modos = <String?>[null, RecipeAssistantModes.passos, RecipeAssistantModes.ingredientes];

  for (final m in modos) {
    group('T-387 [$m] (RN-005)', () {
      for (final fala in [
        'repete os ingredientes da etapa anterior',
        'repete os ingredientes do passo anterior por favor',
        'não ouvi os ingredientes do passo anterior',
      ]) {
        test('"$fala" lista os ingredientes do passo anterior sem mover', () {
          final r = p(fala, modo: m);
          expect(r.responseText, 'O passo 1 usa 3 ovos e 1 xícara de leite.');
          expect(r.action, 'ingredient_info');
          expect(r.ingredientIndex, isNull);
        });
      }

      test('passo atual além do fim é limitado ao último (anterior = penúltimo)', () {
        expect(p('repete o ingrediente do passo anterior', modo: m, passo: 9).responseText,
            'O passo 2 usa 2 xícaras de farinha.');
      });

      test('no passo 1: fala da P17, sem mover', () {
        final r = p('repete os ingredientes da etapa anterior', modo: m, passo: 0);
        expect(r.responseText, startsWith('Você está no primeiro passo, não tem passo antes dele.'));
      });

      test('receita sem ingredientes: lê o passo anterior', () {
        expect(p('repete o ingrediente do passo anterior', ing: const [], modo: m).responseText,
            'O passo 1 não usa ingrediente da lista. Ele diz: Bata os ovos com o leite.');
      });

      test('receita sem passos: avisa que não há passos', () {
        expect(p('repete o ingrediente do passo anterior', passos: const [], modo: m).responseText,
            'Essa receita ainda não tem passos de preparo cadastrados.');
      });

      test('"não entendi o ingrediente do passo anterior" explica o passo anterior (com ingredientes)', () {
        final r = p('não entendi o ingrediente do passo anterior', modo: m);
        expect(r.action, 'explain_step');
        expect(r.responseText, 'No passo 1: Bata os ovos com o leite. Para isso, use 3 ovos e 1 xícara de leite.');
      });

      test('_explainStep sem regressão: "explica o passo anterior"', () {
        expect(p('explica o passo anterior', modo: m, passo: 2).responseText,
            'No passo 2: Acrescente a farinha. Para isso, use 2 xícaras de farinha.');
      });

      test('T-378 sem regressão: "repete/lê o ingrediente anterior" lê o ingrediente da lista', () {
        expect(p('repete o ingrediente anterior', modo: m).responseText, 'O ingrediente anterior é 3 ovos.');
        expect(p('lê o ingrediente anterior', modo: m).responseText, 'O ingrediente anterior é 3 ovos.');
      });

      test('P26 sem regressão: "repete o anterior" e "repete o passo anterior" leem o passo', () {
        expect(p('repete o anterior', modo: m).responseText, 'O passo 1 é: Bata os ovos com o leite.');
        expect(p('repete o passo anterior', modo: m).responseText, 'O passo 1 é: Bata os ovos com o leite.');
      });

      test('BUG-L76: "repete o ingrediente do passo de antes" deve falar do passo, não da lista', () {
        expect(p('repete o ingrediente do passo de antes', modo: m).responseText,
            'O passo 1 usa 3 ovos e 1 xícara de leite.');
      });

      test('BUG-L75: "qual o ingrediente do passo anterior?" não deve mover o passo (RN-005)', () {
        final r = p('qual o ingrediente do passo anterior?', modo: m, passo: 2);
        expect(r.action, isNot('previous_step'));
        expect(r.responseText, contains('2 xícaras de farinha'));
      });
    });
  }
}
