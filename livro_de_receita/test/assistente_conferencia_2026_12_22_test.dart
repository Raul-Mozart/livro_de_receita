// Conferência do analista 2026-12-22 (RN-005):
// - BAIXO 1: numa fala com "o que vai/leva ...", a ordem de ir a um passo ainda vence (move)
// - BAIXO 2: "repete/lê/explica o próximo" fora do preparo segue a P16 (passo 1 sem nada concluído; senão o atual)
// - MÉDIO antigo (2026-12-13): receita só aberta, "qual o próximo?" e "e depois?" leem o passo 1 sem mover
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

const _ing = ['3 ovos', '1 xícara de leite', '2 xícaras de farinha', '1 colher de fermento'];
const _pas = ['Bata os ovos com o leite.', 'Acrescente a farinha.', 'Junte o fermento.', 'Leve ao forno por 30 minutos.'];

RecipeAssistantIntent _r(String fala, {int passo = 0, String? modo, List<bool> chk = const [false, false, false, false]}) =>
    LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Bolo',
      ingredients: _ing,
      instructions: _pas,
      currentStepIndex: passo,
      instructionChecked: chk,
      mode: modo,
    )).interpret(fala);

void main() {
  group('MÉDIO 2026-12-13: receita só aberta, pergunta lê o passo 1 sem mover', () {
    for (final fala in ['qual o próximo?', 'e depois?', 'qual o próximo passo?', 'o que vem depois?', 'repete o próximo']) {
      test('"$fala"', () {
        final r = _r(fala);
        expect(r.responseText, 'O passo 1 é: Bata os ovos com o leite.');
        expect(r.stepIndex, 0);
        expect(r.mode, isNull);
      });
    }

    test('a ordem "próximo" continua começando o preparo no passo 1', () {
      final r = _r('próximo');
      expect(r.action, 'next_step');
      expect(r.stepIndex, 0);
      expect(r.mode, RecipeAssistantModes.passos);
    });
  });

  group('BAIXO 2: "repete/lê/explica o próximo" fora do preparo segue a P16', () {
    test('receita só aberta, nada concluído: "explica o próximo passo" explica o passo 1', () {
      final r = _r('explica o próximo passo');
      expect(r.responseText, startsWith('No passo 1: Bata os ovos com o leite.'));
      expect(r.stepIndex, 0);
      expect(r.mode, isNull);
    });

    test('separando ingredientes, passo 1 concluído e marcador no 2: "repete o próximo passo" lê o passo 2', () {
      final r = _r('repete o próximo passo', passo: 1, modo: RecipeAssistantModes.ingredientes, chk: const [true, false, false, false]);
      expect(r.responseText, 'O passo 2 é: Acrescente a farinha.');
      expect(r.stepIndex, 1);
      expect(r.mode, isNull);
    });

    test('separando ingredientes, passo 1 concluído: "explica o próximo passo" explica o passo 2', () {
      final r = _r('explica o próximo passo', passo: 1, modo: RecipeAssistantModes.ingredientes, chk: const [true, false, false, false]);
      expect(r.responseText, startsWith('No passo 2: Acrescente a farinha.'));
      expect(r.stepIndex, 1);
    });

    test('receita só aberta, passo 1 concluído: "lê o próximo passo" lê o passo 2', () {
      final r = _r('lê o próximo passo', passo: 1, chk: const [true, false, false, false]);
      expect(r.responseText, 'O passo 2 é: Acrescente a farinha.');
    });

    test('todos concluídos, marcador no passo 1: "explica o próximo passo" não oferece passo errado', () {
      final r = _r('explica o próximo passo', chk: const [true, true, true, true]);
      expect(r.responseText, 'Todos os passos já foram concluídos, não tem passo depois do último.');
      expect(r.pendingAction, isNull);
    });

    test('todos concluídos, marcador no último: "repete o próximo passo" avisa o limite (P17)', () {
      final r = _r('repete o próximo passo', passo: 3, chk: const [true, true, true, true]);
      expect(r.responseText, 'Você está no último passo, não tem passo depois dele. Quer que eu repita o passo 4?');
      expect(r.stepIndex, 3);
    });

    test('no preparo nada muda: "repete o próximo passo" no passo 2 lê o passo 3', () {
      final r = _r('repete o próximo passo', passo: 1, modo: RecipeAssistantModes.passos, chk: const [true, false, false, false]);
      expect(r.responseText, 'O passo 3 é: Junte o fermento.');
      expect(r.stepIndex, 1);
    });
  });

  group('BAIXO 1: ordem de ir ao passo vence a pergunta "o que vai ..."', () {
    for (final fala in ['vai pro passo 3 e me diz o que vai no passo 3', 'me diz o que vai no passo 3 e vai pro passo 3']) {
      test('"$fala" vai ao passo 3', () {
        final r = _r(fala, passo: 1, modo: RecipeAssistantModes.passos);
        expect(r.action, 'go_to_step');
        expect(r.stepIndex, 2);
      });
    }

    for (final fala in ['o que vai no passo 3', 'o que vai pro passo 3']) {
      test('"$fala" só lista (DONO 2026-12-20)', () {
        final r = _r(fala, passo: 1, modo: RecipeAssistantModes.passos);
        expect(r.responseText, 'O passo 3 usa 1 colher de fermento.');
        expect(r.stepIndex, 1);
      });
    }

    test('"o que leva a próxima etapa" só lista (BUG-L81)', () {
      final r = _r('o que leva a próxima etapa', passo: 1, modo: RecipeAssistantModes.passos);
      expect(r.responseText, 'O passo 3 usa 1 colher de fermento.');
      expect(r.stepIndex, 1);
    });

    test('"o que vai no passo 2 e leva pro forno" não é ordem de passo: só lista', () {
      final r = _r('o que vai no passo 2 e leva pro forno', modo: RecipeAssistantModes.passos);
      expect(r.responseText, 'O passo 2 usa 2 xícaras de farinha.');
      expect(r.stepIndex, 0);
    });
  });
}
