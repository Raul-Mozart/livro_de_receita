// Regressão das perguntas de tempo após a correção M4 / RN-003 (passo sem tempo
// não recebe o tempo de outro passo). Cobre o que já funcionava: forno, total,
// "falta", ponto, empate de palavras, receita sem tempo e passo único.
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
  }) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Receita de teste',
      ingredients: const ['farinha', 'ovos', 'leite', 'frango', 'arroz'],
      instructions: passos,
      currentStepIndex: passo,
      mode: cozinhando ? RecipeAssistantModes.passos : null,
    )).interpret(fala);
  }

  void daReceita(RecipeAssistantIntent r, String trecho) {
    expect(r.action, 'recipe_info');
    expect(r.responseText, contains(trecho));
    expect(r.confidence, greaterThanOrEqualTo(limite), reason: 'a receita responde; não deve ir para a IA');
  }

  void semTempo(RecipeAssistantIntent r, int passoHumano, {List<String> semCitar = const []}) {
    expect(r.action, 'recipe_info');
    expect(r.responseText, contains('não informa um tempo para o passo $passoHumano'));
    for (final t in semCitar) {
      expect(r.responseText, isNot(contains(t)));
    }
    expect(r.confidence, lessThan(limite), reason: 'RN-003: vai para a IA dar a referência geral');
  }

  const bolo = [
    'Misture os ovos e o leite.',
    'Junte a farinha e mexa bem.',
    'Leve ao forno por 40 minutos.',
    'Deixe esfriar e desenforme.',
  ];
  const macarrao = [
    'Refogue a cebola no azeite.',
    'Junte o tomate e deixe apurar.',
    'Cozinhe o macarrão por 10 minutos.',
    'Misture o molho ao macarrão.',
  ];

  group('RN-003 forno', () {
    test('forno com tempo: responde com o passo do forno, sem IA', () {
      daReceita(pergunta(bolo, 'quanto tempo fica no forno?'), '40 minutos');
      daReceita(pergunta(bolo, 'quanto tempo fica no forno?', passo: 1, cozinhando: true), '40 minutos');
    });

    test('forno sem tempo e outro passo com tempo: não usa o tempo da calda', () {
      const passos = ['Misture os ovos e o leite.', 'Leve ao forno até dourar.', 'Cozinhe a calda por 5 minutos.'];
      semTempo(pergunta(passos, 'quanto tempo fica no forno?'), 2, semCitar: ['5 minutos']);
      semTempo(pergunta(passos, 'quanto tempo fica no forno?', passo: 2, cozinhando: true), 2, semCitar: ['5 minutos']);
    });

    test('BUG-M4-01: preaquecer tem tempo, assar não: o tempo do preaquecimento não responde', () {
      const passos = ['Preaqueça o forno por 10 minutos.', 'Misture a massa.', 'Leve ao forno até dourar.'];
      semTempo(pergunta(passos, 'quanto tempo fica no forno?'), 3, semCitar: ['10 minutos']);
      semTempo(pergunta(passos, 'quanto tempo fica no forno?', passo: 2, cozinhando: true), 3, semCitar: ['10 minutos']);
    });
  });

  group('RN-003 total e falta', () {
    const passos = ['Misture a massa.', 'Cozinhe por 10 minutos.', 'Asse por 20 minutos.'];

    test('tempo total soma os tempos indicados', () {
      daReceita(pergunta(passos, 'qual o tempo total?'), '30 minutos');
      daReceita(pergunta(passos, 'quanto tempo leva tudo?'), '30 minutos');
      daReceita(pergunta(passos, 'quanto tempo ao todo?'), '30 minutos');
    });

    test('total com um único tempo cita esse tempo', () {
      daReceita(pergunta(const ['Misture a massa.', 'Cozinhe por 10 minutos.'], 'qual o tempo total?'),
          'O único tempo indicado é 10 minutos');
    });

    test('falta: soma só do passo atual em diante', () {
      daReceita(pergunta(passos, 'quanto tempo falta?', passo: 0, cozinhando: true), 'faltam cerca de 30 minutos');
      daReceita(pergunta(passos, 'quanto tempo falta?', passo: 2, cozinhando: true), 'faltam cerca de 20 minutos');
    });

    test('falta num passo sem tempo não vira "não informa" do passo', () {
      final r = pergunta(passos, 'quanto tempo falta?', passo: 0, cozinhando: true);
      expect(r.responseText, isNot(contains('não informa')));
    });

    test('BUG-M4-05: "quanto tempo leva a receita toda?" responde o tempo, não lê o modo de preparo', () {
      final r = pergunta(passos, 'quanto tempo leva a receita toda?');
      expect(r.action, 'recipe_info');
      expect(r.responseText, contains('30 minutos'));
    });
  });

  group('RN-003 ponto', () {
    test('como sei que está pronto: cita o passo com sinal de ponto', () {
      const passos = ['Misture os ovos e o leite.', 'Leve ao forno até dourar.', 'Cozinhe a calda por 5 minutos.'];
      daReceita(pergunta(passos, 'como sei que está pronto?'), 'A receita diz no passo 2');
      daReceita(pergunta(passos, 'como sei que está pronto?', passo: 2, cozinhando: true), 'A receita diz no passo 2');
    });

    test('pergunta de tempo "até dourar" num passo sem tempo vai para a IA', () {
      const passos = ['Misture os ovos e o leite.', 'Leve ao forno até dourar.', 'Cozinhe a calda por 5 minutos.'];
      semTempo(pergunta(passos, 'quanto tempo até dourar?'), 2, semCitar: ['5 minutos']);
    });
  });

  group('RN-003 passo citado pelas palavras (M4)', () {
    test('passo com tempo citado pelas palavras continua com tempo', () {
      daReceita(pergunta(macarrao, 'quanto tempo cozinho o macarrão?'), '10 minutos');
      daReceita(pergunta(macarrao, 'quanto tempo cozinho o macarrão?', passo: 1, cozinhando: true), '10 minutos');
    });

    test('passo sem tempo citado pelas palavras, mesmo cozinhando em outro passo', () {
      semTempo(pergunta(macarrao, 'quanto tempo deixo apurar o molho?', passo: 2, cozinhando: true), 2,
          semCitar: ['10 minutos']);
      semTempo(pergunta(const ['Bata as claras em neve.', 'Asse o bolo por 40 minutos.'], 'quanto tempo bato as claras?'),
          1, semCitar: ['40 minutos']);
    });

    test('empate de palavras entre passo sem tempo e passo com tempo: vale o passo com tempo (texto citado)', () {
      const passos = ['Refogue a cebola.', 'Refogue a cebola com alho e o tomate por 5 minutos.'];
      daReceita(pergunta(passos, 'quanto tempo refogo a cebola?'), 'No passo 2');
    });

    test('mais palavras do passo sem tempo vencem o passo com tempo', () {
      const passos = ['Refogue o arroz no alho.', 'Cozinhe o arroz por 20 minutos.'];
      semTempo(pergunta(passos, 'quanto tempo refogo o arroz?'), 1, semCitar: ['20 minutos']);
      daReceita(pergunta(passos, 'quanto tempo cozinha o arroz?'), '20 minutos');
    });

    test('emoji e caracteres especiais na fala e no passo não quebram', () {
      final r = pergunta(const ['Misture a massa 😀 com ç e ã.', 'Cozinhe por 10 minutos.'], 'quanto tempo misturo a massa 😀???');
      semTempo(r, 1, semCitar: ['10 minutos']);
    });

    test('fala enorme não quebra nem trava', () {
      final r = pergunta(const ['Misture a massa.', 'Cozinhe por 10 minutos.'], 'quanto tempo misturo ${'a massa ' * 500}');
      expect(r.action, 'recipe_info');
    });

    test('BUG-M4-02: cozinhando num passo com tempo, "quanto tempo deixo?" responde o passo atual', () {
      daReceita(pergunta(macarrao, 'quanto tempo deixo?', passo: 2, cozinhando: true), '10 minutos');
      daReceita(
        pergunta(const ['Tempere o frango com sal.', 'Leve à geladeira e deixe descansar.', 'Asse o frango por 1 hora.'],
            'quanto tempo deixo?', passo: 2, cozinhando: true),
        '1 hora',
      );
    });

    test('BUG-M4-06: empate com o passo atual sem tempo não cita o tempo de outro passo', () {
      const passos = ['Cozinhe o frango por 30 minutos.', 'Cozinhe o frango até secar.'];
      semTempo(pergunta(passos, 'quanto tempo cozinho o frango?', passo: 1, cozinhando: true), 2,
          semCitar: ['30 minutos']);
    });
  });

  group('RN-003 número do passo (onlyStep)', () {
    test('passo com tempo pelo número: resposta da receita', () {
      daReceita(pergunta(bolo, 'quanto tempo leva o passo 3?'), '40 minutos');
    });

    test('passo sem tempo pelo número: não cita o tempo de outro passo', () {
      semTempo(pergunta(bolo, 'quanto tempo leva o passo 4?', passo: 2, cozinhando: true), 4, semCitar: ['40 minutos']);
    });

    test('passo fora do intervalo', () {
      final r = pergunta(bolo, 'quanto tempo leva o passo 9?');
      expect(r.responseText, contains('só 4 passos'));
    });

    test('BUG-M4-04: passo com texto vazio não gera "Ele diz: ."', () {
      final r = pergunta(const ['', 'Cozinhe por 10 minutos.'], 'quanto tempo leva o passo 1?');
      expect(r.responseText, isNot(contains('Ele diz: .')));
    });
  });

  group('RN-003 receita sem tempo nenhum', () {
    const passos = ['Misture tudo.', 'Leve ao forno até dourar.'];

    test('responde que não informa e cita o sinal de ponto, com IA', () {
      for (final cozinhando in [false, true]) {
        final r = pergunta(passos, 'quanto tempo leva?', passo: 1, cozinhando: cozinhando);
        expect(r.responseText, contains('A receita não informa um tempo específico'));
        expect(r.responseText, contains('No passo 2'));
        expect(r.confidence, lessThan(limite));
      }
    });

    test('pergunta pelo número também vai para a IA', () {
      semTempo(pergunta(passos, 'quanto tempo leva o passo 1?'), 1);
    });

    test('sem passos: não quebra', () {
      final r = pergunta(const [], 'quanto tempo leva?');
      expect(r.confidence, lessThan(limite));
    });
  });

  group('RN-003 passo único', () {
    test('com tempo: responde o tempo, cozinhando ou não', () {
      daReceita(pergunta(const ['Cozinhe o arroz por 20 minutos.'], 'quanto tempo leva?'), '20 minutos');
      daReceita(pergunta(const ['Cozinhe o arroz por 20 minutos.'], 'quanto tempo leva?', cozinhando: true), '20 minutos');
      daReceita(pergunta(const ['Cozinhe o arroz por 20 minutos.'], 'quanto tempo falta?', cozinhando: true), '20 minutos');
    });

    test('sem tempo: vai para a IA', () {
      for (final cozinhando in [false, true]) {
        final r = pergunta(const ['Cozinhe o arroz até secar.'], 'quanto tempo cozinha o arroz?', cozinhando: cozinhando);
        expect(r.responseText, contains('não informa'));
        expect(r.confidence, lessThan(limite));
      }
    });

    test('passo 2 numa receita de um passo', () {
      final r = pergunta(const ['Cozinhe o arroz por 20 minutos.'], 'quanto tempo leva o passo 2?');
      expect(r.responseText, contains('só 1 passo'));
    });
  });

  group('BUG-M4-03 formatos de tempo não reconhecidos', () {
    test('"1h30" e "doze minutos" contam como tempo do passo', () {
      final a = pergunta(const ['Misture a massa.', 'Asse por 1h30.'], 'quanto tempo leva o passo 2?');
      expect(a.responseText, isNot(contains('não informa')));
      final b = pergunta(const ['Misture a massa.', 'Cozinhe por doze minutos.', 'Sirva.'], 'quanto tempo cozinho?');
      expect(b.responseText, isNot(contains('não informa')));
    });

    test('"vinte e cinco minutos" conta 25, não 5 (25 + 5 = 30)', () {
      final r = pergunta(const ['Misture a massa.', 'Cozinhe por vinte e cinco minutos.', 'Asse por 5 minutos.'], 'qual o tempo total?');
      expect(r.responseText, contains('30 minutos'));
    });
  });
}
