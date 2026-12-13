// M4 / RN-003 (decisão do dono, 2026-12-13): perguntou o tempo de um passo que
// não informa tempo, mas outro passo informa → "a receita não informa" para o
// passo perguntado, sem citar o tempo do outro passo, e a IA completa com a
// referência geral (confiança abaixo do limite).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const limite = RecipeAssistantService.backendConfidenceThreshold;
  const passos = [
    'Refogue a cebola no azeite.',
    'Junte o tomate e deixe apurar.',
    'Cozinhe o macarrão por 10 minutos.',
    'Misture o molho ao macarrão.',
  ];

  LocalRecipeInterpreter interpretador({int passo = 0, String? modo}) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Macarrão ao sugo',
      ingredients: const ['500 g de macarrão', 'tomate', 'cebola'],
      instructions: passos,
      currentStepIndex: passo,
      mode: modo,
    ));
  }

  void semTempoDoOutroPasso(RecipeAssistantIntent r, int passoHumano) {
    expect(r.action, 'recipe_info');
    expect(r.responseText, contains('não informa um tempo para o passo $passoHumano'));
    expect(r.responseText, isNot(contains('10 minutos')));
    expect(r.confidence, lessThan(limite));
  }

  test('cozinhando num passo sem tempo: não cita o tempo de outro passo', () {
    final r = interpretador(passo: 1, modo: RecipeAssistantModes.passos).interpret('quanto tempo leva?');
    semTempoDoOutroPasso(r, 2);
  });

  test('pergunta cita passo sem tempo (cebola): não responde com o macarrão', () {
    final r = interpretador().interpret('quanto tempo refogo a cebola?');
    semTempoDoOutroPasso(r, 1);
  });

  test('pergunta pelo número de um passo sem tempo', () {
    final r = interpretador().interpret('quanto tempo leva o passo 2?');
    semTempoDoOutroPasso(r, 2);
  });

  test('passo com tempo continua respondendo da receita, sem IA', () {
    final r = interpretador().interpret('quanto tempo cozinha o macarrão?');
    expect(r.responseText, contains('10 minutos'));
    expect(r.confidence, greaterThanOrEqualTo(limite));
  });
}
