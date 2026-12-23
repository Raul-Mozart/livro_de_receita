// Testador 2026-12-20: bordas do T-387 "ingredientes do passo N" (RN-005, REGRAS.md bloco
// "Ingredientes do passo N lista sem mover"). Só testes; não altera produção.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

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
const _passo2 = 'O passo 2 usa 1 xícara de açúcar e 100 gramas de manteiga.';
const _passo4 = 'O passo 4 não usa ingrediente da lista. Ele diz: Leve ao forno por 40 minutos.';

LocalRecipeInterpreter _i({int passo = 0, String? modo = RecipeAssistantModes.passos, List<String> passos = _passos}) =>
    LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Bolo simples',
      ingredients: _ingredientes,
      instructions: passos,
      currentStepIndex: passo,
      mode: modo,
    ));



void main() {
  group('T-387 bordas: formas de citar o passo (RN-005)', () {
    for (final fala in [
      'quais os ingredientes do passo dois?',
      'quais os ingredientes do segundo passo?',
      'quais os ingredientes da segunda etapa?',
      'quais os ingredientes da etapa 2?',
      'quais são os ingredientes da etapa dois?',
      'ingredientes do passo número 2',
      'qual ingrediente vai no passo 2?',
      'o que vai na etapa 2?',
      'o que vai na segunda etapa?',
      'o que é que vai no passo 2?',
      'o que eu uso no segundo passo?',
      'o que a etapa 2 usa?',
      'o que o segundo passo leva?',
      'QUAIS OS INGREDIENTES DO PASSO 2?!',
      'Quais os ingredientes do passo 2? 🍰',
    ]) {
      for (final modo in [RecipeAssistantModes.passos, RecipeAssistantModes.ingredientes]) {
        test('"$fala" ($modo) lista o passo 2 sem mover', () {
          final r = _i(passo: 0, modo: modo).interpret(fala);
          expect(r.responseText, _passo2);
          expect(r.action, 'ingredient_info');
          expect(r.stepIndex, anyOf(isNull, 0));
          expect(r.ingredientIndex, isNull);
        });
      }
    }

    for (final fala in [
      'quais os ingredientes do último passo?',
      'quais os ingredientes da última etapa?',
      'o que vai no último passo?',
      'o que vai na última etapa?',
      'quais os ingredientes do passo final?',
    ]) {
      test('"$fala" lista (ou lê) o último passo sem mover', () {
        final r = _i(passo: 1).interpret(fala);
        expect(r.responseText, _passo4);
        expect(r.stepIndex, anyOf(isNull, 1));
      });
    }

    test('N = passo atual: mesma fala, sem texto especial', () {
      expect(_i(passo: 1).interpret('quais os ingredientes do passo 2?').responseText, _passo2);
    });

    test('passo com 2 ingredientes que não são os da ordem da lista', () {
      final r = _i(passo: 0).interpret('o que vai no passo 3?').responseText;
      expect(r, startsWith('O passo 3 usa '));
      expect(r, contains('2 xícaras de farinha'));
      expect(r, contains('1 colher de fermento'));
      expect(r, isNot(contains('ovos')));
    });
  });

  group('T-387 bordas: "por favor" e cortesia', () {
    for (final fala in [
      'por favor, quais os ingredientes do passo 2?',
      'quais os ingredientes do passo 2, por favor?',
      'me fala os ingredientes do passo 2 por favor',
      'o que vai no passo 2 por favor?',
      'você pode me dizer o que vai no passo 2?',
    ]) {
      test('"$fala" lista o passo 2', () {
        expect(_i(passo: 0).interpret(fala).responseText, _passo2);
      });
    }
  });

  group('T-387 bordas: duas referências na mesma fala → a primeira', () {
    for (final caso in [
      ('quais os ingredientes do passo 2 e do passo 3?', 2, false),
      ('ingredientes dos passos 2 e 3', 2, false),
      ('quais os ingredientes do passo 3 e do 2?', 3, false),
      ('quais os ingredientes do segundo passo e do passo 3?', 2, true),
      ('quais os ingredientes do último passo e do passo 2?', 4, true),
    ]) {
      test('"${caso.$1}" responde o passo ${caso.$2}', () {
        expect(_i(passo: 0).interpret(caso.$1).responseText, startsWith('O passo ${caso.$2} '));
      });
    }
  });

  group('T-387 bordas: fora do intervalo e números estranhos', () {
    test('"passo zero" oferece ler o atual', () {
      final r = _i(passo: 0).interpret('quais os ingredientes do passo zero?');
      expect(r.responseText, 'Essa receita tem só 4 passos. Quer que eu leia o passo atual?');
      expect(r.pendingAction, 'current_step');
      expect(r.stepIndex, anyOf(isNull, 0));
    });

    test('"passo 0" oferece ler o atual', () {
      expect(_i(passo: 0).interpret('quais os ingredientes do passo 0?').responseText,
          'Essa receita tem só 4 passos. Quer que eu leia o passo atual?');
    });

    test('"passo 5" numa receita de 4', () {
      expect(_i(passo: 0).interpret('o que vai no passo 5?').responseText,
          'Essa receita tem só 4 passos. Quer que eu leia o passo atual?');
    });

    test('número enorme não quebra', () {
      expect(() => _i(passo: 0).interpret('quais os ingredientes do passo 99999999999999999999?'), returnsNormally);
    });

    test('receita de 1 passo: "tem só 1 passo."', () {
      expect(_i(passo: 0, passos: const ['Misture tudo.']).interpret('quais os ingredientes do passo 3?').responseText,
          'Essa receita tem só 1 passo. Quer que eu leia o passo atual?');
    });

    test('fala enorme não quebra e ainda responde', () {
      final fala = 'quais os ingredientes do passo 2 ${'blá ' * 2000}';
      expect(_i(passo: 0).interpret(fala).responseText, _passo2);
    });
  });

  group('T-387 bordas: "próximo passo" (DONO 2026-12-20)', () {
    test('"ingredientes do próximo passo" no passo 1 → passo 2', () {
      expect(_i(passo: 0).interpret('quais os ingredientes do próximo passo?').responseText, _passo2);
    });
    test('"ingredientes do próximo passo" no último → não há próximo', () {
      expect(_i(passo: 3).interpret('quais os ingredientes do próximo passo?').responseText,
          startsWith('Você está no último passo, não tem passo depois dele.'));
    });
    for (final fala in ['o que vai no próximo passo?', 'quais os ingredientes da próxima etapa?', 'ingredientes do passo seguinte']) {
      test('"$fala" no passo 1 → lista o passo 2, sem mover', () {
        final r = _i(passo: 0).interpret(fala);
        expect(r.responseText, _passo2);
        expect(r.stepIndex, anyOf(isNull, 0));
      });
    }
    test('fora do preparo (P16): nada concluído → passo 1', () {
      expect(_i(passo: 0, modo: RecipeAssistantModes.ingredientes).interpret('quais os ingredientes do próximo passo?').responseText,
          'O passo 1 usa 3 ovos.');
    });
    test('"lê o próximo passo" (sem ingrediente) segue lendo o passo', () {
      expect(_i(passo: 0).interpret('lê o próximo passo').responseText, contains('Junte o açúcar'));
    });
  });

  group('T-387: "mostra/abre os ingredientes do passo N" só lista (DONO 2026-12-20)', () {
    for (final fala in ['mostra os ingredientes do passo 2', 'abre os ingredientes do passo 2', 'me mostre os ingredientes da etapa 2']) {
      test('"$fala" lista sem mover', () {
        final r = _i(passo: 0).interpret(fala);
        expect(r.responseText, _passo2);
        expect(r.stepIndex, anyOf(isNull, 0));
      });
    }
    test('"mostra o passo 2" sem ingrediente segue como antes (não vira lista)', () {
      expect(_i(passo: 0).interpret('mostra o passo 2').responseText, isNot(_passo2));
    });
  });

  group('T-387 bordas: o que NÃO pode virar lista', () {
    for (final fala in ['o que precisa fazer no passo 3?', 'o que eu preciso fazer no passo 3?', 'o que tenho que fazer no passo 3?']) {
      test('"$fala" lê o passo 3', () {
        final r = _i(passo: 0).interpret(fala).responseText;
        expect(r, contains('Acrescente a farinha'));
        expect(r, isNot(startsWith('O passo 3 usa')));
      });
    }

    test('"desmarca o passo 2" não vira lista', () {
      final r = _i(passo: 2).interpret('desmarca o passo 2');
      expect(r.action, isNot('ingredient_info'));
      expect(r.responseText, isNot(contains(' usa ')));
    });

    test('"desmarca os ingredientes do passo 2" não vira lista', () {
      final r = _i(passo: 2).interpret('desmarca os ingredientes do passo 2');
      expect(r.responseText, isNot(startsWith('O passo 2 usa')));
    });

    test('"marca o passo 2" não vira lista', () {
      expect(_i(passo: 2).interpret('marca o passo 2').responseText, isNot(startsWith('O passo 2 usa')));
    });

    test('"vai para o passo 3 e lê os ingredientes" vai ao passo 3', () {
      final r = _i(passo: 0).interpret('vai para o passo 3 e lê os ingredientes');
      expect(r.action, 'go_to_step');
      expect(r.stepIndex, 2);
    });

    test('"volta pro passo 2" vai ao passo 2', () {
      final r = _i(passo: 3).interpret('volta pro passo 2');
      expect(r.action, 'go_to_step');
      expect(r.stepIndex, 1);
    });

    test('"quanto de açúcar vai no passo 2" é quantidade', () {
      expect(_i(passo: 0).interpret('quanto de açúcar vai no passo 2?').responseText, contains('1 xícara de açúcar'));
    });

    test('"qual a temperatura do passo 4" não é lista', () {
      expect(_i(passo: 0).interpret('qual a temperatura do passo 4?').responseText, isNot(startsWith('O passo 4 não usa')));
    });

    test('"me fala sobre os ingredientes do passo 2" ("sobre" contém "abre") lista', () {
      expect(_i(passo: 0).interpret('me fala sobre os ingredientes do passo 2').responseText, _passo2);
    });
  });

  group('T-387 bordas: "quantos ingredientes tem o passo 2"', () {
    test('responde sobre o passo 2 sem mover (lista ou contagem)', () {
      final r = _i(passo: 0).interpret('quantos ingredientes tem o passo 2?');
      expect(r.responseText, anyOf(_passo2, contains('2 ingredientes')));
      expect(r.stepIndex, anyOf(isNull, 0));
    });
  });

  group('T-387 não-regressão', () {
    test('"qual o próximo?" cozinhando no passo 1 avança e lê o passo 2 (P16)', () {
      final r = _i(passo: 0).interpret('qual o próximo?');
      expect(r.action, 'next_step');
      expect(r.responseText, contains('Junte o açúcar'));
      expect(r.responseText, isNot(startsWith('O passo 2 usa')));
    });

    test('"vai pro 2" cozinhando vai ao passo 2', () {
      final r = _i(passo: 0).interpret('vai pro 2');
      expect(r.action, 'go_to_step');
      expect(r.stepIndex, 1);
    });

    test('"vai para o 2" cozinhando vai ao passo 2', () {
      final r = _i(passo: 0).interpret('vai para o 2');
      expect(r.action, 'go_to_step');
      expect(r.stepIndex, 1);
    });

    for (final modo in [RecipeAssistantModes.passos, RecipeAssistantModes.ingredientes, null]) {
      test('"o que vai na receita?" ($modo) lista todos os ingredientes, não um passo', () {
        final r = _i(passo: 1, modo: modo).interpret('o que vai na receita?').responseText;
        expect(r, isNot(startsWith('O passo')));
        expect(r, contains('açúcar'));
        expect(r, contains('fermento'));
      });
    }

    test('"quais os ingredientes?" sem passo lista a receita', () {
      final r = _i(passo: 1).interpret('quais os ingredientes?').responseText;
      expect(r, isNot(startsWith('O passo')));
      expect(r, contains('farinha'));
    });

    test('"passo um pouco de manteiga na forma" não é referência de passo', () {
      expect(_i(passo: 0).interpret('passo um pouco de manteiga na forma, quais os ingredientes?').responseText,
          isNot(startsWith('O passo 1 ')));
    });

    test('repetição (duplo clique): mesma fala duas vezes dá a mesma resposta', () {
      final i = _i(passo: 0);
      final a = i.interpret('o que vai no passo 2?');
      final b = i.interpret('o que vai no passo 2?');
      expect(b.responseText, a.responseText);
      expect(b.stepIndex, a.stepIndex);
    });
  });

  group('T-387 reteste (BUG-L80, MÉDIOs do analista)', () {
    test('BUG-L80: "ingredientes dos passos 2 e 3" lista o passo 2 sem mover', () {
      final r = _i(passo: 0).interpret('ingredientes dos passos 2 e 3');
      expect(r.responseText, _passo2);
      expect(r.action, isNot('go_to_step'));
    });
    test('MÉDIO 1: "lê os ingredientes do começo" não vira passo 1', () {
      final r = _i(passo: 2).interpret('lê os ingredientes do começo');
      expect(r.responseText, isNot(startsWith('O passo 1')));
    });
    test('MÉDIO 2: "repete o segundo ingrediente" não fala do passo 2', () {
      final r = _i(passo: 0).interpret('repete o segundo ingrediente');
      expect(r.responseText, isNot(startsWith('O passo 2')));
      expect(r.responseText, isNot(startsWith('Passo 2')));
    });
  });
}
