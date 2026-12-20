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

  test('N1/T-357: termo-família presente pelo membro (peixe no salmão, macarrão no penne)', () {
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
  // T-357 (RN-003, DONO 2026-12-20, opção b): mapa de famílias de termos
  group('T-357 famílias', () {
    String fala(String f, String titulo, List<String> ings, List<String> passos) =>
        pergunta(f, titulo: titulo, ingredientes: ings, passos: passos).responseText;

    test('peixe na receita de salmão: tempo do passo do salmão', () {
      final r = fala('quanto tempo assa o peixe?', 'Salmão assado', const ['1 posta de salmão', 'limão'],
          const ['Tempere o salmão com limão.', 'Asse o salmão por 25 minutos.']);
      expect(r, contains('25 minutos'));
      expect(r, isNot(contains('não fala de')));
    });

    test('peixe na receita de frango: não fala de peixe', () {
      expect(fala('quanto tempo cozinha o peixe?', 'Frango assado', const ['frango', 'alho', 'sal'], const ['Asse o frango por 50 minutos.']),
          'A receita não fala de peixe. Os ingredientes são: frango, alho e sal.');
    });

    test('outro membro da família não conta: salmão na tilápia', () {
      expect(fala('quanto tempo assa o salmão?', 'Tilápia grelhada', const ['tilápia'], const ['Grelhe a tilápia por 8 minutos.']),
          startsWith('A receita não fala de salmão.'));
    });

    test('membro na fala, termo geral na receita: tilápia no "Peixe ao forno"', () {
      expect(fala('quanto tempo assa a tilápia?', 'Peixe ao forno', const ['1 kg de peixe'], const ['Asse o peixe por 30 minutos.']),
          isNot(contains('não fala de')));
    });

    test('macarrão no espaguete; macarrão no bolo dispara', () {
      expect(fala('quanto tempo cozinha o macarrão?', 'Espaguete à carbonara', const ['espaguete', 'bacon'],
          const ['Cozinhe o espaguete por 9 minutos.']), contains('9 minutos'));
      expect(fala('quanto tempo cozinha o macarrão?', 'Bolo de cenoura', const ['cenoura', 'farinha'],
          const ['Despeje a massa na forma.', 'Asse por 40 minutos.']), startsWith('A receita não fala de macarrão.'));
    });

    test('porco: lombo de bacalhau não conta; lombo assado conta', () {
      expect(fala('quanto tempo assa o porco?', 'Lombo de bacalhau', const ['lombo de bacalhau'], const ['Asse por 30 minutos.']),
          startsWith('A receita não fala de porco.'));
      expect(fala('quanto tempo assa o porco?', 'Lombo assado', const ['1 kg de lombo'], const ['Asse o lombo por 60 minutos.']),
          isNot(contains('não fala de')));
    });

    test('sinônimos mandioca/aipim/macaxeira e cogumelo/champignon', () {
      expect(fala('quanto tempo cozinha a mandioca?', 'Escondidinho de aipim', const ['aipim'], const ['Cozinhe o aipim por 20 minutos.']),
          isNot(contains('não fala de')));
      expect(fala('quanto tempo refoga o cogumelo?', 'Strogonoff', const ['champignon'], const ['Refogue o champignon por 5 minutos.']),
          isNot(contains('não fala de')));
      expect(fala('quanto tempo cozinha a macaxeira?', 'Bolo de cenoura', const ['cenoura'], const ['Asse por 40 minutos.']),
          startsWith('A receita não fala de macaxeira.'));
    });

    test('marisco com "frutos do mar" na receita', () {
      expect(fala('quanto tempo cozinha o camarão?', 'Risoto de frutos do mar', const ['frutos do mar', 'arroz'],
          const ['Cozinhe por 18 minutos.']), isNot(contains('não fala de camarão')));
    });

    test('só presença: lasanha não dispara', () {
      expect(fala('quanto tempo assa a lasanha?', 'Bolo de cenoura', const ['cenoura'], const ['Asse por 40 minutos.']),
          isNot(contains('não fala de')));
    });
  });
  // Conferência do analista (2026-12-20): achados 1 e 3
  test('"dourado" (cor) não faz o peixe contar como presente', () {
    final r = pergunta('quanto tempo assa o peixe?',
        titulo: 'Frango assado', ingredientes: const ['frango'], passos: const ['Asse até ficar dourado.']);
    expect(r.responseText, startsWith('A receita não fala de peixe.'));
  });

  test('"frutos do mar" na fala: dispara se a receita não tem marisco', () {
    expect(pergunta('quanto tempo cozinha os frutos do mar?').responseText, startsWith('A receita não fala de frutos do mar.'));
    final r = pergunta('quanto tempo cozinha os frutos do mar?',
        titulo: 'Paella', ingredientes: const ['camarão', 'arroz'], passos: const ['Cozinhe o camarão por 5 minutos.']);
    expect(r.responseText, isNot(contains('não fala de')));
  });
}
