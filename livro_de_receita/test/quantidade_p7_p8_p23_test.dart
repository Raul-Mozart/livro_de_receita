// RN-013 (P7, P8, P23 de 2026-12-13): leitura da quantidade digitada e texto
// do ingrediente na tela; o assistente entende o mesmo texto.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/recipe_language.dart';
import 'package:livro_de_receita/models/quantidade.dart';

void main() {
  group('P7 leitura', () {
    test('vírgula e ponto valem o mesmo', () {
      expect(lerQuantidade('1,5'), 1.5);
      expect(lerQuantidade('1.5'), 1.5);
      expect(lerQuantidade(' 2 '), 2);
    });
    test('vazio = 0 (a gosto)', () => expect(lerQuantidade('  '), 0));
    for (final t in ['um', '1/2', 'abc', '1,5,2', '2x', '-2', '-0,5']) {
      test('inválido "$t" não vira 0', () {
        expect(lerQuantidade(t), isNull);
        expect(erroQuantidade(t), isNotNull);
      });
    }
    test('negativo tem mensagem própria (P23)', () {
      expect(erroQuantidade('-2'), 'A quantidade não pode ser negativa.');
      expect(erroQuantidade('abc'), 'Use números, como 0,5 ou 2. Para "1/2", digite 0,5.');
      expect(erroQuantidade('1,5'), isNull);
    });
  });

  group('P8/P23 texto da tela', () {
    test('a gosto', () {
      expect(textoDoIngrediente(nome: 'sal', quantidade: 0, unidade: ''), 'sal a gosto');
      expect(textoDoIngrediente(nome: 'sal', quantidade: 0, unidade: 'pitada'), 'sal a gosto');
    });
    test('inteiro sem .0 e sem unidade sem "de"', () {
      expect(textoDoIngrediente(nome: 'ovos', quantidade: 3, unidade: ''), '3 ovos');
      expect(textoDoIngrediente(nome: 'farinha', quantidade: 2, unidade: 'xícaras'), '2 xícaras de farinha');
    });
    test('decimal com vírgula', () {
      expect(textoDoIngrediente(nome: 'açúcar', quantidade: 0.5, unidade: 'xícara'), '0,5 xícara de açúcar');
      expect(textoDoIngrediente(nome: 'leite', quantidade: 1.25, unidade: 'litro'), '1,25 litro de leite');
    });
    test('campo de edição', () {
      expect(quantidadeParaCampo(0), '');
      expect(quantidadeParaCampo(2), '2');
      expect(quantidadeParaCampo(1.5), '1,5');
      expect(lerQuantidade(quantidadeParaCampo(1.5)), 1.5);
    });
  });

  group('assistente lê o texto novo', () {
    test('"1,5 xícara de leite"', () {
      final p = RecipeLanguage.parseIngredient('1,5 xícara de leite');
      expect(p.quantity, 1.5);
      expect(p.unit, 'xícara');
      expect(p.name, 'leite');
    });
    test('"3 ovos"', () {
      final p = RecipeLanguage.parseIngredient('3 ovos');
      expect(p.quantity, 3);
      expect(p.name, 'ovos');
    });
    test('"sal a gosto"', () {
      final p = RecipeLanguage.parseIngredient('sal a gosto');
      expect(p.toTaste, isTrue);
      expect(p.name, 'sal');
      expect(p.spoken, 'sal a gosto');
    });
  });

  test('S-02: número gigante é recusado e nunca vira Infinity', () {
    final gigante = '1' * 400;
    expect(lerQuantidade(gigante), isNull);
    expect(lerQuantidade('100001'), isNull);
    expect(lerQuantidade('100000'), 100000);
    expect(erroQuantidade('100001'), 'A quantidade máxima é 100.000. Confira o número.');
    expect(formatarQuantidade(double.infinity), '');
  });
}
