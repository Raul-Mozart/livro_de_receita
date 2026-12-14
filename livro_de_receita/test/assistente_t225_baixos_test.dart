// T-225: BAIXOs da 3a rodada do reteste M4 (docs/testes/RELATORIO-HISTORICO.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  RecipeAssistantIntent pergunta(String titulo, List<String> ingredientes, List<String> passos, String fala,
      {int passo = 0, bool cozinhando = false}) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: titulo,
      ingredients: ingredientes,
      instructions: passos,
      currentStepIndex: passo,
      mode: cozinhando ? RecipeAssistantModes.passos : null,
    )).interpret(fala);
  }

  const pao = ['Sove a massa.', 'Deixe a massa crescer por 1 hora.', 'Asse por 30 minutos.'];

  test('(a) "quanto tempo o feijão leva?": o passo com tempo responde, não o que só cita o feijão', () {
    final r = pergunta('Feijão', const ['feijão', 'sal'], const ['Lave o feijão.', 'Cozinhe na pressão por 30 minutos.'],
        'quanto tempo o feijão leva?');
    expect(r.responseText, contains('30 minutos'));
    expect(r.responseText, isNot(contains('não informa')));
  });

  test('(a) "quanto tempo o frango leva?" com "Corte o frango." responde o passo de assar', () {
    final r = pergunta('Frango', const ['frango', 'sal'], const ['Corte o frango.', 'Asse por 50 minutos.'],
        'quanto tempo o frango leva?');
    expect(r.responseText, contains('50 minutos'));
  });

  test('(a) controle: "quanto tempo bato?" segue apontando o passo de bater sem tempo', () {
    final r = pergunta('Pudim', const ['leite', 'ovos'], const ['Bata tudo.', 'Asse por 50 minutos.'], 'quanto tempo bato?');
    expect(r.responseText, contains('não informa um tempo para o passo 1'));
  });

  test('(b) cozinhando no passo 3, "quanto tempo fermenta?" responde o passo de crescer', () {
    final r = pergunta('Pão', const ['farinha', 'fermento'], pao, 'quanto tempo fermenta?', passo: 2, cozinhando: true);
    expect(r.responseText, contains('1 hora'));
    expect(r.responseText, contains('passo 2'));
  });

  test('(b) empate entre passos: o que tem tempo responde', () {
    final r = pergunta('Pão', const ['farinha', 'fermento'], pao, 'a massa descansa quanto tempo?', passo: 2, cozinhando: true);
    expect(r.responseText, contains('1 hora'));
  });

  test('(d) "como uso as sobras?" com passo de sobras lê o passo, não a ajuda', () {
    final r = pergunta('Torta', const ['massa'], const ['Abra a massa.', 'Use as sobras da massa para decorar.'],
        'como uso as sobras?');
    expect(r.responseText, contains('passo 2'));
    expect(r.action, isNot('help'));
  });

  test('(d) controle: "como eu uso você?" continua sendo ajuda', () {
    final r = pergunta('Torta', const ['massa'], const ['Abra a massa.', 'Use as sobras da massa para decorar.'],
        'como eu uso você?');
    expect(r.action, 'help');
  });

  test('(d) "quantos dias?" sozinho responde o passo de fermentar', () {
    final r = pergunta('Pão', const ['farinha'], const ['Misture.', 'Deixe a massa fermentar por 2 dias.'], 'quantos dias?');
    expect(r.responseText, contains('2 dias'));
  });

  // Conferência do analista (2026-12-14)
  const macarrao = ['Refogue a cebola.', 'Cozinhe o macarrão por 10 minutos.'];
  for (final fala in ['quanto tempo a cebola leva?', 'quanto tempo cozinho a cebola?']) {
    test('A-T225-01: "$fala" não usa o tempo do macarrão', () {
      final r = pergunta('Macarrão', const ['cebola', 'macarrão'], macarrao, fala);
      expect(r.responseText, contains('não informa um tempo para o passo 1'));
      expect(r.responseText, isNot(contains('10 minutos')));
    });
  }

  test('A-T225-01 controle: "Tempere o frango" não segura o tempo de assar', () {
    final r = pergunta('Frango', const ['frango'], const ['Tempere o frango.', 'Asse por 50 minutos.'], 'quanto tempo asso o frango?');
    expect(r.responseText, contains('50 minutos'));
  });

  for (final passo in ['Desligue às 10:30.', 'Às 10:30, sirva.', 'As 10:30 sirva.']) {
    test('A-T225-02: "$passo" não entra no tempo total', () {
      final r = pergunta('X', const ['farinha'], ['Asse por 40 minutos.', passo, 'Leve à geladeira por 20 minutos.'], 'qual o tempo total?');
      expect(r.responseText, contains('1 hora'));
      expect(r.responseText, isNot(contains('11 horas')));
    });
  }

  for (final fala in ['quanto tempo preaqueço?', 'quanto tempo pra preaquecer?']) {
    test('A-T225-03: "$fala" sem "forno" não recebe os 40 minutos', () {
      final r = pergunta('Bolo', const ['farinha'], const ['Misture tudo.', 'Leve ao forno preaquecido a 180 graus por 40 minutos.'], fala);
      expect(r.responseText, contains('não informa um tempo para preaquecer'));
    });
  }
}
