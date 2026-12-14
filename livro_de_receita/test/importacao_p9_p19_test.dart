// RN-016 (P9 iii e P19 de 2026-12-13): separação de unidade e nome na importação.
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/models/texto.dart';

void main() {
  void confere(String resto, String unidade, String nome) {
    final r = separarUnidadeENome(resto);
    expect((r.unidade, r.nome), (unidade, nome), reason: resto);
  }

  test('primeiro " de "', () {
    confere('xícaras de açúcar', 'xícaras', 'açúcar');
    confere('xícaras de farinha de trigo', 'xícaras', 'farinha de trigo');
  });
  test('unidades compostas da lista', () {
    confere('colheres de sopa de açúcar', 'colheres de sopa', 'açúcar');
    confere('xícara de chá de leite', 'xícara de chá', 'leite');
    confere('colher de cha de sal', 'colher de cha', 'sal');
    confere('Colher de Sobremesa de mel', 'Colher de Sobremesa', 'mel');
  });
  test('composta sem nome depois vale o primeiro " de "', () {
    confere('xícara de café', 'xícara', 'café');
  });
  test('abreviação fora da lista segue o primeiro " de "', () {
    confere('c. de sopa de açúcar', 'c.', 'sopa de açúcar');
  });
  test('sem " de " tudo é nome', () {
    confere('ovos', '', 'ovos');
  });
  test('chaveDeTexto mantém o comprimento', () {
    expect(chaveDeTexto('Açúcar Éclair'), 'acucar eclair');
    expect(chaveDeTexto('Açúcar Éclair').length, 'Açúcar Éclair'.length);
  });
  test('S-03: minúscula que muda de tamanho não desalinha o corte', () {
    final r = separarUnidadeENome('İxícaras de farinha');
    expect(r.unidade, 'İxícaras');
    expect(r.nome, 'farinha');
  });
}
