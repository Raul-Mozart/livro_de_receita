// Testador 2026-12-20, lote BAIXOS: bordas de T-366 (RN-003), T-378 (RN-005) e
// T-369 / SEC-LB-03 (RN-013, ponto de milhar e "-0"). A importação "nome | qtd" (T-368)
// fica em cadastro_importacao_t368_bordas_test.dart (widget).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';
import 'package:livro_de_receita/models/quantidade.dart';

void main() {
  RecipeAssistantIntent p(String fala, List<String> ing, List<String> passos,
          {String? modo, int passo = 0, List<bool>? marcados, int atual = 0}) =>
      LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Bolo',
        ingredients: ing,
        instructions: passos,
        currentStepIndex: passo,
        ingredientChecked: marcados,
        currentIngredientIndex: atual,
        mode: modo,
      )).interpret(fala);

  group('T-366 bordas: ingrediente "em temperatura ambiente" (RN-003)', () {
    const ing = ['200 g de manteiga sem sal em temperatura ambiente', '3 ovos em temperatura ambiente', 'leite morno'];
    const passos = ['Bata a manteiga.', 'Junte os ovos.', 'Asse a 180 graus por 30 minutos.'];
    const modos = <String?>[null, RecipeAssistantModes.passos, RecipeAssistantModes.ingredientes];

    for (final m in modos) {
      test('[$m] manteiga e ovos: responde pelo ingrediente certo', () {
        expect(p('a manteiga é em temperatura ambiente?', ing, passos, modo: m, passo: 1).responseText,
            'A receita pede 200 gramas de manteiga sem sal em temperatura ambiente.');
        expect(p('os ovos são em temperatura ambiente?', ing, passos, modo: m, passo: 1).responseText,
            'A receita pede 3 ovos em temperatura ambiente.');
        expect(p('a manteiga precisa estar em temperatura ambiente?', ing, passos, modo: m, passo: 1).responseText,
            startsWith('A receita pede 200 gramas de manteiga'));
      });

      test('[$m] ingrediente sem "temperatura ambiente" (leite) não vira resposta de ingrediente', () {
        expect(p('o leite é em temperatura ambiente?', ing, passos, modo: m, passo: 1).responseText,
            isNot(startsWith('A receita pede')));
      });
    }

    test('passo explícito ("no passo 1") segue a P4 do passo', () {
      expect(p('a manteiga é em temperatura ambiente no passo 1?', ing, passos, passo: 1).responseText,
          startsWith('A receita não informa a temperatura para o passo 1.'));
    });

    test('BUG-L71: "o sal é em temperatura ambiente?" não deve responder com a "manteiga sem sal"', () {
      expect(p('o sal é em temperatura ambiente?', ing, passos, passo: 1).responseText, isNot(contains('manteiga')));
    });
  });

  group('T-378 bordas: "ingrediente anterior" (RN-005)', () {
    const ing = ['leite', 'açúcar', 'ovos', 'farinha'];
    const passos = ['Misture.', 'Asse.'];
    const modos = <String?>[null, RecipeAssistantModes.passos, RecipeAssistantModes.ingredientes];
    RecipeAssistantIntent em(String f, {String? modo, int atual = 2}) =>
        p(f, ing, passos, modo: modo, atual: atual, passo: 1, marcados: const [true, true, false, false]);

    for (final m in modos) {
      for (final f in [
        'repete o ingrediente de antes',
        'lê o ingrediente anterior para mim',
        'lê o ingrediente anterior por favor',
        'repete o ingrediente anterior de novo',
        'me fala o ingrediente anterior',
      ]) {
        test('[$m] "$f": lê o anterior (índice atual - 1) sem mover', () {
          final r = em(f, modo: m);
          expect(r.responseText, 'O ingrediente anterior é açúcar.');
          expect(r.ingredientIndex, isNull);
          expect(r.stepIndex, anyOf(isNull, 1));
        });
      }
    }

    test('indicador negativo ou zero: primeiro ingrediente', () {
      for (final a in [-1, 0]) {
        expect(em('repete o ingrediente anterior', atual: a).responseText,
            'Você está no primeiro ingrediente, não tem ingrediente antes dele.');
      }
    });

    test('indicador no fim ou muito além do fim: lê o último', () {
      for (final a in [4, 99]) {
        expect(em('repete o ingrediente anterior', atual: a).responseText, 'O ingrediente anterior é farinha.');
      }
    });

    test('"leia o ingrediente seguinte" continua lendo o próximo (T-367)', () {
      expect(em('leia o ingrediente seguinte').responseText, 'O próximo ingrediente é ovos.');
    });

    test('BUG-L72: "repete o ingrediente do passo anterior" não deve ler o ingrediente anterior da lista', () {
      expect(em('repete o ingrediente do passo anterior', modo: RecipeAssistantModes.passos).responseText,
          isNot('O ingrediente anterior é açúcar.'));
    }, skip: 'BUG-L72: "anterior" refere-se ao passo, mas o ramo T-378 vence por ter "ingrediente"');

    test('BUG-L73: "não entendi o ingrediente anterior" deve ler o ingrediente anterior, não explicar o passo', () {
      final r = em('não entendi o ingrediente anterior', modo: RecipeAssistantModes.ingredientes);
      expect(r.responseText, isNot(startsWith('No passo')));
    });
  });

  group('T-369 / SEC-LB-03 bordas (RN-013)', () {
    test('ponto de milhar e decimal nas bordas', () {
      expect(lerQuantidade(' 1.000 '), 1000);
      expect(lerQuantidade('100.000,0'), 100000);
      expect(lerQuantidade('01.000'), 1, reason: 'começa por 0: ponto decimal');
      expect(lerQuantidade('1.00'), 1);
    });

    test('acima do teto com milhar: mensagem de máximo', () {
      for (final t in ['100.000,5', '10.000.000']) {
        expect(lerQuantidade(t), isNull, reason: t);
        expect(erroQuantidade(t), 'A quantidade máxima é 100.000. Confira o número.', reason: t);
      }
    });

    test('formatos quebrados: inválidos com a mensagem de uso', () {
      for (final t in ['1.000,', '.5', '5.', ',5', '1 000', '1.000.5', '-.5', '١', '+1', '1e3']) {
        expect(lerQuantidade(t), isNull, reason: t);
        expect(erroQuantidade(t), startsWith('Use números'), reason: t);
      }
    });

    test('SEC-LB-03: zero negativo em todas as formas vira 0 sem sinal', () {
      for (final t in ['-0', '-0,0', '-0.000', '-00']) {
        final v = lerQuantidade(t);
        expect(v, 0, reason: t);
        expect(v!.isNegative, isFalse, reason: t);
      }
    });

    test('negativo com milhar: erro de negativo', () {
      expect(lerQuantidade('-1.000'), isNull);
      expect(erroQuantidade('-1.000'), 'A quantidade não pode ser negativa.');
    });

    test('número enorme (400 dígitos) não estoura: inválido', () {
      expect(lerQuantidade('1${'0' * 400}'), isNull);
      expect(lerQuantidade('0' * 400), 0);
    });
  });
}
