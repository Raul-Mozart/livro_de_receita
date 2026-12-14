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

  test('senha incorreta: nada é apagado', () async {
    auth.falhaReautenticacao = const AuthFailure('Senha incorreta.');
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

  test('outro erro ao apagar receitas: "Não foi possível concluir a exclusão."', () async {
    repo.falha = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>().having((e) => e.message, 'message', msgExclusaoFalhou)));
    expect(auth.chamadas, isNot(contains('deleteAccount')));
  });

  test('falha ao excluir a conta: receitas já apagadas, aparelho intacto; nova tentativa termina', () async {
    auth.falhaExclusao = const AuthFailure(msgExclusaoFalhou);
    await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>()));
    expect(await receitasDe('u1'), 0);
    expect(await rascunho.exists(), isTrue);
    auth.falhaExclusao = null;
    await exclusao.excluir('s');
    expect(auth.chamadas.last, 'deleteAccount');
    expect(await rascunho.exists(), isFalse);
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
