// Falas de borda das decisões de 2026-12-13 que podem regredir (assistente local).
// P4  (RN-003): fogo de um passo que não informa -> "não informa", nunca o de outro passo.
// P15 (RN-004 x RN-002): aviso de cozimento de ave, carne moída ou porco, uma vez só.
// P16/P18 (RN-005): no preparo "o que faço depois/em seguida" avança; "agora" lê o atual;
//                   fora do preparo, só lê (não muda passo nem modo).
// P26 (RN-005): "repete/lê o anterior/próximo" só lê, sem mover.
// RN-013 (P7/P8/P23): o interpretador entende "1,5 xícara de leite", "sal a gosto", "2 ovos".
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';
import 'package:livro_de_receita/models/quantidade.dart';

LocalRecipeInterpreter _em({
  required List<String> ingredientes,
  required List<String> passos,
  int passo = 0,
  String? modo = RecipeAssistantModes.passos,
}) =>
    LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Teste',
      ingredients: ingredientes,
      instructions: passos,
      currentStepIndex: passo,
      mode: modo,
    ));

int _ocorrencias(String texto, String trecho) => trecho.allMatches(texto).length;

void main() {
  _correcoesConferencia();
  _receitaSoAberta();
  group('P4 fogo no preparo (RN-003)', () {
    const passos = [
      'Refogue a cebola em fogo médio.',
      'Junte o arroz e mexa.',
      'Leve ao forno a 180 graus por 20 minutos.',
      'Para a cobertura, derreta o chocolate em fogo baixo.',
    ];
    LocalRecipeInterpreter em(int passo) =>
        _em(ingredientes: const ['cebola', 'arroz', 'chocolate'], passos: passos, passo: passo);

    for (final fala in ['em que fogo?', 'qual a intensidade do fogo?', 'qual o fogo desse passo?']) {
      test('passo sem fogo: "$fala" diz que não informa e não cita outro passo', () {
        final r = em(1).interpret(fala);
        expect(r.responseText, contains('não informa o fogo para o passo 2'));
        expect(r.responseText, isNot(contains('médio')));
        expect(r.responseText, isNot(contains('baixo')));
        expect(r.stepIndex, 1);
      });
    }

    test('"qual o fogo do arroz?" de outro passo: responde o passo do arroz (sem fogo)', () {
      final r = em(0).interpret('qual o fogo do arroz?');
      expect(r.responseText, contains('não informa o fogo para o passo 2'));
      expect(r.responseText, isNot(contains('médio')));
    });

    test('"que fogo uso pro chocolate?" responde o passo do chocolate', () {
      final r = em(0).interpret('que fogo uso pro chocolate?');
      expect(r.responseText, contains('fogo baixo'));
      expect(r.responseText, isNot(contains('médio')));
    });

    // BUG-L20: palavras de intensidade ("baixo", "alto") casam com o texto do passo 4
    for (final fala in ['fogo alto ou baixo?', 'é fogo baixo?']) {
      test('BUG-L20 passo com fogo médio: "$fala" responde o fogo do passo atual', () {
        final r = em(0).interpret(fala);
        expect(r.responseText, contains('médio'));
        expect(r.responseText, isNot(contains('passo 4')));
      });
    }

    // BUG-L21: passo de forno (180 graus, sem fogo) cita o fogo dos passos 1 e 4
    for (final fala in ['qual o fogo?', 'posso aumentar o fogo?']) {
      test('BUG-L21 passo de forno: "$fala" não cita o fogo de outro passo', () {
        final r = em(2).interpret(fala);
        expect(r.responseText, isNot(contains('fogo médio')));
        expect(r.responseText, isNot(contains('fogo baixo')));
      });
    }
  });

  group('P15 aviso de cozimento (RN-004)', () {
    const aviso = 'Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro.';

    String falaNoPasso(String passo, {String fala = 'o que faço agora?'}) =>
        _em(ingredientes: const ['x'], passos: [passo]).interpret(fala).responseText;

    test('carne moída refogada recebe aviso', () {
      expect(falaNoPasso('Refogue a carne moída.'), contains(aviso));
    });
    test('lombo de porco assado recebe aviso', () {
      expect(falaNoPasso('Asse o lombo de porco por 1 hora.'), contains(aviso));
    });
    for (final passo in [
      'Grelhe a picanha por 5 minutos.',
      'Frite os ovos.',
      'Cozinhe o camarão.',
      'Asse o peixe por 20 minutos.',
      'Sirva com linguiça calabresa.',
      'Tempere o frango com sal.',
    ]) {
      test('sem aviso: "$passo"', () => expect(falaNoPasso(passo), isNot(contains(aviso))));
    }

    test('"o que faço agora?" e "lê todos os passos": aviso uma vez por passo', () {
      final i = _em(
        ingredientes: const ['frango'],
        passos: const ['Corte o frango.', 'Frite o frango por 10 minutos.'],
        passo: 1,
      );
      expect(_ocorrencias(i.interpret('o que faço agora?').responseText, aviso), 1);
      expect(_ocorrencias(i.interpret('lê todos os passos').responseText, aviso), 1);
    });

    // BUG-L22: _explainStep escreve o aviso duas vezes
    for (final fala in ['explica esse passo', 'repete o passo 2', 'lê o passo 2', 'qual o passo 2?']) {
      test('BUG-L22 "$fala": aviso exatamente uma vez', () {
        final i = _em(
          ingredientes: const ['frango'],
          passos: const ['Corte o frango.', 'Frite o frango por 10 minutos.'],
          passo: 1,
        );
        expect(_ocorrencias(i.interpret(fala).responseText, aviso), 1);
      });
    }

    // BUG-L25 (RN-004, DONO 2026-12-20 na recomendação do analista): "desligue o fogo" com ave
    // no mesmo passo mantém o aviso de conferência (lado seguro)
    test('BUG-L25 "Desligue o fogo e junte o frango desfiado": mantém o aviso', () {
      expect(falaNoPasso('Desligue o fogo e junte o frango desfiado.'), contains(aviso));
    });
  });

  group('P16/P18 navegação no preparo (RN-005)', () {
    const passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];
    LocalRecipeInterpreter em(int passo, {String? modo = RecipeAssistantModes.passos}) =>
        _em(ingredientes: const ['farinha', 'ovos', 'leite'], passos: passos, passo: passo, modo: modo);

    for (final fala in ['e em seguida?', 'e em seguida', 'o que faço depois disso?', 'o que fazer depois?', 'o que faço em seguida?']) {
      test('preparo: "$fala" avança um passo', () {
        final r = em(0).interpret(fala);
        expect(r.action, 'next_step');
        expect(r.stepIndex, 1);
      });
    }

    test('P18 "o que eu faço agora?" lê o atual sem avançar', () {
      final r = em(1).interpret('o que eu faço agora?');
      expect(r.action, 'current_step');
      expect(r.stepIndex, 1);
      expect(r.responseText, contains('Leve ao forno'));
    });

    test('último passo: "o que faço depois?" não passa do fim', () {
      final r = em(2).interpret('o que faço depois?');
      expect(r.stepIndex, 2);
      expect(r.responseText, contains('último passo'));
    });

    // BUG-L23: "depois disso" (regra antiga) avança mesmo fora do preparo
    for (final fala in ['o que faço depois disso?', 'o que fazer depois disso?']) {
      test('BUG-L23 separando ingredientes: "$fala" não entra no preparo', () {
        final r = em(0, modo: RecipeAssistantModes.ingredientes).interpret(fala);
        expect(r.action, isNot('next_step'));
        expect(r.mode, isNot(RecipeAssistantModes.passos));
        expect(r.stepIndex, 0);
      });
    }

    test('BUG-L23 fora do preparo (sem modo): "o que faço depois disso?" só lê, não move', () {
      final r = em(1, modo: null).interpret('o que faço depois disso?');
      expect(r.stepIndex, 1);
    });

    test('separando ingredientes: "o que faço em seguida?" não pula de passo', () {
      final r = em(0, modo: RecipeAssistantModes.ingredientes).interpret('o que faço em seguida?');
      expect(r.action, isNot('next_step'));
      expect(r.stepIndex, 0);
    });
  });

  group('P26 ler o anterior/próximo só lê (RN-005)', () {
    const passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];
    LocalRecipeInterpreter em(int passo) =>
        _em(ingredientes: const ['farinha', 'ovos', 'leite'], passos: passos, passo: passo);

    for (final fala in ['repita o próximo', 'lê de novo o próximo']) {
      test('"$fala" lê o passo 3 sem mover', () {
        final r = em(1).interpret(fala);
        expect(r.responseText, contains('Sirva quente'));
        expect(r.stepIndex, 1);
      });
    }

    test('"repita o anterior" lê o passo 1 sem mover', () {
      final r = em(1).interpret('repita o anterior');
      expect(r.responseText, contains('Misture tudo'));
      expect(r.stepIndex, 1);
    });

    // BUG-L24: só "repete/repita" foi tratado; "lê/leia/fala" ainda navegam
    for (final fala in ['lê o próximo', 'leia o próximo passo', 'fala o próximo']) {
      test('BUG-L24 "$fala" lê o passo 3 sem mover', () {
        final r = em(1).interpret(fala);
        expect(r.responseText, contains('Sirva quente'));
        expect(r.stepIndex, 1);
        expect(r.action, isNot('next_step'));
      });
    }
    for (final fala in ['lê o anterior', 'leia o passo anterior']) {
      test('BUG-L24 "$fala" lê o passo 1 sem mover', () {
        final r = em(1).interpret(fala);
        expect(r.responseText, contains('Misture tudo'));
        expect(r.stepIndex, 1);
        expect(r.action, isNot('previous_step'));
      });
    }

    test('controle: "passo anterior" sozinho continua voltando', () {
      expect(em(1).interpret('passo anterior').stepIndex, 0);
    });

    test('"fala o passo 3" e "lê o passo 3" leem sem mover', () {
      expect(em(0).interpret('fala o passo 3').stepIndex, 0);
      expect(em(0).interpret('lê o passo 3').responseText, contains('Sirva quente'));
    });

    test('controle: "leva para o passo 3" continua navegando', () {
      expect(em(0).interpret('leva para o passo 3').stepIndex, 2);
    });
  });

  group('RN-013 interpretador lê o texto novo do ingrediente (P7/P8/P23)', () {
    // Mesmo texto que a tela de detalhes passa ao assistente
    final ingredientes = [
      textoDoIngrediente(nome: 'leite', quantidade: 1.5, unidade: 'xícara'),
      textoDoIngrediente(nome: 'sal', quantidade: 0, unidade: ''),
      textoDoIngrediente(nome: 'ovos', quantidade: 2, unidade: ''),
      textoDoIngrediente(nome: 'farinha de trigo', quantidade: 200, unidade: 'gramas'),
      textoDoIngrediente(nome: 'fermento', quantidade: 0.5, unidade: 'colher de sopa'),
    ];
    const passos = ['Misture o leite, os ovos e a farinha de trigo.', 'Tempere com sal e junte o fermento.'];
    LocalRecipeInterpreter em() =>
        _em(ingredientes: ingredientes, passos: passos, modo: RecipeAssistantModes.ingredientes);

    test('textos de entrada', () {
      expect(ingredientes, [
        '1,5 xícara de leite',
        'sal a gosto',
        '2 ovos',
        '200 gramas de farinha de trigo',
        '0,5 colher de sopa de fermento',
      ]);
    });

    for (final fala in ['quanto de leite?', 'quanto leite vai?', 'quantas xícaras de leite?']) {
      test('"$fala" -> 1 xícara e meia', () {
        final r = em().interpret(fala);
        expect(r.action, 'ingredient_info');
        expect(r.responseText, contains('1 xícara e meia de leite'));
        expect(r.responseText, isNot(contains('5 xícara')));
      });
    }

    test('"quanto de sal?" -> a gosto', () {
      expect(em().interpret('quanto de sal?').responseText, contains('a gosto'));
    });
    test('"quantos ovos?" -> 2 ovos, sem "de ovos"', () {
      final t = em().interpret('quantos ovos?').responseText;
      expect(t, contains('2 ovos'));
      expect(t, isNot(contains('de ovos')));
    });
    test('"quanto de farinha?" -> nome composto inteiro', () {
      expect(em().interpret('quanto de farinha?').responseText, contains('200 gramas de farinha de trigo'));
    });
    test('"quanto de fermento?" -> meia colher de sopa', () {
      expect(em().interpret('quanto de fermento?').responseText, contains('meia colher de sopa de fermento'));
    });
    test('lista de ingredientes fala tudo sem "0,5" nem "1,5" cru', () {
      final t = em().interpret('quais os ingredientes?').responseText;
      expect(t, contains('1 xícara e meia de leite'));
      expect(t, contains('sal a gosto'));
      expect(t, isNot(contains('1,5')));
      expect(t, isNot(contains('0,5')));
    });
    test('pergunta de quantidade não muda o ingrediente atual (P5)', () {
      expect(em().interpret('quanto de leite?').ingredientIndex, isNull);
    });
  });
}

