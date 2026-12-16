// Testador, lote 2026-12-14 (T-225, BUG-M4-09, T-322): bordas não cobertas.
// RN-003 (tempo só o que a receita diz) e RN-004 (aviso de cozimento).
// Defeitos encontrados ficam com skip: 'BUG-L5x' (docs/testes/RELATORIO.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  const aviso = 'Antes de servir, corte um pedaço';

  RecipeAssistantIntent pergunta(List<String> passos, String fala,
      {int passo = 0, bool cozinhando = false, String titulo = 'Teste', List<String> ingredientes = const ['farinha']}) {
    return LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: titulo,
      ingredients: ingredientes,
      instructions: passos,
      currentStepIndex: passo,
      mode: cozinhando ? RecipeAssistantModes.passos : null,
    )).interpret(fala);
  }

  String total(String passo2) =>
      pergunta(['Misture por 10 minutos.', passo2], 'quanto tempo leva a receita toda?').responseText;

  group('T-225 RN-003: formatos de tempo somados como um só', () {
    for (final (passo, esperado) in [
      ('Asse por 1:30.', '1 hora e 40 minutos'),
      ('Asse por 1:30 h.', '1 hora e 40 minutos'),
      ('Asse por 1h 30min.', '1 hora e 40 minutos'),
      ('Asse por 1 hora e 30 minutos.', '1 hora e 40 minutos'),
      ('Asse por duas horas e meia.', '2 horas e 40 minutos'),
      ('Asse por 2h e meia.', '2 horas e 40 minutos'),
    ]) {
      test('"$passo" → total $esperado', () => expect(total(passo), contains(esperado)));
    }

    test('"Asse às 10:30." é horário, não duração', () {
      expect(total('Asse às 10:30.'), contains('O único tempo indicado é 10 minutos'));
    });

    test('"proporção 1:2" não vira tempo', () {
      expect(total('Use arroz e água na proporção 1:2 e cozinhe por 20 minutos.'), contains('cerca de 30 minutos'));
    });

    test('BUG-L50: faixa "1:30 a 2:00" não pode somar as duas pontas', () {
      // Obtido: "cerca de 3 horas e 40 minutos: ... 1h30 no passo 2 e 2h00 no passo 2"
      final r = total('Asse por 1:30 a 2:00.');
      expect(r, isNot(contains('3 horas')));
      // Vale a ponta maior, como em "20 a 30 minutos": 10 min + 2 h
      expect(r, contains('2 horas e 10 minutos'));
    });

    test('BUG-L50: faixa "20 a 30 minutos" segue valendo a ponta maior', () {
      expect(total('Asse por 20 a 30 minutos.'), contains('40 minutos'));
    });

    test('faixa invertida "1h30 a 1h" vale a maior ponta', () {
      final r = total('Asse por 1h30 a 1h.');
      expect(r, contains('1 hora e 40 minutos'));
      expect(r, isNot(contains('2 horas')));
    });

    test('BUG-L50: "1h a 1h30" é uma faixa só', () {
      expect(total('Asse por 1h a 1h30.'), contains('1 hora e 40 minutos'));
    });

    test('BUG-L51: "pelas 10:30" é horário, não 10 horas e 30 minutos', () {
      expect(total('Asse pelas 10:30.'), contains('O único tempo indicado é 10 minutos'));
    });

    test('BUG-L52: "1 h e 30" (sem "min") soma 1 hora e 30 minutos', () {
      // Obtido: "cerca de 1 hora e 10 minutos: 10 minutos no passo 1 e 1 h no passo 2"
      expect(total('Asse por 1 h e 30.'), contains('1 hora e 40 minutos'));
    });

    test('BUG-L52: "1 minuto e 30 segundos" é um tempo só, não dois do mesmo passo', () {
      // Obtido: "10 minutos no passo 1, 1 minuto no passo 2 e 30 segundos no passo 2"
      expect(total('Aqueça por 1 minuto e 30 segundos.'), isNot(contains('1 minuto no passo 2 e 30 segundos no passo 2')));
    });
  });

  group('BUG-M4-09 RN-003: preaquecer sem passo próprio', () {
    const assar = ['Misture.', 'Asse por 40 minutos.'];
    const naoInforma = 'A receita não informa um tempo para preaquecer o forno.';

    test('"quanto tempo pré-aqueço o forno?" (hífen/acento)', () {
      final r = pergunta(assar, 'quanto tempo pré-aqueço o forno?');
      expect(r.responseText, naoInforma);
      expect(r.confidence, lessThan(0.85));
    });

    test('cozinhando no passo de assar, "quanto tempo preaqueço?" não devolve os 40 minutos', () {
      expect(pergunta(assar, 'quanto tempo preaqueço?', passo: 1, cozinhando: true).responseText, naoInforma);
    });

    test('receita sem forno: "quanto tempo preaqueço?" não inventa tempo', () {
      expect(pergunta(['Misture.', 'Cozinhe por 20 minutos.'], 'quanto tempo preaqueço?').responseText, naoInforma);
    });

    test('passo "Preaqueça o forno a 180 graus." sem tempo: aponta o passo 1 sem tempo', () {
      final r = pergunta(['Preaqueça o forno a 180 graus.', 'Asse por 40 minutos.'], 'quanto tempo preaqueço?');
      expect(r.responseText, contains('não informa um tempo para o passo 1'));
    });

    for (final fala in ['quanto tempo aqueço o forno?', 'quanto tempo leva pra aquecer o forno?']) {
      test('BUG-L53: "$fala" não responde com o tempo de assar', () {
        // Obtido: "No passo 2: Asse por 40 minutos." (40 min de assar lidos como aquecimento)
        expect(pergunta(assar, fala).responseText, naoInforma);
      });
    }
  });

  group('T-225 RN-003: alimento citado em passo que cozinha x que não cozinha', () {
    test('"quanto tempo a água ferve?" aponta "Ferva a água." sem tempo', () {
      final r = pergunta(['Ferva a água.', 'Cozinhe o macarrão por 8 minutos.'], 'quanto tempo a água ferve?',
          titulo: 'Macarrão', ingredientes: const ['água', 'macarrão']);
      expect(r.responseText, contains('não informa um tempo para o passo 1'));
    });

    test('"quanto tempo o arroz cozinha?" com "Lave o arroz." responde o passo de cozinhar', () {
      final r = pergunta(['Lave o arroz.', 'Refogue o alho.', 'Junte água e cozinhe por 20 minutos.'],
          'quanto tempo o arroz cozinha?', titulo: 'Arroz', ingredientes: const ['arroz', 'alho', 'água']);
      expect(r.responseText, contains('20 minutos'));
    });

    test('"quanto tempo refogo o alho?" aponta o refogado sem tempo', () {
      final r = pergunta(['Lave o arroz.', 'Refogue o alho.', 'Junte água e cozinhe por 20 minutos.'],
          'quanto tempo refogo o alho?', titulo: 'Arroz', ingredientes: const ['arroz', 'alho', 'água']);
      expect(r.responseText, contains('não informa um tempo para o passo 2'));
    });

    test('título "Frango Assado": "quanto tempo asso o frango?" aponta "Asse o frango." sem tempo', () {
      final r = pergunta(['Tempere o frango.', 'Asse o frango.', 'Deixe descansar por 10 minutos.'],
          'quanto tempo asso o frango?', titulo: 'Frango Assado', ingredientes: const ['frango']);
      expect(r.responseText, contains('não informa um tempo para o passo 2'));
    });

    test('emoji na fala e no passo não atrapalha', () {
      final r = pergunta(['Lave o feijão 🫘.', 'Cozinhe por 30 minutos.'], 'quanto tempo o feijão leva? 🫘',
          titulo: 'Feijão', ingredientes: const ['feijão']);
      expect(r.responseText, contains('30 minutos'));
    });

    test('BUG-L54: cozinhando no passo "Lave o feijão", "quanto tempo o feijão leva?" responde o passo que cozinha', () {
      // Obtido: "A receita não informa um tempo para o passo 1. Ele diz: Lave o feijão."
      final r = pergunta(['Lave o feijão.', 'Cozinhe o feijão por 30 minutos.'], 'quanto tempo o feijão leva?',
          cozinhando: true, titulo: 'Feijão', ingredientes: const ['feijão']);
      expect(r.responseText, contains('30 minutos'));
    });
  });

  group('T-322 RN-004: lombo/pernil', () {
    String ler(String passo) => pergunta(['Tempere.', passo], 'próximo passo', cozinhando: true).responseText;

    for (final passo in [
      'ASSE O LOMBO DE CORDEIRO POR 40 MINUTOS.',
      'Asse o lombo  de  cordeiro por 40 minutos.',
      'Asse o lombo de\ncordeiro por 40 minutos.',
      'Asse o pernil de cabritos por 3 horas.',
      'Asse o lombo do boi por 40 minutos.', // T-337: não é porco (analista 2026-12-15)
    ]) {
      test('sem aviso: "${passo.replaceAll('\n', ' ')}"', () => expect(ler(passo), isNot(contains(aviso))));
    }

    for (final passo in [
      'Asse o lombo de cordeiro e o lombo por 40 minutos.',
      'Asse o pernil de cordeiro com linguiça por 3 horas.',
    ]) {
      test('com aviso: "$passo"', () => expect(ler(passo), contains(aviso)));
    }

    for (final passo in ['Asse os lombos por 40 minutos.', 'Asse os pernis por 3 horas.']) {
      test('BUG-L55: plural "$passo" recebe o aviso de porco', () => expect(ler(passo), contains(aviso)));
    }
  });
}
