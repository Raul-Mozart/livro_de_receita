// Reteste do commit ce0b74c (2026-12-13): bordas dos BUG-L20..L24 que não
// tinham teste. RN-003 (P4 fogo), RN-004 x RN-002 (P15 aviso), RN-005 (P16,
// P17, P25, P26 navegação). Testes com `skip: 'BUG-L..'` documentam defeitos
// abertos (ver docs/testes/RELATORIO.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

const _passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];
const _aviso = 'Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro.';

LocalRecipeInterpreter _em({
  List<String> ingredientes = const ['farinha', 'ovos', 'leite'],
  List<String> passos = _passos,
  int passo = 0,
  String? modo = RecipeAssistantModes.passos,
  List<bool>? feitos,
}) =>
    LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Teste',
      ingredients: ingredientes,
      instructions: passos,
      currentStepIndex: passo,
      mode: modo,
      instructionChecked: feitos,
    ));

void main() {
  _l29NoPreparo();
  group('BUG-L20/L21 reteste: fogo do passo certo (RN-003, P4)', () {
    const passos = [
      'Refogue a cebola em fogo médio.',
      'Junte o arroz e mexa.',
      'Leve ao forno a 180 graus por 20 minutos.',
      'Para a cobertura, derreta o chocolate em fogo baixo.',
    ];
    LocalRecipeInterpreter em(int passo) =>
        _em(ingredientes: const ['cebola', 'arroz', 'chocolate'], passos: passos, passo: passo);

    for (final fala in ['fogo médio ou alto?', 'posso abaixar o fogo?', 'diminuo o fogo?', 'fogo forte?']) {
      test('BUG-L20 passo 1: "$fala" responde o fogo médio do passo 1', () {
        final r = em(0).interpret(fala);
        expect(r.responseText, contains('Use fogo médio no passo 1'));
        expect(r.responseText, isNot(contains('passo 4')));
        expect(r.stepIndex, 0);
      });
      test('BUG-L20 passo 2 (sem fogo): "$fala" diz que não informa', () {
        final r = em(1).interpret(fala);
        expect(r.responseText, contains('não informa o fogo para o passo 2'));
        expect(r.responseText, isNot(contains('baixo no passo')));
      });
      test('BUG-L21 passo de forno: "$fala" responde só os graus do passo 3', () {
        final r = em(2).interpret(fala);
        expect(r.responseText, startsWith('O passo 3 não usa fogo: o forno deve estar a 180 graus.'));
        expect(r.responseText, isNot(contains('médio')));
        expect(r.responseText, isNot(contains('fogo baixo')));
      });
    }

    test('nome do ingrediente continua escolhendo o passo: "é fogo alto no chocolate?" -> passo 4', () {
      final r = em(0).interpret('é fogo alto no chocolate?');
      expect(r.responseText, contains('Use fogo baixo no passo 4'));
      expect(r.stepIndex, 0, reason: 'pergunta não move (RN-005)');
    });

    // P4 (DONO 2026-12-20): sem "forno", "qual a temperatura?" no preparo fala do passo atual
    test('"qual a temperatura?" responde o passo atual; "do forno" responde o forno', () {
      expect(em(0).interpret('qual a temperatura?').responseText, startsWith('Use fogo médio no passo 1'));
      for (final s in [0, 1, 3]) {
        expect(em(s).interpret('qual a temperatura do forno?').responseText, contains('180 graus'));
      }
    });
  });

  group('BUG-L22 reteste e termos novos do aviso (RN-004 x RN-002, P15)', () {
    String fala(String passo, [String f = 'o que faço agora?']) =>
        _em(ingredientes: const ['x'], passos: [passo]).interpret(f).responseText;

    for (final passo in [
      'Asse a carne moída.',
      'Cozinhe o frango moído.',
      'Asse o pernil suíno.',
      'Leve as asas ao forno.',
      'Esquente o frango no microondas.',
    ]) {
      test('"$passo" recebe o aviso uma vez', () {
        expect(_aviso.allMatches(fala(passo)).length, 1);
      });
    }

    for (final passo in [
      'Polvilhe canela moída e asse.',
      'Cozinhe o arroz com pimenta-do-reino moída.',
      'Ferva a água.',
      'Frite o peixe.',
    ]) {
      test('sem aviso: "$passo"', () => expect(fala(passo), isNot(contains(_aviso))));
    }

    test('BUG-L22 "explica o próximo" e "lê o anterior" com frango: aviso uma vez', () {
      final i = _em(
        ingredientes: const ['frango'],
        passos: const ['Frite o frango.', 'Corte a cebola.', 'Asse o frango por 40 minutos.'],
        passo: 1,
      );
      expect(_aviso.allMatches(i.interpret('explica o próximo').responseText).length, 1);
      expect(_aviso.allMatches(i.interpret('lê o anterior').responseText).length, 1);
    });
  });

  group('BUG-L24 reteste: variações de "lê/fala o próximo/anterior" (RN-005, P26)', () {
    for (final fala in ['me lê o próximo', 'fala pra mim o próximo passo', 'leia a próxima etapa']) {
      test('"$fala" no passo 2 lê o passo 3 sem mover', () {
        final r = _em(passo: 1).interpret(fala);
        expect(r.action, 'explain_step');
        expect(r.responseText, contains('Sirva quente'));
        expect(r.stepIndex, 1);
      });
    }

    test('P17 limite: "lê o anterior" no passo 1 usa o texto novo e não move', () {
      final r = _em(passo: 0).interpret('lê o anterior');
      expect(r.responseText, startsWith('Você está no primeiro passo, não tem passo antes dele.'));
      expect(r.stepIndex, 0);
    });

    test('P17 limite: "lê o próximo" no último passo não move', () {
      final r = _em(passo: 2).interpret('lê o próximo');
      expect(r.responseText, contains('último passo'));
      expect(r.stepIndex, 2);
    });

    test('controle: ordens "próximo" e "e depois?" no preparo continuam avançando', () {
      expect(_em(passo: 1).interpret('próximo').stepIndex, 2);
      expect(_em(passo: 1).interpret('e depois?').stepIndex, 2);
    });
  });

  group('BUG-L23 reteste: separando ingredientes (RN-005, P16 x P25)', () {
    LocalRecipeInterpreter ing() => _em(modo: RecipeAssistantModes.ingredientes);

    for (final fala in ['qual o próximo?', 'próximo', 'qual o próximo ingrediente?']) {
      test('P25 "$fala" continua sendo o próximo ingrediente', () {
        final r = ing().interpret(fala);
        expect(r.action, 'next_ingredient');
        expect(r.mode, isNot(RecipeAssistantModes.passos));
      });
    }

    for (final fala in ['o que eu faço em seguida?', 'o que tem depois?']) {
      test('"$fala" lê o passo 1 e não muda o modo', () {
        final r = ing().interpret(fala);
        expect(r.responseText, contains('Misture tudo'));
        expect(r.mode, isNot(RecipeAssistantModes.passos));
      });
    }

    test('receita aberta (sem modo), passo 2 atual e passo 1 concluído: "qual o próximo passo?" lê o passo 2', () {
      final r = _em(modo: null, passo: 1, feitos: const [true, false, false]).interpret('qual o próximo passo?');
      expect(r.responseText, contains('Leve ao forno'));
      expect(r.stepIndex, 1);
      expect(r.mode, isNot(RecipeAssistantModes.passos));
    });

    // BUG-L26 (MÉDIO): "qual a próxima etapa?" e "qual o passo seguinte?" não
    // casam com a regra nova (exige "o" antes de "próximo") e mudam para o preparo
    for (final fala in ['qual a próxima etapa?', 'qual o passo seguinte?']) {
      test('BUG-L26 separando ingredientes: "$fala" só lê, sem mudar para o preparo', () {
        final r = ing().interpret(fala);
        expect(r.action, isNot('next_step'));
        expect(r.mode, isNot(RecipeAssistantModes.passos));
      });
    }

    // BUG-L27 (MÉDIO, já registrado em REGRAS.md como "Falta" da P16):
    // receita aberta sem modo, "qual o próximo?" pula o passo 1
    test('BUG-L27 receita aberta (sem modo), nada concluído: "qual o próximo?" lê o passo 1 sem mover', () {
      final r = _em(modo: null, passo: 0).interpret('qual o próximo?');
      expect(r.responseText, contains('Misture tudo'));
      expect(r.stepIndex, 0);
      expect(r.mode, isNot(RecipeAssistantModes.passos));
    }); // BUG-L27 corrigido em 09c3d44

    // BUG-L28 (BAIXO, lacuna já registrada em REGRAS.md P26): fora do preparo,
    // "lê o próximo" lê o passo 2 (atual + 1) em vez do passo 1; separando
    // ingredientes, "fala o anterior" responde sobre passos
    test('BUG-L28 separando ingredientes, nada concluído: "lê o próximo" não lê o passo 2', () {
      final r = ing().interpret('lê o próximo');
      expect(r.responseText, isNot(contains('Leve ao forno')));
      expect(r.responseText, startsWith('O próximo ingrediente é'));
      expect(r.mode, isNot(RecipeAssistantModes.passos));
    }); // BUG-L28 corrigido em 09c3d44; T-283 (2026-12-20): lê o próximo ingrediente

    test('BUG-L29 "o que vem em seguida?" fora do preparo é entendido', () {
      final r = _em(modo: null).interpret('o que vem em seguida?');
      expect(r.action, isNot('general'));
    });
  });
}

// BUG-L29 no preparo: "o que vem em seguida?" avança (P16)
void _l29NoPreparo() {
  test('BUG-L29 no preparo: "o que vem em seguida?" avança', () {
    final r = LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'T', ingredients: const ['x'], instructions: const ['A.', 'B.', 'C.'],
      currentStepIndex: 0, mode: RecipeAssistantModes.passos,
    )).interpret('o que vem em seguida?');
    expect(r.stepIndex, 1);
  });
}