// Correções da conferência do analista (2026-12-13): MÉDIO 2 e 4, ALTO-1
void _correcoesConferencia() {
  group('P4 passo de forno (MÉDIO 2)', () {
    test('"qual o fogo?" no passo de forno responde só os graus do passo', () {
      final r = _em(
        ingredientes: const ['cebola'],
        passos: const ['Refogue em fogo médio.', 'Leve ao forno a 180 graus.'],
        passo: 1,
      ).interpret('qual o fogo?');
      expect(r.responseText, contains('180 graus'));
      expect(r.responseText, isNot(contains('médio')));
    });
  });

  group('P15 termos novos (MÉDIO 4)', () {
    const aviso = 'Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro.';
    for (final passo in [
      'Asse a costela suína por 2 horas.',
      'Grelhe as coxas por 20 minutos.',
      'Frite as asinhas até dourar.',
      'Asse as codornas.',
      'Refogue o patinho moído.',
      'Ferva o frango por 30 minutos.',
      'Leve o frango ao micro-ondas por 5 minutos.',
    ]) {
      test('"$passo" recebe aviso', () {
        final r = _em(ingredientes: const ['x'], passos: [passo]).interpret('o que faço agora?');
        expect(r.responseText, contains(aviso));
      });
    }
    test('"pimenta moída" sem carne não recebe aviso', () {
      final r = _em(ingredientes: const ['x'], passos: const ['Cozinhe o arroz com pimenta moída.'])
          .interpret('o que faço agora?');
      expect(r.responseText, isNot(contains(aviso)));
    });
  });

  group('P16 fora do preparo só lê (ALTO-1)', () {
    const passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];
    for (final fala in ['qual o próximo passo?', 'o que vem depois?', 'o que faço depois?']) {
      test('separando ingredientes: "$fala" lê o passo 1 sem mudar o modo', () {
        final r = _em(ingredientes: const ['farinha'], passos: passos, modo: RecipeAssistantModes.ingredientes)
            .interpret(fala);
        expect(r.responseText, contains('Misture tudo'));
        expect(r.action, isNot('next_step'));
        expect(r.mode, isNot(RecipeAssistantModes.passos));
        expect(r.stepIndex, 0);
      });
    }
    test('controle: separando ingredientes, a ordem "próximo passo" ainda começa o preparo', () {
      final r = _em(ingredientes: const ['farinha'], passos: passos, modo: RecipeAssistantModes.ingredientes)
          .interpret('próximo passo');
      expect(r.mode, RecipeAssistantModes.passos);
    });
  });
}

