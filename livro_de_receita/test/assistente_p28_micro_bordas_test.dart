// P28 / RN-003 (testador, 2026-12-20): "micro" sozinho conta como micro-ondas
// (regex micro(?: ?ondas)?); palavras que só começam com "micro" não.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  String total(List<String> passos) => LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Caneca',
        ingredients: const ['farinha'],
        instructions: passos,
        currentStepIndex: 0,
      )).interpret('qual o tempo total?').responseText;

  test('P28: "micro" sozinho é micro-ondas: 1:30 = 1 minuto e 30 segundos', () {
    final r = total(const ['Leve ao micro por 1:30.']);
    expect(r, contains('1 minuto e 30 segundos'));
    expect(r, isNot(contains('hora')));
  });

  test('P28: "Micro" em maiúscula e "MICRO-ONDAS" também', () {
    expect(total(const ['Micro por 1:30.']), contains('1 minuto e 30 segundos'));
    expect(total(const ['LEVE AO MICRO-ONDAS POR 1:30.']), contains('1 minuto e 30 segundos'));
    expect(total(const ['Leve ao micro ondas por 1:30.']), contains('1 minuto e 30 segundos'));
  });

  test('P28: soma 1:30 + 2:00 no micro = 3 minutos e 30 segundos', () {
    final r = total(const ['Leve ao micro por 1:30.', 'Mexa e volte ao micro por 2:00.']);
    expect(r, contains('3 minutos e 30 segundos'));
    expect(r, isNot(contains('hora')));
  });

  test('P28: soma 9:30 + 0:40 no micro = 10 minutos (10 min 10 s arredonda)', () {
    final r = total(const ['Leve ao micro por 9:30.', 'Volte ao micro por 0:40.']);
    expect(r, contains('10 minutos'));
    expect(r, isNot(contains('hora')));
  });

  test('RN-003: "microfone" e "microverdes" não são micro-ondas (1:30 = 1 hora e 30 minutos)', () {
    expect(total(const ['Decore com microverdes e deixe descansar por 1:30.', 'Sirva.']), contains('1 hora e 30 minutos'));
    expect(total(const ['Use o microfone e deixe descansar por 1:30.', 'Sirva.']), contains('1 hora e 30 minutos'));
    expect(total(const ['Use o microrralador e deixe gelar por 1:30.', 'Sirva.']), contains('1 hora e 30 minutos'));
  });

  test('RN-003: "micro-verdes" com hífen não é micro-ondas', () {
    expect(total(const ['Decore com micro-verdes e deixe gelar por 1:30.', 'Sirva.']), contains('1 hora e 30 minutos'));
  }); // BUG-L68 corrigido

  test('RN-003: "micro" em outro passo não muda "Deixe gelar por 1:30."', () {
    final r = total(const ['Derreta o chocolate no micro.', 'Deixe gelar por 1:30.']);
    expect(r, contains('1 hora e 30 minutos'));
  });
}
