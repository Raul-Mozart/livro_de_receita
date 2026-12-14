// Reteste M4 (2026-12-13, 2a rodada): regressões das novas regras de pontuação
// (verbos genéricos), do forno (preaquecido) e falsos positivos do
// _foodSafetyIntent (RN-004 x RN-002), mais RN-005 no "explica o próximo".
// Testes com `skip: 'BUG-M4-..'` documentam defeitos abertos (ver
// docs/testes/RELATORIO.md); rode com `--run-skipped` para vê-los falhar.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const limite = RecipeAssistantService.backendConfidenceThreshold;

  RecipeAssistantIntent pergunta(
    List<String> passos,
    String fala, {
    int passo = 0,
    bool cozinhando = false,
    String? modo,
  }) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Receita de teste',
      ingredients: const ['farinha', 'ovos', 'leite', 'fermento'],
      instructions: passos,
      currentStepIndex: passo,
      mode: modo ?? (cozinhando ? RecipeAssistantModes.passos : null),
    )).interpret(fala);
  }

  void naoRecusa(RecipeAssistantIntent r) {
    expect(r.responseText, isNot(contains('fonte confiável')),
        reason: 'RN-004 parágrafo final: o passo da receita continua valendo (RN-002)');
  }

  const pudim = [
    'Faça a calda até ficar dourada.',
    'Bata tudo no liquidificador.',
    'Asse em banho-maria por 50 minutos.',
    'Leve à geladeira por 4 horas.',
  ];
  const bolo = [
    'Misture os ovos e o leite.',
    'Junte a farinha e mexa bem.',
    'Leve ao forno por 40 minutos.',
    'Deixe esfriar e desenforme.',
  ];

  group('BUG-M4-07 bater/mexer não são verbos genéricos (regressão da 2a correção)', () {
    test('BUG-M4-07: "quanto tempo bato?" aponta o passo de bater (sem tempo)', () {
      final r = pergunta(pudim, 'quanto tempo bato?');
      expect(r.responseText, contains('não informa um tempo para o passo 2'));
      expect(r.responseText, isNot(contains('50 minutos')));
    });

    test('BUG-M4-07: "quanto tempo mexo?" não responde o tempo do forno', () {
      final r = pergunta(bolo, 'quanto tempo mexo?');
      expect(r.responseText, contains('não informa um tempo para o passo 2'));
      expect(r.responseText, isNot(contains('40 minutos')));
    });

    test('BUG-M4-07: cozinhando no passo de assar, "quanto tempo bato?" aponta o passo 2', () {
      final r = pergunta(pudim, 'quanto tempo bato?', passo: 2, cozinhando: true);
      expect(r.responseText, isNot(contains('50 minutos')));
    });

    test('controle: cozinhando no passo de bater, "quanto tempo bate?" fala do passo atual', () {
      final r = pergunta(pudim, 'quanto tempo bate?', passo: 1, cozinhando: true);
      expect(r.responseText, contains('não informa um tempo para o passo 2'));
      expect(r.confidence, lessThan(limite));
    });
  });

  group('BUG-M4-08 pergunta sobre algo que a receita não tem não recebe o único tempo', () {
    test('BUG-M4-08: "quanto tempo deixo na geladeira?" num bolo sem geladeira não diz 40 minutos com confiança alta', () {
      final r = pergunta(bolo, 'quanto tempo deixo na geladeira?');
      expect(r.responseText.contains('40 minutos') && r.confidence >= limite, isFalse,
          reason: 'RN-003: tempo de outro passo não responde; sem passo correspondente vai para a IA');
    });

    test('BUG-M4-08: "quanto tempo deixo esfriar?" não responde o tempo de assar o frango', () {
      final r = pergunta(
        const ['Tempere o frango com sal.', 'Leve à geladeira e deixe descansar.', 'Asse o frango por 1 hora.'],
        'quanto tempo deixo esfriar?',
      );
      expect(r.responseText.contains('1 hora') && r.confidence >= limite, isFalse);
    });

    test('controle: "quanto tempo leva?" sem mais nada responde o único tempo', () {
      final r = pergunta(bolo, 'quanto tempo leva?');
      expect(r.responseText, contains('40 minutos'));
      expect(r.confidence, greaterThanOrEqualTo(limite));
    });
  });

  group('BUG-M4-09 "forno preaquecido" no passo de assar', () {
    const comPreaquecer = [
      'Preaqueça o forno por 10 minutos.',
      'Misture tudo.',
      'Leve ao forno pré-aquecido por 40 minutos.',
    ];
    test('BUG-M4-09 reteste OK: "quanto tempo fica no forno?" responde 40 minutos, não o preaquecimento', () {
      final r = pergunta(comPreaquecer, 'quanto tempo fica no forno?');
      expect(r.responseText, contains('40 minutos'));
      expect(r.responseText, isNot(contains('Preaqueça')));
    });

    test('BUG-M4-09 reteste OK: cozinhando no passo 3, "quanto tempo preaqueço?" responde o passo 1 (10 minutos)', () {
      final r = pergunta(comPreaquecer, 'quanto tempo preaqueço o forno?', passo: 2, cozinhando: true);
      expect(r.responseText, contains('10 minutos'));
    });

    test('BUG-M4-09: só "forno preaquecido a 180 graus por 40 minutos": preaquecer não recebe os 40 minutos', () {
      final r = pergunta(
        const ['Misture tudo.', 'Leve ao forno preaquecido a 180 graus por 40 minutos.'],
        'quanto tempo preaqueço o forno?',
      );
      expect(r.responseText.contains('40 minutos') && r.confidence >= limite, isFalse);
      expect(r.responseText, contains('não informa um tempo para preaquecer'));
      expect(r.confidence, lessThan(limite));
    });

    test('controle: passo único "forno preaquecido ... 40 minutos" responde ao "fica no forno"', () {
      final r = pergunta(
        const ['Misture tudo.', 'Leve ao forno preaquecido a 180 graus por 40 minutos.'],
        'quanto tempo fica no forno?',
      );
      expect(r.responseText, contains('40 minutos'));
    });
  });

  group('BUG-M4-10 RN-004 sem IA não recusa o que é passo da receita', () {
    const fermentacao = [
      'Misture a farinha e o fermento.',
      'Deixe a massa fermentar por 2 dias.',
      'Asse por 30 minutos.',
    ];
    for (final fala in ['quantos dias a massa fermenta?', 'por quantos dias deixo descansar?', 'quantos dias?']) {
      test('BUG-M4-10: "$fala" em receita com "fermentar por 2 dias"', () {
        naoRecusa(pergunta(fermentacao, fala, passo: 1, cozinhando: true));
      });
    }

    test('BUG-M4-10: "quanto tempo reaqueço o molho?" com passo "Reaqueça o molho por 5 minutos"', () {
      final r = pergunta(const ['Faça o molho.', 'Reaqueça o molho por 5 minutos.', 'Sirva.'],
          'quanto tempo reaqueço o molho?', passo: 1, cozinhando: true);
      naoRecusa(r);
      expect(r.responseText, contains('5 minutos'));
    });

    test('BUG-M4-10: "explica o passo das sobras" com passo "Use as sobras da massa"', () {
      final r = pergunta(const ['Abra a massa.', 'Use as sobras da massa para decorar.', 'Asse por 20 minutos.'],
          'explica o passo das sobras', passo: 1, cozinhando: true);
      naoRecusa(r);
    });

    test('BUG-M4-10: "a massa estraga se bater muito?" é dúvida de técnica, não de validade', () {
      naoRecusa(pergunta(pudim, 'a massa estraga se bater muito?', passo: 1, cozinhando: true));
    });

    // Sem falso positivo (passaram)
    for (final fala in [
      'quanto tempo bate?',
      'bate quanto tempo?',
      'o que faço com o resto do leite?',
      'ele bebe leite?',
      'quem bebe isso?',
      'é sem lactose?',
    ]) {
      test('sem falso positivo RN-004: "$fala"', () {
        naoRecusa(pergunta(pudim, fala, passo: 1, cozinhando: true));
      });
    }

    for (final fala in ['posso dar pro bebê?', 'quantos dias dura na geladeira?', 'dá pra guardar pra amanhã?']) {
      test('RN-004 recusa sem IA: "$fala" (modo, passo e marcações intactos)', () {
        final r = pergunta(pudim, fala, passo: 2, cozinhando: true);
        expect(r.action, 'general');
        expect(r.responseText, contains('fonte confiável'));
        expect(r.stepIndex, 2);
        expect(r.mode, isNull);
        expect(r.checkSteps, isEmpty);
        expect(r.uncheckSteps, isEmpty);
      });
    }
  });

  group('BUG-M4-13 "quanto tempo dura" é pergunta de tempo da receita (RN-002), não de validade', () {
    const arroz = ['Refogue o alho.', 'Cozinhe o arroz por 20 minutos.', 'Leve à geladeira por 2 horas.'];
    for (final fala in [
      'quanto tempo dura o cozimento do arroz?',
      'quanto tempo dura esse passo?',
      'quanto tempo dura a receita?',
      'quanto tempo o arroz dura cozinhando?',
    ]) {
      test('BUG-M4-13: "$fala"', () {
        final r = pergunta(arroz, fala, passo: 1, cozinhando: true);
        naoRecusa(r);
        expect(r.action, 'recipe_info');
      });
    }

    for (final fala in ['quanto tempo dura na geladeira depois de pronto?', 'posso congelar?']) {
      test('RN-004 recusa: "$fala"', () {
        final r = pergunta(arroz, fala, passo: 1, cozinhando: true);
        expect(r.responseText, contains('fonte confiável'));
      });
    }
  });

  group('BUG-M4-11 / M4-12 formatos de tempo ainda não reconhecidos', () {
    test('BUG-M4-11: "fermentar por 2 dias" é um tempo da receita (não "não informa")', () {
      final r = pergunta(const ['Misture.', 'Deixe a massa fermentar por 2 dias.'], 'quanto tempo fermenta?',
          passo: 1, cozinhando: true);
      expect(r.responseText, isNot(contains('não informa')));
      expect(r.responseText, contains('2 dias'));
    });

    test('BUG-M4-12: "1:30" soma 90 minutos no total', () {
      final r = pergunta(const ['Misture.', 'Asse por 1:30.', 'Leve à geladeira por 30 minutos.'], 'qual o tempo total?');
      expect(r.responseText, contains('2 horas'));
    });

    test('BUG-M4-12: "uma hora e meia" soma 90 minutos no total', () {
      final r = pergunta(const ['Misture.', 'Cozinhe por uma hora e meia.', 'Leve à geladeira por 30 minutos.'],
          'qual o tempo total?');
      expect(r.responseText, contains('2 horas'));
    });

    for (final entry in {
      'Asse por 1h 30min.': '2 horas',
      'Asse por 1 hora e 30 minutos.': '2 horas',
      'Asse por 1:30 h.': '2 horas',
      'Cozinhe por duas horas e meia.': '3 horas',
      'Asse por 1h30.': '2 horas',
      'Cozinhe por doze minutos.': '42 minutos',
      'Cozinhe por dezesseis minutos.': '46 minutos',
      'Cozinhe por vinte e cinco minutos.': '55 minutos',
      'Cozinhe por trinta e cinco minutos.': '1 hora e 5 minutos',
    }.entries) {
      test('BUG-M4-03 reteste: "${entry.key}" + 30 minutos = ${entry.value}', () {
        final r = pergunta(['Misture.', entry.key, 'Leve à geladeira por 30 minutos.'], 'qual o tempo total?');
        expect(r.responseText, contains(entry.value));
      });
    }
  });

  // 3a rodada (2026-12-13): regressões das correções de M4-07/08/10/11/13
  group('BUG-M4-14 (RN-003) pergunta legítima fora do preparo não vira "não informa esse tempo"', () {
    for (final entry in {
      'quanto tempo asso?': (bolo, '40 minutos'),
      'quanto tempo asso o bolo?': (bolo, '40 minutos'),
      'quanto tempo no fogo?': (const ['Lave o feijão.', 'Cozinhe na pressão por 30 minutos.'], '30 minutos'),
      'quanto tempo fervendo?': (const ['Lave o feijão.', 'Cozinhe na pressão por 30 minutos.'], '30 minutos'),
      'quanto tempo no óleo?': (const ['Misture tudo.', 'Frite por 5 minutos.'], '5 minutos'),
      'quanto tempo pra gelar?': (const ['Dissolva a gelatina.', 'Leve à geladeira por 4 horas.'], '4 horas'),
    }.entries) {
      test('BUG-M4-14: "${entry.key}" responde o tempo do passo', () {
        final r = pergunta(entry.value.$1, entry.key);
        expect(r.responseText, contains(entry.value.$2));
      });
    }

    test('BUG-M4-08 controle (ativo): bolo sem geladeira continua sem o tempo do forno', () {
      final r = pergunta(bolo, 'quanto tempo deixo na geladeira?');
      expect(r.responseText, isNot(contains('40 minutos')));
      expect(r.confidence, lessThan(limite));
    });
  });

  group('BUG-M4-15 (RN-002) "quanto tempo dura a receita?" pede o tempo total', () {
    const arroz = ['Refogue o alho.', 'Cozinhe o arroz por 20 minutos.', 'Leve à geladeira por 2 horas.'];
    for (final cozinhando in [false, true]) {
      test('BUG-M4-15: "quanto tempo dura a receita?" (cozinhando: $cozinhando) soma 2 horas e 20 minutos', () {
        final r = pergunta(arroz, 'quanto tempo dura a receita?', passo: 1, cozinhando: cozinhando);
        expect(r.responseText, contains('2 horas e 20 minutos'));
      });
    }

    test('BUG-M4-15: "dura quanto o forno?" responde o tempo de assar, não a temperatura', () {
      final r = pergunta(const ['Misture.', 'Asse por 30 minutos.'], 'dura quanto o forno?');
      expect(r.responseText, contains('30 minutos'));
    });
  });

  group('BUG-M4-16 (RN-002) "quantos dias" é pergunta de tempo, não de quantidade', () {
    const ferm = ['Misture a farinha e o fermento.', 'Deixe a massa fermentar por 2 dias.', 'Asse por 30 minutos.'];
    for (final fala in ['quantos dias a massa fermenta?', 'quantos dias fica fermentando?']) {
      test('BUG-M4-16: "$fala" responde 2 dias', () {
        final r = pergunta(ferm, fala);
        expect(r.action, isNot('ingredient_info'));
        expect(r.responseText, contains('2 dias'));
      });
    }
  });

  group('RN-005 explicar não muda passo nem modo', () {
    const passos = ['Misture.', 'Asse por 30 minutos.', 'Sirva.'];
    for (final fala in [
      'explica o próximo',
      'explica o próximo passo',
      'me explica o passo anterior',
      'explica o passo 3',
      'não entendi o passo 1',
      'o que é preaquecer?',
    ]) {
      test('RN-005: "$fala" cozinhando no passo 2 mantém passo 2 e modo', () {
        final r = pergunta(passos, fala, passo: 1, cozinhando: true);
        expect(r.action, 'explain_step');
        expect(r.stepIndex, 1);
        expect(r.mode, isNull);
        expect(r.checkSteps, isEmpty);
        expect(r.uncheckSteps, isEmpty);
      });
    }

    test('RN-005: "explica o próximo" lê o passo seguinte sem avançar', () {
      final r = pergunta(passos, 'explica o próximo', passo: 1, cozinhando: true);
      expect(r.responseText, contains('No passo 3'));
      expect(r.stepIndex, 1);
    });

    test('RN-005: na lista de ingredientes, "explica o passo 3" não troca para o modo passos', () {
      final r = pergunta(passos, 'explica o passo 3', modo: RecipeAssistantModes.ingredientes);
      expect(r.action, 'explain_step');
      expect(r.mode, isNull);
      expect(r.stepIndex, 0);
    });
  });
}
