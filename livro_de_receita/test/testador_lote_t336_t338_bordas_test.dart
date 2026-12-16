// Testador, lote 2026-12-15 (base 108b7b5): bordas de T-336 (BUG-L50, faixa de
// tempo) e T-338 (RN-003 "alimento que a receita não cita").
// Defeitos encontrados ficam com skip: 'BUG-L5x/L6x' (docs/testes/RELATORIO.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  RecipeAssistantIntent pergunta(List<String> passos, String fala,
      {String titulo = 'Teste', List<String> ingredientes = const ['farinha'], int passo = 0, bool cozinhando = false}) {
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

  group('T-336 / BUG-L50 RN-003: faixa no mesmo passo vale a ponta maior', () {
    for (final (passo, esperado) in [
      ('Asse por 1:30 ou 2:00.', 'cerca de 2 horas e 10 minutos'),
      ('Asse de 20 a 30 minutos.', 'cerca de 40 minutos'),
      ('Asse por 20 até 30 minutos.', 'cerca de 40 minutos'),
      ('Asse por 20 ou 30 minutos.', 'cerca de 40 minutos'),
      ('Asse por 1 hora a 1 hora e meia.', 'cerca de 1 hora e 40 minutos'),
      ('Asse por 40 minutos a 1 hora.', 'cerca de 1 hora e 10 minutos'),
      ('Asse por 2h a 2h30.', 'cerca de 2 horas e 40 minutos'),
      ('Asse por 1:30 a 2 horas.', 'cerca de 2 horas e 10 minutos'),
      ('Asse por 1:30h a 2h.', 'cerca de 2 horas e 10 minutos'),
      ('Asse 1 hora ou 2 horas.', 'cerca de 2 horas e 10 minutos'),
      ('Cozinhe 10 minutos a 15 minutos.', 'cerca de 25 minutos'),
      // micro-ondas: 1:00 a 1:30 = 1 a 1,5 minuto → 10 + 1,5 = 11,5 ≈ 12
      ('Leve ao micro-ondas por 1:00 a 1:30.', 'cerca de 12 minutos'),
      ('Asse por 1:30 a 2:00 e depois deixe 10 minutos.', 'cerca de 2 horas e 20 minutos'),
    ]) {
      test('"$passo" → $esperado', () => expect(total(passo), contains(esperado)));
    }

    test('"10 minutos a 180 graus" não vira faixa (temperatura)', () {
      expect(total('Asse por 10 minutos a 180 graus.'), contains('cerca de 20 minutos'));
      expect(total('Asse por 10 minutos a 180°C.'), contains('cerca de 20 minutos'));
    });

    test('"10 minutos, ou até amolecer, e depois 5 minutos" são dois tempos', () {
      expect(total('Cozinhe por 10 minutos, ou até amolecer, e depois 5 minutos.'), contains('cerca de 25 minutos'));
    });

    test('"5 minutos ou mais" não junta com o tempo anterior do passo', () {
      expect(total('Deixe 10 minutos a fogo baixo e 5 minutos ou mais.'), contains('cerca de 25 minutos'));
    });

    test('faixa em passos diferentes não junta', () {
      final r = pergunta(['Asse por 20 minutos.', 'a 30 minutos descanse.'], 'quanto tempo leva a receita toda?').responseText;
      expect(r, contains('cerca de 50 minutos'));
    });

    test('fala do passo: "1:00 a 1:30" no micro-ondas por extenso', () {
      final r = pergunta(['Misture.', 'Leve ao micro-ondas por 1:00 a 1:30.'], 'ler passo 2').responseText;
      expect(r, contains('1 minuto a 1 minuto e 30 segundos'));
    });

    test('pergunta do passo com faixa "1:30 a 2:00": fala por extenso', () {
      final r = pergunta(['Misture.', 'Asse por 1:30 a 2:00.'], 'quanto tempo asso?').responseText;
      expect(r, contains('1 hora e 30 minutos a 2 horas'));
    });

    test('BUG-L60: "1:30 até 2:00" perde a ponta maior (lido como horário)', () {
      // Obtido: "cerca de 1 hora e 40 minutos: 10 minutos no passo 1 e 1h30 no passo 2"
      expect(total('Asse por 1:30 até 2:00.'), contains('cerca de 2 horas e 10 minutos'));
    });

    test('BUG-L61: faixa com hífen em horas soma as duas pontas', () {
      // Obtido: "cerca de 3 horas e 40 minutos" / "2 horas e 40 minutos"
      expect(total('Asse por 1:30 - 2:00.'), contains('cerca de 2 horas e 10 minutos'));
      expect(total('Asse por 1h-1h30.'), contains('cerca de 1 hora e 40 minutos'));
    });
  });

  group('T-338 RN-003: alimento que a receita não cita', () {
    const titulo = 'Macarrão ao sugo';
    const ing = ['500 g de macarrão', 'molho de tomate', 'sal'];
    const passos = ['Ferva a água com sal.', 'Cozinhe o macarrão por 10 minutos.', 'Misture o molho.'];
    String macarrao(String fala, {bool cozinhando = false}) =>
        pergunta(passos, fala, titulo: titulo, ingredientes: ing, cozinhando: cozinhando, passo: cozinhando ? 1 : 0).responseText;
    const naoFala = 'A receita não fala de';

    for (final (fala, alimento) in [
      ('quanto tempo cozinha a batata?', 'batata'),
      ('quanto tempo cozinha o FRANGO?', 'frango'),
      ('quanto tempo cozinha o frango 🍗?', 'frango'),
      ('quanto tempo frito o frango?', 'frango'),
      ('por quanto tempo cozinho o arroz?', 'arroz'),
      ('quanto tempo leva pra cozinhar o arroz?', 'arroz'),
      ('quanto tempo cozinha ovos?', 'ovos'),
      ('quanto tempo cozinha o arroz integral?', 'arroz'),
      ('quanto tempo cozinha arroz e feijão?', 'arroz'),
      ('qual o tempo do arroz?', 'arroz'),
      ('qual a temperatura do arroz?', 'arroz'),
      ('em que fogo cozinho o arroz?', 'arroz'),
      ('quanto tempo cozinha a cebola?', 'cebola'),
    ]) {
      test('"$fala" → não fala de $alimento, sem tempo de outro passo', () {
        final r = macarrao(fala);
        expect(r, startsWith('$naoFala $alimento.'));
        expect(r, isNot(contains('10 minutos')));
      });
    }

    test('cozinhando no passo 2: "quanto tempo cozinha o arroz?" também recusa', () {
      expect(macarrao('quanto tempo cozinha o arroz?', cozinhando: true), startsWith('$naoFala arroz.'));
    });

    for (final fala in [
      'quanto tempo cozinho?',
      'quanto tempo cozinho o macarrão?',
      'quanto tempo leva esse macarrão?',
      'quanto tempo cozinha meu macarrão?',
      'quanto tempo cozinha o macarrão ao sugo?',
      'quanto tempo fica pronto?',
      'quanto tempo leva pra ficar pronto?',
      'quanto tempo fica no fogo?',
      'quanto tempo leva no fogão?',
      'quanto tempo leva esse prato?',
      'quanto tempo leva essa receita?',
      'qual o tempo dessa receita?',
      'qual o tempo de preparo?',
      'quanto tempo demora o preparo?',
      'qual o tempo de forno?',
      'quanto tempo demora isso?',
      'quanto tempo cozinha mesmo?',
      'quanto tempo cozinha mais?',
      'quanto tempo cozinha al dente?',
      'quanto tempo fica al dente?',
      'quanto tempo cozinha sem tampa?',
      'quanto tempo cozinha mexendo?',
      'quanto tempo fica cozinhando?',
      'quanto tempo leva esse passo?',
      'quanto tempo leva a etapa 2?',
      'quanto tempo leva no máximo?',
      'quanto tempo leva a mais?',
      'quanto tempo leva a massa?',
      'quanto tempo cozinha 🍝?',
      'quanto tempo leva o forno pra esquentar?',
      'qual o fogo do molho?',
    ]) {
      test('pergunta legítima não recusa: "$fala"', () => expect(macarrao(fala), isNot(contains(naoFala))));
    }

    group('bolo (título com "bolo", BUG-M4-14)', () {
      String bolo(String fala, {String titulo = 'Bolo de cenoura'}) => pergunta(
            ['Bata tudo no liquidificador.', 'Despeje na forma.', 'Asse por 40 minutos.'],
            fala,
            titulo: titulo,
            ingredientes: const ['3 cenouras', '2 xícaras de farinha', '3 ovos'],
          ).responseText;
      for (final fala in [
        'quanto tempo asso o bolo?',
        'quanto tempo asso o bolinho?',
        'quanto tempo asso a torta?',
        'quanto tempo assa a massa?',
        'quanto tempo asso na forma?',
        'quanto tempo fica no forno?',
        'quanto tempo leva a cobertura?',
      ]) {
        test('"$fala" → 40 minutos', () => expect(bolo(fala), contains('40 minutos')));
      }
      test('título sem "bolo" ("Da vovó"): "quanto tempo asso o bolo?" → 40 minutos', () {
        expect(bolo('quanto tempo asso o bolo?', titulo: 'Da vovó'), contains('40 minutos'));
      });
    });

    test('BUG-L56: "qual o tempo de cozimento?" (e "fervura") recusa como se fosse alimento', () {
      // Obtido: "A receita não fala de cozimento. Os ingredientes são: ..." (antes do lote: o tempo do passo 2)
      for (final fala in [
        'qual o tempo de cozimento?',
        'quanto tempo demora o cozimento?',
        'quanto tempo demora a fervura?',
      ]) {
        expect(macarrao(fala), contains('10 minutos'), reason: fala);
      }
      expect(macarrao('qual o tempo de cozimento?', cozinhando: true), contains('10 minutos'));
    });

    test('BUG-L57: adjetivo, particípio ou advérbio depois do verbo vira "alimento"', () {
      // Obtido: "A receita não fala de bom/macio/cozido/dourado/crocante/tampado/resto/primeiro/próximo/sozinho."
      for (final fala in [
        'quanto tempo fica bom?',
        'quanto tempo fica macio?',
        'quanto tempo fica cozido?',
        'quanto tempo fica dourado?',
        'quanto tempo fica crocante?',
        'quanto tempo cozinha tampado?',
        'quanto tempo cozinha destampado?',
        'quanto tempo cozinha o resto?',
        'quanto tempo cozinha o restante?',
        'quanto tempo cozinha primeiro?',
        'quanto tempo leva o próximo passo?',
        'quanto tempo leva sozinho?',
      ]) {
        expect(macarrao(fala), isNot(contains(naoFala)), reason: fala);
      }
    });

    test('BUG-L58: alimento antes do verbo ou com "deixo"/"pro" recebe o tempo de outro passo', () {
      // Obtido: "No passo 2: Cozinhe o macarrão por 10 minutos." (RN-003: nunca o tempo de outro passo)
      for (final fala in [
        'quanto tempo o arroz cozinha?',
        'quanto tempo deixo o arroz?',
        'quanto tempo pro arroz?',
        'quanto tempo de forno pro frango?',
      ]) {
        final r = macarrao(fala);
        expect(r, isNot(contains('10 minutos')), reason: fala);
      }
    });

    test('BUG-L59: "quanto tempo leva <advérbio/processo/palavra do título>?" responde que a receita não leva', () {
      // Obtido: "Não, essa receita não leva geralmente/aproximadamente/cozimento/fervura/sugo." (anterior ao lote)
      for (final fala in [
        'quanto tempo leva geralmente?',
        'quanto tempo leva aproximadamente?',
        'quanto tempo leva o cozimento?',
        'quanto tempo leva a fervura?',
        'quanto tempo leva o sugo?',
      ]) {
        final r = macarrao(fala);
        expect(r, isNot(contains('não leva')), reason: fala);
        expect(r, contains('10 minutos'), reason: fala);
      }
    });
  });
}
