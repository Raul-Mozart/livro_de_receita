// Testador, 2026-12-20 · bordas do lote da26359 + a5a33ed (base fbdc859):
// T-357 famílias de alimentos (RN-003), P4 temperatura no preparo (RN-003),
// T-283 "lê o próximo" separando ingredientes (RN-005).
// Casos com `skip: 'BUG-Lnn ...'` documentam defeito aberto (docs/testes/RELATORIO.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';

void main() {
  RecipeAssistantIntent pergunta(String fala, String titulo, List<String> ingredientes, List<String> passos,
          {String? modo, int passo = 0, List<bool>? marcados, int atual = 0}) =>
      LocalRecipeInterpreter(RecipeAssistantService.buildContext(
        title: titulo,
        ingredients: ingredientes,
        instructions: passos,
        currentStepIndex: passo,
        ingredientChecked: marcados,
        currentIngredientIndex: atual,
        mode: modo,
      )).interpret(fala);

  String fala(String f, String t, List<String> i, List<String> p) => pergunta(f, t, i, p).responseText;

  group('T-357 bordas do mapa de famílias (RN-003)', () {
    test('plural e caixa alta na fala: "peixes", "PEIXE" na receita de frango disparam', () {
      expect(fala('quanto tempo assa os peixes?', 'Frango', const ['frango'], const ['Asse o frango por 50 minutos.']),
          startsWith('A receita não fala de peixe'));
      expect(fala('quanto tempo cozinha o PEIXE?', 'Frango', const ['frango'], const ['Asse o frango por 50 minutos.']),
          startsWith('A receita não fala de peixe.'));
    });

    test('marisco com membro no plural na receita (camarões, mexilhões) conta como presente', () {
      expect(fala('quanto tempo cozinha o marisco?', 'Risoto', const ['300 g de camarões', 'arroz'],
          const ['Cozinhe os camarões por 5 minutos.']), contains('5 minutos'));
      expect(fala('quanto tempo cozinha os mariscos?', 'Moqueca', const ['mexilhões'],
          const ['Cozinhe os mexilhões por 6 minutos.']), contains('6 minutos'));
    });

    test('porco: pernil de cordeiro, lombo bovino e "lombos de boi" não contam', () {
      for (final (titulo, ing) in const [
        ('Pernil de cordeiro', 'pernil de cordeiro'),
        ('Lombo bovino', 'lombo bovino'),
        ('Lombos de boi', '2 lombos de boi'),
      ]) {
        expect(fala('quanto tempo assa o porco?', titulo, [ing], const ['Asse por 60 minutos.']),
            startsWith('A receita não fala de porco.'), reason: titulo);
      }
    });

    test('porco: linguiça calabresa conta como presente', () {
      expect(fala('quanto tempo assa o porco?', 'Feijoada', const ['linguiça calabresa', 'feijão'],
          const ['Cozinhe por 60 minutos.']), isNot(contains('não fala de')));
    });

    test('cogumelos (plural) no shimeji presente; shimeji no champignon é outro membro', () {
      expect(fala('quanto tempo refoga os cogumelos?', 'Risoto', const ['shimeji'], const ['Refogue o shimeji por 5 minutos.']),
          contains('5 minutos'));
      expect(fala('quanto tempo refoga o shimeji?', 'Strogonoff', const ['champignon'],
          const ['Refogue o champignon por 5 minutos.']), startsWith('A receita não fala de shimeji.'));
    });

    test('sinônimo no sentido inverso: aipim na receita de mandioca; espaguete no "macarrão"', () {
      expect(fala('quanto tempo cozinha o aipim?', 'Caldo', const ['mandioca'], const ['Cozinhe a mandioca por 20 minutos.']),
          contains('20 minutos'));
      expect(fala('quanto tempo cozinha o espaguete?', 'Macarronada', const ['macarrão'],
          const ['Cozinhe o macarrão por 9 minutos.']), contains('9 minutos'));
    });

    test('"dourar" (verbo) não é peixe: o pão dispara "não fala de peixe"', () {
      expect(fala('quanto tempo assa o peixe?', 'Pão caseiro', const ['farinha'], const ['Asse até dourar, por 30 minutos.']),
          startsWith('A receita não fala de peixe.'));
    });

    test('BUG-L62 (corrigido na árvore): "dourado" adjetivo no passo do bolo não pode contar como peixe', () {
      final r = fala('quanto tempo assa o peixe?', 'Bolo de fubá', const ['fubá', 'ovos'],
          const ['Asse até ficar dourado, por 40 minutos.']);
      expect(r, startsWith('A receita não fala de peixe.'));
      expect(r, isNot(contains('40 minutos')));
    });

    test('BUG-L62 (corrigido na árvore): "dourados" no plural (pastel frito) idem', () {
      expect(fala('quanto tempo frita o peixe?', 'Pastel', const ['massa'], const ['Frite até ficarem dourados, por 3 minutos.']),
          startsWith('A receita não fala de peixe.'));
    });

    test('BUG-L62 (corrigido na árvore): "pintado" adjetivo (pão pincelado) não pode contar como peixe', () {
      final r = fala('quanto tempo assa o peixe?', 'Pão caseiro', const ['farinha'],
          const ['Pincele a gema até o pão ficar pintado.', 'Asse por 30 minutos.']);
      expect(r, startsWith('A receita não fala de peixe.'));
    });

    test('BUG-L63: costelinha bovina não é porco', () {
      expect(fala('quanto tempo assa o porco?', 'Costelinha bovina', const ['costelinha bovina'], const ['Asse por 60 minutos.']),
          startsWith('A receita não fala de porco.'));
    });
  });

  group('P4 bordas: temperatura no preparo (RN-003)', () {
    const passos = ['Pique a cebola.', 'Refogue em fogo médio.', 'Asse a 180 graus.'];

    test('passo com fogo: "qual a temperatura?" responde o fogo do passo atual', () {
      expect(pergunta('qual a temperatura?', 'Torta', const ['cebola'], passos, modo: RecipeAssistantModes.passos, passo: 1)
          .responseText, startsWith('Use fogo médio no passo 2'));
    });

    test('"quantos graus?" sem "forno" no passo de fogo: não cita os 180 de outro passo', () {
      expect(pergunta('quantos graus?', 'Torta', const ['cebola'], passos, modo: RecipeAssistantModes.passos, passo: 1)
          .responseText, isNot(contains('180')));
    });

    test('"preaquecer" mantém o forno da receita', () {
      expect(pergunta('a quantos graus preaqueço?', 'Torta', const ['cebola'], passos, modo: RecipeAssistantModes.passos, passo: 0)
          .responseText, contains('180 graus'));
    });

    test('BUG-L64: "temperatura ambiente" do ingrediente não vira "a receita não informa"', () {
      final r = pergunta('a manteiga é em temperatura ambiente?', 'Bolo', const ['manteiga em temperatura ambiente'],
          const ['Bata a manteiga.', 'Asse a 180 graus.'], modo: RecipeAssistantModes.passos).responseText;
      expect(r, isNot(startsWith('A receita não informa a temperatura')));
      expect(r, startsWith('A receita pede'));
      expect(r, contains('manteiga'));
    }); // BUG-L64 corrigido (T-366)

    test('T-366: outro ingrediente (sem "temperatura ambiente") segue a regra P4', () {
      final r = pergunta('o ovo é em temperatura ambiente?', 'Bolo', const ['manteiga em temperatura ambiente', '2 ovos'],
          const ['Bata a manteiga.', 'Asse a 180 graus.'], modo: RecipeAssistantModes.passos).responseText;
      expect(r, isNot(startsWith('A receita pede')));
    });
  });

  group('T-283 bordas: "lê o próximo" separando ingredientes (RN-005)', () {
    RecipeAssistantIntent sep(String f, {List<String> passos = const ['Misture.']}) => pergunta(
        f, 'Bolo', const ['leite', 'açúcar', 'ovos'], passos,
        modo: RecipeAssistantModes.ingredientes, marcados: const [true, false, false]);

    for (final f in ['me lê o próximo', 'lê a próxima', 'leia o seguinte']) {
      test('"$f": lê sem mover', () {
        final r = sep(f);
        expect(r.responseText, 'O próximo ingrediente é açúcar.');
        expect(r.ingredientIndex, isNull);
      });
    }

    test('receita sem passos: lê o próximo ingrediente', () {
      expect(sep('lê o próximo', passos: const []).responseText, 'O próximo ingrediente é açúcar.');
    });

    for (final f in ['lê o próximo ingrediente', 'lê o próximo, por favor']) {
      test('BUG-L65: "$f" também só lê, sem mover o indicador', () {
        final r = sep(f);
        expect(r.responseText, contains('açúcar'));
        expect(r.ingredientIndex, isNull);
      }); // BUG-L65 corrigido (T-367, dono 2026-12-20: só lê)
    }
  });
}
