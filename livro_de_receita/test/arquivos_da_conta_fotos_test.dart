// T-285: fotos novas ficam na pasta da conta (RN-025 apaga a pasta inteira).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory pasta;
  late Future<Directory> Function() original;

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('fotos_');
    original = ArquivosDaConta.pastaDoApp;
    ArquivosDaConta.pastaDoApp = () async => pasta;
    ArquivosDaConta.reiniciarExcluidas();
  });

  tearDown(() async {
    ArquivosDaConta.pastaDoApp = original;
    ArquivosDaConta.reiniciarExcluidas();
    if (await pasta.exists()) await pasta.delete(recursive: true);
  });

  test('pasta de fotos fica em contas/<uid>/fotos e é criada', () async {
    final dir = await ArquivosDaConta.pastaDeFotos(uid: 'u1');
    expect(dir, isNotNull);
    expect(p.equals(dir!.path, p.join(pasta.path, 'contas', 'u1', 'fotos')), isTrue);
    expect(await dir.exists(), isTrue);
  });

  test('conta excluída não recebe pasta de fotos', () async {
    await ArquivosDaConta.apagarDaConta('u1');
    expect(await ArquivosDaConta.pastaDeFotos(uid: 'u1'), isNull);
  });

  test('uid inválido é recusado', () async {
    expect(() => ArquivosDaConta.pastaDeFotos(uid: '../x'), throwsArgumentError);
  });
}
