// T-338 (RN-001/RN-003, decisão do analista 2026-12-15): pergunta de tempo ou
// fogo sobre alimento que a receita não cita não recebe o tempo de outro passo.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  RecipeAssistantIntent pergunta(String fala,
      {String titulo = 'Macarrão ao sugo',
      List<String> ingredientes = const ['500 g de macarrão', 'molho de tomate', 'sal'],
      List<String> passos = const ['Ferva a água com sal.', 'Cozinhe o macarrão por 10 minutos.', 'Misture o molho.']}) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: titulo,
      ingredients: ingredientes,
      instructions: passos,
      currentStepIndex: 0,
      mode: null,
    )).interpret(fala);
  }

  test('"quanto tempo cozinha o arroz?" no macarrão: não fala de arroz, sem tempo de outro passo', () {
    final r = pergunta('quanto tempo cozinha o arroz?');
    expect(r.responseText, 'A receita não fala de arroz. Os ingredientes são: macarrão, molho de tomate e sal.');
    expect(r.responseText, isNot(contains('10 minutos')));
    expect(r.confidence, lessThan(0.85));
  });

  test('"quanto tempo cozinha o frango?" idem', () {
    expect(pergunta('quanto tempo cozinha o frango?').responseText, startsWith('A receita não fala de frango.'));
  });

  test('RN-001: "quanto tempo cozinha feijão?" em receita de bolo', () {
    final r = pergunta('quanto tempo cozinha feijão?',
        titulo: 'Bolo de cenoura', ingredientes: const ['3 cenouras', '2 xícaras de farinha'], passos: const ['Bata tudo.', 'Asse por 40 minutos.']);
    expect(r.responseText, startsWith('A receita não fala de feijão.'));
    expect(r.responseText, isNot(contains('40 minutos')));
  });

  test('receita sem ingredientes: só a primeira frase', () {
    final r = pergunta('quanto tempo cozinha o arroz?', ingredientes: const []);
    expect(r.responseText, 'A receita não fala de arroz.');
  });

  test('alimento da receita segue o caminho normal', () {
    expect(pergunta('quanto tempo cozinha o macarrão?').responseText, contains('10 minutos'));
    expect(pergunta('quanto tempo cozinha os macarrões?').responseText, contains('10 minutos'));
  });

  test('palavra só num passo (água) ou genérica (massa, molho) segue o caminho normal', () {
    for (final fala in ['quanto tempo ferve a água?', 'quanto tempo cozinha a massa?', 'quanto tempo leva o molho?']) {
      expect(pergunta(fala).responseText, isNot(contains('não fala de')), reason: fala);
    }
  });

  test('perguntas sem alimento não disparam', () {
    for (final fala in [
      'quanto tempo leva?',
      'quanto tempo cozinha?',
      'quanto tempo leva no forno?',
      'quanto tempo fica pronto?',
      'quanto tempo leva a receita toda?',
      'quanto tempo demora para ficar pronto?',
      'quanto tempo leva tudo?',
      'quanto tempo cozinha em fogo baixo?',
      'qual o tempo total?',
      'quanto tempo leva cada passo?',
    ]) {
      expect(pergunta(fala).responseText, isNot(contains('não fala de')), reason: fala);
    }
  });

  test('"a receita leva arroz?" mantém a resposta de presença', () {
    expect(pergunta('a receita leva arroz?').responseText, startsWith('Não, essa receita não leva arroz.'));
  });

  test('fogo de alimento que a receita não cita', () {
    expect(pergunta('qual o fogo do arroz?').responseText, startsWith('A receita não fala de arroz.'));
  });

  // Reconferência do analista (N1..N3, 2026-12-15): lado seguro
  test('N2: "pera aí, quanto tempo falta?" não é a fruta', () {
    expect(pergunta('pera aí, quanto tempo falta?').responseText, isNot(contains('não fala de')));
  });

  test('N1: termo-família segue o caminho normal (peixe no salmão, macarrão no penne)', () {
    final peixe = pergunta('quanto tempo assa o peixe?',
        titulo: 'Salmão assado', ingredientes: const ['1 posta de salmão'], passos: const ['Asse o salmão por 20 minutos.']);
    expect(peixe.responseText, contains('20 minutos'));
    final penne = pergunta('quanto tempo cozinha o macarrão?',
        titulo: 'Penne', ingredientes: const ['penne'], passos: const ['Cozinhe o penne por 11 minutos.']);
    expect(penne.responseText, contains('11 minutos'));
  });

  test('N1: frango com cortes (coxa, sobrecoxa) conta como presente', () {
    final r = pergunta('quanto tempo asso o frango?',
        titulo: 'Assado', ingredientes: const ['8 sobrecoxas'], passos: const ['Asse as sobrecoxas por 50 minutos.']);
    expect(r.responseText, isNot(contains('não fala de')));
  });

  test('N3: nome de prato (manjar) segue o caminho normal', () {
    final r = pergunta('quanto tempo gela o manjar?',
        titulo: 'Doce de coco com ameixa', ingredientes: const ['coco', 'ameixa'], passos: const ['Leve à geladeira por 4 horas.']);
    expect(r.responseText, isNot(contains('não fala de')));
  });
}
