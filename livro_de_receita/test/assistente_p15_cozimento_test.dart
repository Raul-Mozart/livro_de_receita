// P15 (2026-12-13): passo que cozinha ave, carne moída ou porco é lido como
// está, com aviso curto de como conferir; sem cozimento, sem aviso (RN-004 × RN-002).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const aviso = 'Antes de servir, corte um pedaço: por dentro não pode ficar rosado e o caldo deve sair claro.';
  const passos = [
    'Corte o frango em cubos.',
    'Frite o frango por 10 minutos.',
    'Grelhe o hambúrguer por 2 minutos de cada lado e sirva malpassado.',
    'Asse o peixe por 20 minutos.',
  ];

  LocalRecipeInterpreter em(int passo) => LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: 'Teste',
        ingredients: const ['frango', 'hambúrguer', 'peixe'],
        instructions: passos,
        currentStepIndex: passo,
        mode: RecipeAssistantModes.passos,
      ));

  test('passo sem cozimento: sem aviso', () {
    final r = em(1).interpret('volta para o passo 1');
    expect(r.responseText, contains('Corte o frango'));
    expect(r.responseText, isNot(contains(aviso)));
  });

  test('frango frito: lê o passo e avisa', () {
    final r = em(0).interpret('próximo passo');
    expect(r.responseText, contains('Frite o frango por 10 minutos'));
    expect(r.responseText, contains(aviso));
  });

  test('hambúrguer malpassado: lê como está + aviso, sem trocar o tempo', () {
    final r = em(1).interpret('próximo passo');
    expect(r.responseText, contains('2 minutos de cada lado'));
    expect(r.responseText, contains('malpassado'));
    expect(r.responseText, contains(aviso));
    expect(r.stepIndex, 2);
  });

  test('peixe não recebe aviso automático', () {
    final r = em(2).interpret('próximo passo');
    expect(r.responseText, contains('Asse o peixe'));
    expect(r.responseText, isNot(contains(aviso)));
  });

  test('explicar e tempo do passo também avisam', () {
    expect(em(1).interpret('explica esse passo').responseText, contains(aviso));
    expect(em(1).interpret('quanto tempo nesse passo?').responseText, contains(aviso));
  });
}
