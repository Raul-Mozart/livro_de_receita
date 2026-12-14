// RN-025 · Excluir conta: ordem obrigatória (senha → receitas na nuvem → conta →
// dados do aparelho) e nada apagado quando um passo falha.
import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:path/path.dart' as p;

import 'fakes.dart';

// Repositório que registra a ordem e pode falhar na exclusão em massa
class _RepoExclusao extends RepositorioDeTeste {
  _RepoExclusao(this.chamadas, {super.firestore});
  final List<String> chamadas;
  Object? falha;

  @override
  Future<List<String>> excluirTodasNoServidor({Duration timeout = const Duration(seconds: 30)}) async {
    chamadas.add('excluirReceitas');
    if (falha != null) throw falha!;
    return super.excluirTodasNoServidor(timeout: timeout);
  }
}

void main() {
  late Directory pasta;
  late FakeAuthService auth;
  late FakeFirebaseFirestore firestore;
  late _RepoExclusao repo;
  late ExclusaoDeConta exclusao;
  late File foto, fotoOutraConta, rascunho, unidades;

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('rn025_');
    auth = FakeAuthService(uidInicial: 'u1', email: 'a@b.c');
    firestore = FakeFirebaseFirestore();
    repo = _RepoExclusao(auth.chamadas, firestore: firestore);
    exclusao = ExclusaoDeConta(auth: auth, repositorio: repo, pastaDoApp: () async => pasta);
    foto = await File('${pasta.path}/receitas_images/1_bolo.jpg').create(recursive: true);
    fotoOutraConta = await File('${pasta.path}/receitas_images/2_outra.jpg').create(recursive: true);
    rascunho = await File('${pasta.path}/rascunho_receita.json').writeAsString('{}');
    unidades = await File('${pasta.path}/unidades_salvas.json').writeAsString('[]');
    repo.save(receitaExemplo(titulo: 'Bolo', imagem: foto.path));
    repo.save(receitaExemplo(titulo: 'Suco', imagem: 'assets/images/suco.png'));
    // Receita de outra conta no mesmo banco: não pode ser tocada
    ReceitaRepository(firestore: firestore, uid: 'u2').save(receitaExemplo(titulo: 'Alheia'));
  });

  tearDown(() async {
    if (await pasta.exists()) await pasta.delete(recursive: true);
  });

  Future<int> receitasDe(String uid) async =>
      (await firestore.collection('users').doc(uid).collection('receitas').get()).size;

  test('sucesso: senha → receitas → conta, e apaga os dados da conta no aparelho', () async {
    await exclusao.excluir('segredo');
    expect(auth.chamadas.where((c) => c != 'signOut'), ['reauth:segredo', 'excluirReceitas', 'deleteAccount']);
    expect(await receitasDe('u1'), 0);
    expect(await receitasDe('u2'), 1);
    expect(await foto.exists(), isFalse);
    expect(await fotoOutraConta.exists(), isTrue, reason: 'só as fotos das receitas da conta');
    expect(await rascunho.exists(), isFalse);
    expect(await unidades.exists(), isFalse);
  });

  test('P21: apaga a pasta desta conta (progresso incluído), não a de outra conta', () async {
    final daConta = await File('${pasta.path}/contas/u1/progresso_preparo.json').create(recursive: true);
    final rascunhoDaConta = await File('${pasta.path}/contas/u1/rascunho_receita.json').create(recursive: true);
    final deOutra = await File('${pasta.path}/contas/u2/progresso_preparo.json').create(recursive: true);
    await exclusao.excluir('segredo');
    expect(await daConta.exists(), isFalse);
    expect(await rascunhoDaConta.exists(), isFalse);
    expect(await deOutra.exists(), isTrue);
  });

  test('SEC-T285-01: imagem apontando para outra conta ou para a raiz do app não é apagada', () async {
    final deOutra = await File('${pasta.path}/contas/u2/fotos/x.jpg').create(recursive: true);
    final naRaiz = await File('${pasta.path}/outro.jpg').create(recursive: true);
    final daConta = await File('${pasta.path}/contas/u1/fotos/y.jpg').create(recursive: true);
    repo.save(receitaExemplo(titulo: 'Adulterada', imagem: deOutra.path));
    repo.save(receitaExemplo(titulo: 'Raiz', imagem: naRaiz.path));
    repo.save(receitaExemplo(titulo: 'Da conta', imagem: daConta.path));
    await exclusao.excluir('segredo');
    expect(await deOutra.exists(), isTrue);
    expect(await naRaiz.exists(), isTrue);
    expect(await daConta.exists(), isFalse);
  });

  test('T-285: foto sem receita na pasta de fotos da conta também sai; a de outra conta fica', () async {
    final orfa = await File('${pasta.path}/contas/u1/fotos/3_trocada.jpg').create(recursive: true);
    final deOutra = await File('${pasta.path}/contas/u2/fotos/4_outra.jpg').create(recursive: true);
    await exclusao.excluir('segredo');
    expect(await orfa.exists(), isFalse);
    expect(await deOutra.exists(), isTrue);
  });

  test('senha incorreta: nada é apagado', () async {
    auth.falhaReautenticacao = falhaReautenticacao('wrong-password');
    await expectLater(exclusao.excluir('errada'), throwsA(isA<AuthFailure>().having((e) => e.message, 'message', 'Senha incorreta.')));
    expect(auth.chamadas, ['reauth:errada']);
    expect(await receitasDe('u1'), 2);
    expect(await foto.exists(), isTrue);
    expect(await rascunho.exists(), isTrue);
  });

  test('sem internet ao apagar receitas: conta e aparelho intactos', () async {
    repo.falha = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>().having((e) => e.message, 'message', msgExclusaoSemInternet)));
    expect(auth.chamadas, isNot(contains('deleteAccount')));
    expect(await rascunho.exists(), isTrue);
  });

  test('servidor não responde ao apagar receitas: mensagem de internet, conta mantida', () async {
    repo.falha = TimeoutException('x');
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>().having((e) => e.message, 'message', msgExclusaoSemInternet)));
    expect(auth.chamadas, isNot(contains('deleteAccount')));
  });

  test('queda de conexão depois de enviar um lote: "Não foi possível concluir", não "sem internet"', () async {
    repo.falha = ExclusaoIncompleta(TimeoutException('x'));
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>().having((e) => e.message, 'message', msgExclusaoFalhou)));
    expect(auth.chamadas, isNot(contains('deleteAccount')));
  });

  test('outro erro ao apagar receitas: "Não foi possível concluir a exclusão."', () async {
    repo.falha = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>().having((e) => e.message, 'message', msgExclusaoFalhou)));
    expect(auth.chamadas, isNot(contains('deleteAccount')));
  });

  test('falha ao excluir a conta: receitas e aparelho já limpos (S-03); nova tentativa termina', () async {
    auth.falhaExclusao = falhaExclusao;
    await expectLater(
        exclusao.excluir('s'), throwsA(isA<AuthFailure>().having((e) => e.aposSenha, 'aposSenha', isTrue)));
    expect(await receitasDe('u1'), 0);
    expect(await rascunho.exists(), isFalse);
    expect(await foto.exists(), isFalse);
    auth.falhaExclusao = null;
    await exclusao.excluir('s');
    expect(auth.chamadas.last, 'deleteAccount');
  });

  test('B3: exclusão da conta estourou o tempo mas terminou no servidor: nova tentativa conclui', () async {
    auth.falhaExclusao = falhaExclusao;
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>()));
    auth.email = null; // o Firebase tirou a sessão: a conta não existe mais
    await exclusao.excluir('s');
    expect(auth.chamadas.where((c) => c.startsWith('reauth')).length, 1, reason: 'não pede a senha de uma conta que sumiu');
  });

  test('conta sumiu sem a exclusão ter sido pedida: não conclui sozinho', () async {
    auth.email = null;
    auth.falhaReautenticacao = falhaExclusao;
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>()));
    expect(await receitasDe('u1'), 2);
  });

  test('S-05: foto com caminho fora da pasta do app não é apagada', () async {
    final fora = await Directory.systemTemp.createTemp('rn025_fora_');
    final alheio = await File('${fora.path}/nao_apagar.txt').writeAsString('x');
    repo.save(receitaExemplo(titulo: 'Torta', imagem: alheio.path));
    repo.save(receitaExemplo(titulo: 'Pão', imagem: '${pasta.path}/../${p.basename(fora.path)}/nao_apagar.txt'));
    await exclusao.excluir('s');
    expect(await alheio.exists(), isTrue);
    await fora.delete(recursive: true);
  });

  test('conta sem receitas e sem arquivos locais: conclui sem erro', () async {
    await firestore.collection('users').doc('u1').collection('receitas').get().then((s) async {
      for (final d in s.docs) {
        await d.reference.delete();
      }
    });
    await rascunho.delete();
    await unidades.delete();
    await exclusao.excluir('s');
    expect(auth.chamadas.last, 'deleteAccount');
  });

  group('mensagens da confirmação de senha', () {
    test('senha errada / credencial inválida → "Senha incorreta."', () {
      expect(mensagemErroReautenticacao('wrong-password'), 'Senha incorreta.');
      expect(mensagemErroReautenticacao('invalid-credential'), 'Senha incorreta.');
    });
    test('muitas tentativas → aguardar (RN-008)', () {
      expect(mensagemErroReautenticacao('too-many-requests'), contains('Aguarde alguns minutos'));
    });
    test('sem rede → mensagem de internet; outro código → falha genérica', () {
      expect(mensagemErroReautenticacao('network-request-failed'), msgExclusaoSemInternet);
      expect(mensagemErroReautenticacao('internal-error'), msgExclusaoFalhou);
    });
  });
}
