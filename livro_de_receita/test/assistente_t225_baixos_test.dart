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

  // P28 (dono, 2026-12-14): "1:30" no micro-ondas = 1 minuto e 30 segundos
  test('P28: "Leve ao micro-ondas por 1:30." soma 1 min 30 s, não 1 h 30 min', () {
    final r = pergunta('Caneca', const ['farinha'], const ['Misture.', 'Leve ao micro-ondas por 1:30.', 'Deixe esfriar por 10 minutos.'],
        'qual o tempo total?');
    expect(r.responseText, contains('12 minutos'));
    expect(r.responseText, isNot(contains('hora')));
  });

  test('P28 controle: fora do micro-ondas "1:30" segue 1 h 30 min', () {
    final r = pergunta('Bolo', const ['farinha'], const ['Misture.', 'Asse por 1:30.', 'Deixe esfriar por 30 minutos.'], 'qual o tempo total?');
    expect(r.responseText, contains('2 horas'));
  });

  test('BUG-L52: "1 minuto e 30 segundos" é um tempo só', () {
    final r = pergunta('Caneca', const ['farinha'], const ['Misture.', 'Aqueça por 1 minuto e 30 segundos.', 'Sirva por 10 minutos.'],
        'qual o tempo total?');
    expect(r.responseText, contains('1 minuto e 30 segundos no passo 2'));
    expect(r.responseText, isNot(contains('1 minuto no passo')));
  });

  // P28: fala e unidade escrita (analista L6, 2026-12-14)
  String total(List<String> passos) =>
      pergunta('Caneca', const ['farinha'], passos, 'qual o tempo total?').responseText;

  test('P28 L6: micro-ondas "0:45" fala "45 segundos" e "2:00" fala "2 minutos"', () {
    final r = total(const ['Leve ao micro-ondas por 0:45.', 'Leve ao micro-ondas por 2:00.']);
    expect(r, contains('45 segundos no passo 1'));
    expect(r, contains('2 minutos no passo 2'));
    expect(r, isNot(contains('0 minutos')));
    expect(r, isNot(contains('00 segundos')));
  });

  test('P28 L6: "1:30" no micro-ondas fala "1 minuto e 30 segundos"', () {
    final r = total(const ['Leve ao microondas por 1:30.', 'Deixe esfriar por 10 minutos.']);
    expect(r, contains('1 minuto e 30 segundos no passo 1'));
    expect(r, isNot(contains('1 minutos')));
  });

  test('P28 L6: "1:30 h" no micro-ondas segue horas; "1:30 min" fora dele é minuto e segundos', () {
    expect(total(const ['Leve ao micro-ondas por 1:30 h.', 'Deixe esfriar por 30 minutos.']), contains('2 horas'));
    expect(total(const ['Bata por 1:30 min.', 'Deixe esfriar por 10 minutos.']), contains('1 minuto e 30 segundos no passo 1'));
  });

  test('P28 L6: único tempo de 45 segundos', () {
    final r = pergunta('Caneca', const ['farinha'], const ['Leve ao micro-ondas por 0:45.'], 'qual o tempo total?');
    expect(r.responseText, contains('45 segundos'));
  });

  // Revisões RN-027 (analista L7/L6, designer P28 e L5, 2026-12-14)
  test('P28: "0:01" no micro-ondas fala "1 segundo", no singular', () {
    final r = pergunta('Caneca', const ['farinha'], const ['Leve ao micro-ondas por 0:01.'], 'qual o tempo total?');
    expect(r.responseText, contains('1 segundo'));
    expect(r.responseText, isNot(contains('1 segundos')));
  });

  test('RN-003 exemplo: micro-ondas em outro passo não muda "Deixe gelar por 1:30."', () {
    final r = total(const ['Derreta o chocolate no micro-ondas.', 'Deixe gelar por 1:30.']);
    expect(r, contains('1 hora e 30 minutos'));
    expect(r, contains('passo 2'));
  });

  test('RN-003 exemplo: "microverdes" não conta como micro-ondas', () {
    final r = total(const ['Decore com microverdes e deixe descansar por 1:30.', 'Sirva.']);
    expect(r, contains('1 hora e 30 minutos'));
  });

  test('RN-003 exemplo: leite 1:30 no micro-ondas + 40 minutos = cerca de 42 minutos', () {
    final r = total(const ['Aqueça o leite no micro-ondas por 1:30.', 'Asse por 40 minutos.']);
    expect(r, contains('42 minutos'));
  });

  test('P28 designer: ao ler o passo, "1:30" do micro-ondas sai por extenso', () {
    final r = pergunta('Caneca', const ['farinha'], const ['Misture.', 'Leve ao micro-ondas por 1:30.'], 'o que diz o passo 2?');
    expect(r.responseText, contains('1 minuto e 30 segundos'));
    expect(r.responseText, isNot(contains('1:30')));
  });

  test('P28 designer: fora do micro-ondas, o passo lido diz "1 hora e 30 minutos"', () {
    final r = pergunta('Pão', const ['farinha'], const ['Misture.', 'Deixe crescer por 1:30.'], 'o que diz o passo 2?');
    expect(r.responseText, contains('1 hora e 30 minutos'));
    expect(r.responseText, isNot(contains('1:30')));
  });

  test('L5: receita sem passos não promete resposta livre', () {
    final semNada = pergunta('Vazia', const [], const [], 'repete').responseText;
    expect(semNada, isNot(contains('o que quiser')));
    expect(semNada, contains('Edite a receita'));
  });

  // P28 miúdos (DONO 2026-12-20, "ok" à recomendação do analista)
  test('P28: "micro" sozinho conta como micro-ondas ("leve ao micro por 1:30")', () {
    final r = pergunta('Caneca', const ['farinha'], const ['Leve ao micro por 1:30.'], 'qual o tempo total?');
    expect(r.responseText, contains('1 minuto e 30 segundos'));
    expect(r.responseText, isNot(contains('hora')));
  });

  test('P28: "Micro" com maiúscula também conta; "microfone" e "microverdes" não', () {
    expect(total(const ['Aqueça no Micro por 0:45.']), contains('45 segundos'));
    expect(total(const ['Ligue o microfone e deixe descansar por 1:30.']), contains('1 hora e 30 minutos'));
  });
}
