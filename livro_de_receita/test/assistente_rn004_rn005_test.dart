// RN-004 (sem IA): validade/sobras, alergias/restrições, bebês/gestantes →
// recusa com fonte confiável; passo da receita continua respondendo (RN-002).
// RN-005: explicar um passo não muda o passo atual nem o modo; resposta da IA
// com ação de informação não marca, desmarca nem navega (decisão 2026-12-13).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const passos = [
    'Misture o leite condensado e o creme de leite.',
    'Leve à geladeira por 2 horas.',
    'Deixe a massa fermentar por 1 hora.',
    'Sirva gelado.',
  ];

  LocalRecipeInterpreter interpretador({int passo = 0, String? modo}) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Pavê',
      ingredients: const ['leite condensado', 'creme de leite'],
      instructions: passos,
      currentStepIndex: passo,
      mode: modo,
    ));
  }

  group('RN-004 sem IA', () {
    for (final fala in [
      'quantos dias dura na geladeira?',
      'posso comer as sobras amanhã?',
      'qual a validade disso?',
      'tenho alergia a leite, posso comer?',
      'gestante pode comer isso?',
      'posso dar para o meu bebê?',
    ]) {
      test('recusa: "$fala"', () {
        final r = interpretador().interpret(fala);
        expect(r.action, 'general');
        expect(r.responseText, contains('fonte confiável'));
        expect(r.responseText, isNot(contains('2 horas')));
      });
    }

    test('passo da receita continua respondendo: geladeira', () {
      final r = interpretador().interpret('quanto tempo fica na geladeira?');
      expect(r.responseText, contains('2 horas'));
    });

    test('passo da receita continua respondendo: fermentar', () {
      final r = interpretador().interpret('quanto tempo a massa fermenta?');
      expect(r.responseText, isNot(contains('fonte confiável')));
    });
  });

  group('conferência do analista 2026-12-13', () {
    LocalRecipeInterpreter com(List<String> p, {int passo = 0, bool cozinhando = false}) =>
        LocalRecipeInterpreter(RecipeAssistantService.buildContext(
          title: 'Teste',
          ingredients: const ['cebola', 'frango'],
          instructions: p,
          currentStepIndex: passo,
          mode: cozinhando ? 'passos' : null,
        ));

    test('item 1: "quanto tempo dura na geladeira?" recusa, não cita o passo', () {
      for (final fala in ['quanto tempo dura na geladeira?', 'dura quantos dias?', 'posso congelar?']) {
        final r = interpretador().interpret(fala);
        expect(r.responseText, contains('fonte confiável'), reason: fala);
      }
    });

    test('reconferência MÉDIO 2: "durante" não é "dura"; cita o passo da geladeira', () {
      final r = interpretador().interpret('deixo durante quantas horas na geladeira?');
      expect(r.responseText, contains('2 horas'));
    });

    test('reconferência MÉDIO 1: "o bolo demora no forno?" responde o forno, não o total', () {
      final r = com(const ['Bata a massa por 5 minutos.', 'Asse por 40 minutos.'])
          .interpret('quanto tempo o bolo demora no forno?');
      expect(r.responseText, contains('40 minutos'));
      expect(r.responseText, isNot(contains('45')));
    });

    test('item 2: "forno preaquecido" é o passo de assar, não o preaquecimento', () {
      final r = com(const [
        'Preaqueça o forno a 180 graus por 10 minutos.',
        'Misture a massa.',
        'Leve ao forno preaquecido por 40 minutos.',
      ]).interpret('quanto tempo no forno?');
      expect(r.responseText, contains('40 minutos'));
      expect(r.responseText, isNot(contains('10 minutos')));
    });

    test('item 3: "quanto tempo refogo tudo?" não soma nem cita outro passo', () {
      final r = com(const ['Refogue a cebola e o alho.', 'Cozinhe o frango por 15 minutos.'])
          .interpret('quanto tempo refogo tudo?');
      expect(r.responseText, isNot(contains('15 minutos')));
      expect(r.responseText, contains('passo 1'));
    });

    test('item 4: "o que diz o passo 2?" no passo 4 lê sem mover; "vai para o passo 2" move', () {
      const p = ['Um.', 'Misture a farinha.', 'Três.', 'Quatro.'];
      final pergunta = com(p, passo: 3, cozinhando: true).interpret('o que diz o passo 2?');
      expect(pergunta.action, 'explain_step');
      expect(pergunta.stepIndex, isNot(1));
      final pedido = com(p, passo: 3, cozinhando: true).interpret('vai para o passo 2');
      expect(pedido.action, 'go_to_step');
      expect(pedido.stepIndex, 1);
    });
  });

  test('RN-005: explicar o passo 3 não muda passo nem modo', () {
    final r = interpretador(passo: 0, modo: 'ingredientes').interpret('explica o passo 3');
    expect(r.action, 'explain_step');
    expect(r.stepIndex, isNot(2));
    expect(r.mode, isNull);
  });

  test('RN-005: resposta da IA com ação de informação não muda o preparo', () {
    final ctx = RecipeAssistantService.buildContext(
      title: 'Pavê',
      ingredients: const ['leite condensado', 'creme de leite'],
      instructions: passos,
      currentStepIndex: 1,
      instructionChecked: const [true, false, false, false],
    );
    final r = RecipeAssistantService.intentFromBackendJsonForTest(
      {
        'action': 'recipe_info',
        'stepIndex': 3,
        'mode': 'ingredientes',
        'checkIngredients': [0],
        'uncheckSteps': [0],
        'checkSteps': [2],
        'responseText': 'A receita não informa.',
      },
      context: ctx,
    );
    expect(r, isNotNull);
    expect(r!.stepIndex, 1);
    expect(r.mode, isNull);
    expect(r.checkIngredients, isEmpty);
    expect(r.uncheckSteps, isEmpty);
    expect(r.checkSteps, isEmpty);
  });
}