// Conferência do analista (ce0b74c): receita só aberta, nada concluído
void _receitaSoAberta() {
  const passos = ['Misture tudo.', 'Leve ao forno por 30 minutos.', 'Sirva quente.'];
  LocalRecipeInterpreter em() => _em(ingredientes: const ['farinha'], passos: passos, modo: null);
  for (final fala in ['qual o próximo?', 'e depois?', 'lê o próximo', 'repete o próximo']) {
    test('sem modo: "$fala" lê o passo 1 sem mover', () {
      final r = em().interpret(fala);
      expect(r.responseText, contains('Misture tudo'));
      expect(r.responseText, isNot(contains('Leve ao forno')));
      expect(r.action, isNot('next_step'));
      expect(r.stepIndex, 0);
    });
  }
  test('sem modo: a ordem "próximo" vai ao passo 1, não ao 2', () {
    final r = em().interpret('próximo');
    expect(r.stepIndex, 0);
    expect(r.mode, RecipeAssistantModes.passos);
  });
  for (final passo in ['Refogue a carne bovina moída.', 'Asse o lombinho.']) {
    test('"$passo" recebe aviso', () {
      expect(_em(ingredientes: const ['x'], passos: [passo]).interpret('o que faço agora?').responseText,
          contains('Antes de servir, corte um pedaço'));
    });
  }
}
