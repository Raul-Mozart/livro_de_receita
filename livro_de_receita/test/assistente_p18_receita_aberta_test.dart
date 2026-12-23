// P18 (DONO 2026-12-22, RN-005): com a receita só aberta (sem modo), "o que faço agora?"
// lê o passo (o 1º enquanto nenhum foi concluído) com a mesma fala, sem mover nem começar
// o preparo. Separando ingredientes, segue "Agora é separar os ingredientes...".
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];

  LocalRecipeInterpreter em({String? modo, int atual = 0, List<bool>? feitos, List<bool>? separados}) =>
      LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['farinha', 'ovos', 'leite'],
        instructions: passos,
        currentStepIndex: atual,
        mode: modo,
        ingredientChecked: separados ?? [false, false, false],
        instructionChecked: feitos ?? [false, false, false],
      ));

  for (final fala in ['o que faço agora?', 'o que eu faço?', 'e agora, o que faço?', 'me perdi']) {
    test('receita só aberta, nada concluído: "$fala" lê o passo 1 e não muda o modo', () {
      final r = em().interpret(fala);
      expect(r.responseText, startsWith('Passo 1: Misture tudo.'));
      expect(r.mode, isNull, reason: 'a tela continua na receita');
      expect(RecipeAssistantService.infoOnlyActions, contains(r.action), reason: 'não mexe no preparo');
    });
  }

  test('receita só aberta com o passo 1 concluído e o 2 guardado: lê o passo 2 sem mudar o modo', () {
    final r = em(atual: 1, feitos: [true, false, false]).interpret('o que faço agora?');
    expect(r.responseText, startsWith('Passo 2: Leve ao forno por 30 minutos.'));
    expect(r.mode, isNull);
    expect(RecipeAssistantService.infoOnlyActions, contains(r.action));
  });

  test('receita só aberta, nada concluído, índice guardado diferente de 0: lê o passo 1', () {
    final r = em(atual: 2).interpret('o que faço agora?');
    expect(r.responseText, startsWith('Passo 1:'));
  });

  test('separando ingredientes com faltas: fala de separar, sem mover', () {
    final r = em(modo: RecipeAssistantModes.ingredientes, separados: [true, false, false]).interpret('o que faço agora?');
    expect(r.responseText, startsWith('Agora é separar os ingredientes. Ainda falta: ovos'));
    expect(r.action, 'current_step');
  });

  test('no preparo: segue lendo o passo atual no modo passos (P18 de 2026-12-13)', () {
    final r = em(modo: RecipeAssistantModes.passos, atual: 1, feitos: [true, false, false]).interpret('o que faço agora?');
    expect(r.action, 'current_step');
    expect(r.stepIndex, 1);
    expect(r.mode, RecipeAssistantModes.passos);
  });
}
