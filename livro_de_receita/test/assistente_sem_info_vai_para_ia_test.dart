// Pergunta que a receita não responde (tempo, temperatura) deve ir para a IA do
// backend: o interpretador local responde com confiança abaixo do limite.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const pergunta = 'quanto tempo em média demora para cozinhar o macarrão?';
  const limite = RecipeAssistantService.backendConfidenceThreshold;

  LocalRecipeInterpreter interpretador(List<String> passos) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Macarrão ao sugo',
      ingredients: const ['500 g de macarrão', 'molho de tomate'],
      instructions: passos,
      currentStepIndex: 1,
    ));
  }

  test('receita sem tempo: resposta local fica abaixo do limite (IA só no plano pago)', () {
    final r = interpretador(const ['Ferva a água com sal.', 'Cozinhe o macarrão.', 'Misture o molho.'])
        .interpret(pergunta);
    expect(r.action, 'recipe_info');
    expect(r.responseText, contains('não informa um tempo'));
    expect(r.confidence, lessThan(limite));
  });

  test('receita com tempo: responde localmente, sem IA', () {
    final r = interpretador(const ['Ferva a água com sal.', 'Cozinhe o macarrão por 10 minutos.', 'Misture o molho.'])
        .interpret(pergunta);
    expect(r.confidence, greaterThanOrEqualTo(limite));
    expect(r.responseText, contains('10 minutos'));
  });

  test('receita sem temperatura: resposta local fica abaixo do limite', () {
    final r = interpretador(const ['Misture tudo.', 'Leve ao forno.']).interpret('qual a temperatura do forno?');
    expect(r.confidence, lessThan(limite));
  });
}
