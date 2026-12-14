// Testador, lote 2026-12-14 (T-285, SEC-T285-01, RN-025): caminhos adulterados
// no campo imagem não apagam arquivo fora das pastas permitidas.
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';

import 'fakes.dart';

void main() {
  late Directory pasta;
  late RepositorioDeTeste repo;
  late ExclusaoDeConta exclusao;

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('t285_');
    final auth = FakeAuthService(uidInicial: 'u1', email: 'a@b.c');
    repo = RepositorioDeTeste(firestore: FakeFirebaseFirestore());
    exclusao = ExclusaoDeConta(auth: auth, repositorio: repo, pastaDoApp: () async => pasta);
  });

  tearDown(() async {
    if (await pasta.exists()) await pasta.delete(recursive: true);
  });

  test('SEC-T285-01: "contas/u1/../u2/..." (travessia) não apaga a foto da outra conta', () async {
    final alvo = await File('${pasta.path}/contas/u2/fotos/x.jpg').create(recursive: true);
    repo.save(receitaExemplo(titulo: 'Travessia', imagem: '${pasta.path}/contas/u1/../u2/fotos/x.jpg'));
    await exclusao.excluir('segredo');
    expect(await alvo.exists(), isTrue);
  });

  test('SEC-T285-01: conta "u10" não é apagada pela exclusão da conta "u1" (prefixo)', () async {
    final alvo = await File('${pasta.path}/contas/u10/fotos/x.jpg').create(recursive: true);
    repo.save(receitaExemplo(titulo: 'Prefixo', imagem: alvo.path));
    await exclusao.excluir('segredo');
    expect(await alvo.exists(), isTrue);
  });

  test('SEC-T285-01: "receitas_images/../arquivo" não apaga a raiz do app', () async {
    final alvo = await File('${pasta.path}/importante.json').writeAsString('{}');
    repo.save(receitaExemplo(titulo: 'Raiz', imagem: '${pasta.path}/receitas_images/../importante.json'));
    await exclusao.excluir('segredo');
    expect(await alvo.exists(), isTrue);
  });

  test('foto antiga em receitas_images (versões anteriores) ainda é apagada', () async {
    final antiga = await File('${pasta.path}/receitas_images/1_bolo.jpg').create(recursive: true);
    repo.save(receitaExemplo(titulo: 'Bolo', imagem: antiga.path));
    await exclusao.excluir('segredo');
    expect(await antiga.exists(), isFalse);
  });

  test('imagem vazia, asset ou caminho fora do app: exclusão conclui sem erro', () async {
    repo.save(receitaExemplo(titulo: 'A', imagem: ''));
    repo.save(receitaExemplo(titulo: 'B', imagem: 'assets/images/suco.png'));
    repo.save(receitaExemplo(titulo: 'C', imagem: 'C:/Windows/notepad.exe'));
    await exclusao.excluir('segredo');
  });
}
