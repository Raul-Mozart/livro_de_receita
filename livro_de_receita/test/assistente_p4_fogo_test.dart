// P4 (2026-12-13): fogo/temperatura de um passo que não informa segue a regra
// do tempo — diz que a receita não informa para aquele passo e nunca cita o de
// outro passo. A temperatura do forno informada vale para a receita.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const passos = [
    'Refogue a cebola em fogo médio.',
    'Junte o arroz e mexa.',
    'Leve ao forno a 180 graus por 20 minutos.',
    'Para a cobertura, derreta o chocolate em fogo baixo.',
  ];

  LocalRecipeInterpreter em(int passo) => LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Teste',
        ingredients: const ['cebola', 'arroz', 'chocolate'],
        instructions: passos,
        currentStepIndex: passo,
        mode: RecipeAssistantModes.passos,
      ));

  test('passo atual sem fogo: não cita o fogo de outro passo', () {
    final r = em(1).interpret('qual o fogo?');
    expect(r.responseText, contains('não informa o fogo para o passo 2'));
    expect(r.responseText, isNot(contains('médio')));
    expect(r.responseText, isNot(contains('baixo')));
    expect(r.confidence, lessThan(0.75));
  });

  test('passo atual com fogo: responde o dele', () {
    final r = em(0).interpret('qual o fogo?');
    expect(r.responseText, contains('fogo médio'));
    expect(r.responseText, isNot(contains('baixo')));
  });

  test('pergunta que nomeia outro passo responde aquele passo', () {
    final r = em(0).interpret('qual o fogo da cobertura?');
    expect(r.responseText, contains('fogo baixo'));
  });

  test('passo N perguntado sem temperatura', () {
    final r = em(0).interpret('qual a temperatura do passo 2?');
    expect(r.responseText, contains('não informa a temperatura para o passo 2'));
    expect(r.responseText, isNot(contains('180')));
  });

  test('temperatura do forno continua sendo dita', () {
    final r = em(1).interpret('qual a temperatura do forno?');
    expect(r.responseText, contains('180 graus'));
  });
}
