// Lote de 2026-12-20 (DONO "pode corrigir" nas recomendações do analista): P4 temperatura
// do passo atual (RN-003) e T-283 "lê o próximo" separando ingredientes (RN-005).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  group('P4 temperatura no preparo (RN-003)', () {
    const passos = ['Pique a cebola.', 'Refogue a cebola.', 'Misture tudo.', 'Coloque na forma.', 'Asse a 180 graus por 30 minutos.'];
    LocalRecipeInterpreter em(int passo, {String? modo = RecipeAssistantModes.passos}) =>
        LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Torta de cebola',
          ingredients: const ['2 cebolas', 'farinha'],
          instructions: passos,
          currentStepIndex: passo,
          mode: modo,
        ));

    test('"qual a temperatura?" no passo 2: a receita não informa para o passo 2', () {
      final r = em(1).interpret('qual a temperatura?').responseText;
      expect(r, startsWith('A receita não informa a temperatura para o passo 2.'));
      expect(r, contains('Refogue a cebola'));
      expect(r, isNot(contains('180')));
    });

    test('"qual a temperatura do forno?" no passo 2: passo 5', () {
      expect(em(1).interpret('qual a temperatura do forno?').responseText,
          startsWith('O forno deve estar a 180 graus, no passo 5'));
    });

    test('"qual a temperatura para assar?" no passo 2: passo 5', () {
      expect(em(1).interpret('qual a temperatura para assar?').responseText, contains('180 graus'));
    });

    test('no passo 5: os graus do passo', () {
      expect(em(4).interpret('qual a temperatura?').responseText, startsWith('O forno deve estar a 180 graus, no passo 5'));
    });

    test('fora do preparo, sem "forno": como antes (forno da receita)', () {
      expect(em(0, modo: null).interpret('qual a temperatura?').responseText, contains('180 graus'));
    });
  });
  group('T-283 "lê o próximo" separando ingredientes (RN-005)', () {
    LocalRecipeInterpreter sep({List<bool> marcados = const [true, false, false], int atual = 0}) =>
        LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Bolo',
          ingredients: const ['1 xícara de leite', '2 xícaras de açúcar', '3 ovos'],
          instructions: const ['Misture tudo.', 'Leve ao forno por 30 minutos.'],
          currentStepIndex: 0,
          ingredientChecked: marcados,
          currentIngredientIndex: atual,
          mode: RecipeAssistantModes.ingredientes,
        ));

    for (final fala in ['lê o próximo', 'repete o próximo', 'fala o próximo']) {
      test('"$fala": lê o próximo ingrediente sem mover o indicador', () {
        final r = sep().interpret(fala);
        expect(r.responseText, 'O próximo ingrediente é 2 xícaras de açúcar.');
        expect(r.ingredientIndex, isNull);
        expect(r.responseText, isNot(contains('forno')));
      });
    }

    test('todos separados: mesma fala de "tudo pronto"', () {
      expect(sep(marcados: const [true, true, true]).interpret('lê o próximo').responseText,
          contains('já separou todos os ingredientes'));
    });

    test('T-367: "lê o próximo ingrediente, por favor" só lê', () {
      final r = sep().interpret('lê o próximo ingrediente, por favor');
      expect(r.responseText, 'O próximo ingrediente é 2 xícaras de açúcar.');
      expect(r.ingredientIndex, isNull);
    });

    for (final fala in ['lê o próximo ingrediente', 'repete o próximo ingrediente']) {
      test('T-367: cozinhando, "$fala" só lê o ingrediente (sem passo, sem mover)', () {
        final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Bolo',
          ingredients: const ['1 xícara de leite', '2 xícaras de açúcar', '3 ovos'],
          instructions: const ['Misture tudo.', 'Leve ao forno por 30 minutos.'],
          currentStepIndex: 0,
          ingredientChecked: const [true, false, false],
          currentIngredientIndex: 0,
          mode: RecipeAssistantModes.passos,
        )).interpret(fala);
        expect(r.responseText, 'O próximo ingrediente é 2 xícaras de açúcar.');
        expect(r.ingredientIndex, isNull);
        expect(r.responseText, isNot(contains('forno')));
      });
    }

    test('"lê o próximo passo" continua falando do passo', () {
      expect(sep().interpret('lê o próximo passo').responseText, isNot(contains('açúcar')));
    });

    test('"qual o próximo?" continua movendo (P25)', () {
      expect(sep().interpret('qual o próximo?').ingredientIndex, 1);
    });
  });
  group('T-378 "repete o ingrediente anterior" (RN-005)', () {
    LocalRecipeInterpreter em({int atual = 1, List<bool> marcados = const [true, false, false], String modo = RecipeAssistantModes.ingredientes}) =>
        LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Bolo',
          ingredients: const ['1 xícara de leite', '2 xícaras de açúcar', '3 ovos'],
          instructions: const ['Misture tudo.', 'Leve ao forno por 30 minutos.'],
          currentStepIndex: 1,
          ingredientChecked: marcados,
          currentIngredientIndex: atual,
          mode: modo,
        ));

    for (final fala in ['repete o ingrediente anterior', 'lê o ingrediente anterior', 'fala o ingrediente anterior', 'lê o anterior ingrediente']) {
      test('"$fala": lê o anterior sem mover', () {
        final r = em().interpret(fala);
        expect(r.responseText, 'O ingrediente anterior é 1 xícara de leite.');
        expect(r.ingredientIndex, isNull);
        expect(r.stepIndex, anyOf(isNull, 1));
      });
    }

    test('cozinhando: lê o ingrediente, não o passo anterior', () {
      final r = em(modo: RecipeAssistantModes.passos).interpret('repete o ingrediente anterior');
      expect(r.responseText, 'O ingrediente anterior é 1 xícara de leite.');
      expect(r.responseText, isNot(contains('Misture')));
    });

    test('conferência: "repete os ingredientes anteriores" lista os ingredientes, não lê o passo', () {
      final r = em(modo: RecipeAssistantModes.passos).interpret('repete os ingredientes anteriores');
      expect(r.responseText, startsWith('Os ingredientes são:'));
      expect(r.responseText, isNot(contains('Misture')));
    });

    test('no primeiro ingrediente: avisa', () {
      expect(em(atual: 0).interpret('repete o ingrediente anterior').responseText,
          'Você está no primeiro ingrediente, não tem ingrediente antes dele.');
    });

    test('todos separados (indicador no fim): lê o último', () {
      expect(em(atual: 3, marcados: const [true, true, true]).interpret('repete o ingrediente anterior').responseText,
          'O ingrediente anterior é 3 ovos.');
    });

    // T-387 / BUG-L72 (RN-005, DONO 2026-12-20, opção A confirmada)
    LocalRecipeInterpreter cozinhando(int passo) => LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Bolo',
          ingredients: const ['3 ovos', '1 xícara de leite', '2 xícaras de farinha'],
          instructions: const ['Bata os ovos com o leite.', 'Acrescente a farinha.', 'Leve ao forno por 30 minutos.'],
          currentStepIndex: passo,
          mode: RecipeAssistantModes.passos,
        ));

    for (final fala in ['repete o ingrediente do passo anterior', 'repete os ingredientes do passo anterior', 'repete o ingrediente da etapa anterior']) {
      test('T-387: "$fala" lista os ingredientes do passo anterior, sem mover', () {
        final r = cozinhando(1).interpret(fala);
        expect(r.responseText, 'O passo 1 usa 3 ovos e 1 xícara de leite.');
        expect(r.stepIndex, anyOf(isNull, 1));
        expect(r.ingredientIndex, isNull);
      });
    }

    test('T-387: passo anterior sem ingrediente da lista lê o passo', () {
      final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['3 ovos'],
        instructions: const ['Bata os ovos.', 'Preaqueça o forno.', 'Asse.'],
        currentStepIndex: 2,
        mode: RecipeAssistantModes.passos,
      )).interpret('repete o ingrediente do passo anterior');
      expect(r.responseText, 'O passo 2 não usa ingrediente da lista. Ele diz: Preaqueça o forno.');
    });

    test('T-387: no passo 1 não tem passo antes', () {
      expect(cozinhando(0).interpret('repete o ingrediente do passo anterior').responseText,
          startsWith('Você está no primeiro passo, não tem passo antes dele.'));
    });

    // T-387 passo N (DONO 2026-12-20, opção A vale para o passo N)
    for (final fala in [
      'quais os ingredientes do passo 1?',
      'repete os ingredientes do passo um',
      'lê os ingredientes do passo 1',
      'quais os ingredientes do primeiro passo?',
      'o que vai no passo 1?',
      'o que entra no passo 1?',
      'o que eu uso no passo 1?',
      'o que precisa no passo 1?',
      'o que o passo 1 usa?',
      'o que o primeiro passo leva?',
    ]) {
      test('T-387 passo N: "$fala" lista os ingredientes do passo 1, sem mover', () {
        for (final modo in [RecipeAssistantModes.passos, RecipeAssistantModes.ingredientes]) {
          final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
            title: 'Bolo',
            ingredients: const ['3 ovos', '1 xícara de leite', '2 xícaras de farinha'],
            instructions: const ['Bata os ovos com o leite.', 'Acrescente a farinha.', 'Leve ao forno por 30 minutos.'],
            currentStepIndex: 2,
            mode: modo,
          )).interpret(fala);
          expect(r.responseText, 'O passo 1 usa 3 ovos e 1 xícara de leite.', reason: modo);
          expect(r.action, 'ingredient_info', reason: modo);
          expect(r.stepIndex, anyOf(isNull, 2), reason: modo);
        }
      });
    }

    for (final caso in [('o que vai pro passo 1?', 2), ('o que vai pra etapa 1?', 2), ('o que vai pro próximo passo?', 0)]) {
      test('T-387 (DONO): "${caso.$1}" lista sem mover', () {
        final r = cozinhando(caso.$2).interpret(caso.$1);
        expect(r.responseText, 'O passo ${caso.$2 == 0 ? 2 : 1} usa ${caso.$2 == 0 ? '2 xícaras de farinha' : '3 ovos e 1 xícara de leite'}.');
        expect(r.stepIndex, anyOf(isNull, caso.$2));
      });
    }

    test('T-387: "vai pro passo 2" (ordem) ainda move', () {
      final r = cozinhando(0).interpret('vai pro passo 2');
      expect(r.action, 'go_to_step');
    });

    test('T-387 próximo passo: fora do preparo com todos concluídos → não há próximo', () {
      final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['3 ovos', '1 xícara de leite', '2 xícaras de farinha'],
        instructions: const ['Bata os ovos com o leite.', 'Acrescente a farinha.', 'Leve ao forno por 30 minutos.'],
        currentStepIndex: 2,
        instructionChecked: const [true, true, true],
        mode: RecipeAssistantModes.ingredientes,
      )).interpret('quais os ingredientes do próximo passo?');
      expect(r.responseText, startsWith('Você está no último passo, não tem passo depois dele.'));
      expect(r.responseText, contains('repita o passo 3'));
    });

    test('designer: todos marcados à mão com o marcador no passo 1 não oferece o passo errado', () {
      final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['3 ovos', '1 xícara de leite', '2 xícaras de farinha'],
        instructions: const ['Bata os ovos com o leite.', 'Acrescente a farinha.', 'Leve ao forno por 30 minutos.'],
        currentStepIndex: 0,
        instructionChecked: const [true, true, true],
        mode: RecipeAssistantModes.ingredientes,
      )).interpret('quais os ingredientes do próximo passo?');
      expect(r.responseText, 'Todos os passos já foram concluídos, não tem passo depois do último.');
      expect(r.pendingAction, isNull);
    });

    test('T-387 passo N: último passo sem ingrediente da lista lê o passo', () {
      expect(cozinhando(0).interpret('quais os ingredientes do último passo?').responseText,
          'O passo 3 não usa ingrediente da lista. Ele diz: Leve ao forno por 30 minutos.');
    });

    test('T-387 passo N: passo fora do intervalo oferece ler o atual', () {
      final r = cozinhando(0).interpret('quais os ingredientes do passo 7?');
      expect(r.responseText, 'Essa receita tem só 3 passos. Quer que eu leia o passo atual?');
      expect(r.pendingAction, 'current_step');
    });

    test('T-387 passo N: receita sem passos', () {
      final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['3 ovos'],
        instructions: const [],
        currentStepIndex: 0,
      )).interpret('quais os ingredientes do passo 2?');
      expect(r.responseText, 'Essa receita ainda não tem passos de preparo cadastrados.');
    });

    for (final fala in ['vai para o passo 2', 'vai para o passo 2 e lê os ingredientes']) {
      test('T-387 passo N: "$fala" ainda vai ao passo', () {
        final r = cozinhando(0).interpret(fala);
        expect(r.action, 'go_to_step');
        expect(r.stepIndex, 1);
      });
    }

    for (final fala in ['quais os ingredientes do passo três?', 'quais os ingredientes do terceiro passo?']) {
      test('T-387 passo N: "$fala" (extenso/ordinal)', () {
        expect(cozinhando(0).interpret(fala).responseText,
            'O passo 3 não usa ingrediente da lista. Ele diz: Leve ao forno por 30 minutos.');
      });
    }

    test('T-387 passo N: passo atual também lista, sem mover', () {
      final r = cozinhando(1).interpret('quais os ingredientes do passo 2?');
      expect(r.responseText, 'O passo 2 usa 2 xícaras de farinha.');
      expect(r.stepIndex, anyOf(isNull, 1));
    });

    test('T-387 passo N: receita de 1 passo fala no singular', () {
      final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: const ['3 ovos'],
        instructions: const ['Bata os ovos.'],
        currentStepIndex: 0,
        mode: RecipeAssistantModes.passos,
      )).interpret('quais os ingredientes do passo 4?');
      expect(r.responseText, 'Essa receita tem só 1 passo. Quer que eu leia o passo atual?');
    });

    // MÉDIO 1 (conferência 2026-12-20): "do começo" não é o passo 1
    for (final fala in ['lê os ingredientes do começo', 'quero recomeçar a separar os ingredientes']) {
      test('T-387 passo N: "$fala" não vira "ingredientes do passo 1"', () {
        expect(cozinhando(2).interpret(fala).responseText, isNot(startsWith('O passo 1 usa')));
      });
    }

    // MÉDIO 2 (conferência 2026-12-20): "repete o segundo ingrediente" é o ingrediente, não o passo
    for (final fala in ['repete o segundo ingrediente', 'lê o primeiro ingrediente']) {
      test('T-387 passo N: "$fala" não fala do passo', () {
        final r = cozinhando(2).interpret(fala);
        expect(r.responseText, isNot(startsWith('O passo')));
        expect(r.stepIndex, anyOf(isNull, 2));
      });
    }

    for (final fala in ['o que faço no passo 2?', 'o que é para fazer no passo 2?', 'explica o passo 2']) {
      test('T-387 passo N: "$fala" segue lendo o passo', () {
        expect(cozinhando(0).interpret(fala).responseText, contains('Acrescente a farinha'));
      });
    }

    test('T-387 passo N: "quanto de farinha vai no passo 2" segue sendo quantidade', () {
      expect(cozinhando(0).interpret('quanto de farinha vai no passo 2?').responseText, contains('2 xícaras de farinha'));
    });

    test('T-387 passo N: tempo do passo segue sendo tempo', () {
      expect(cozinhando(0).interpret('quanto tempo leva o passo 3?').responseText, contains('30 minutos'));
    });

    test('"repete o anterior" sem "ingrediente" segue no passo (P26)', () {
      expect(em(modo: RecipeAssistantModes.passos).interpret('repete o anterior').responseText, contains('Misture'));
    });
  });
  test('analista BAIXO 5: "qual a temperatura da cobertura?" sem fogo diz "a temperatura"', () {
    final i = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Bolo',
      ingredients: const ['chocolate'],
      instructions: const ['Bata a massa.', 'Para a cobertura, derreta o chocolate.'],
      currentStepIndex: 0,
      mode: RecipeAssistantModes.passos,
    ));
    expect(i.interpret('qual a temperatura da cobertura?').responseText,
        startsWith('A receita não informa a temperatura para o passo 2.'));
  });
}
