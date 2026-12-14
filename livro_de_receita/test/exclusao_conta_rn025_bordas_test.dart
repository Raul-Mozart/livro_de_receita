// RN-025 · Excluir conta: bordas do processo (lotes, falha no meio, arquivos locais).
// Complementa exclusao_conta_rn025_test.dart (testador, 2026-12-13, commit 1e63086).
import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';

import 'fakes.dart';

// Lote que conta operações e pode falhar no commit
class _LoteContado implements WriteBatch {
  _LoteContado(this._real, this._dono);
  final WriteBatch _real;
  final _FirestoreContado _dono;
  int operacoes = 0;

  @override
  Future<void> commit() async {
    _dono.tamanhos.add(operacoes);
    if (_dono.falharNoCommit == _dono.tamanhos.length) {
      // Lote enviado e aplicado no servidor, mas a resposta não chegou (tempo esgotado)
      if (_dono.aplicarEFalhar) {
        await _real.commit();
        throw TimeoutException('sem resposta');
      }
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    }
    if (operacoes > 500) throw FirebaseException(plugin: 'cloud_firestore', code: 'invalid-argument');
    return _real.commit();
  }

  @override
  void delete(DocumentReference document) {
    operacoes++;
    _real.delete(document);
  }

  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) {
    operacoes++;
    _real.set(document, data, options);
  }

  @override
  void update<T>(DocumentReference<T> document, T data) {
    operacoes++;
    _real.update(document, data);
  }
}

// Firestore falso que registra o tamanho de cada lote enviado
class _FirestoreContado extends FakeFirebaseFirestore {
  final List<int> tamanhos = [];
  // Número (1-based) do commit que deve falhar; null = nenhum
  int? falharNoCommit;
  bool aplicarEFalhar = false;

  @override
  WriteBatch batch() => _LoteContado(super.batch(), this);
}

// Repositório com gravações pendentes que não terminam (sem internet)
class _RepoPendente extends ReceitaRepository {
  _RepoPendente(FakeFirebaseFirestore f) : super(firestore: f, uid: 'u1');
  @override
  Future<bool> waitForPendingWrites({Duration timeout = const Duration(seconds: 5)}) async => false;
}

void main() {
  late Directory pasta;
  late FakeAuthService auth;
  late _FirestoreContado firestore;
  late RepositorioDeTeste repo;
  late ExclusaoDeConta exclusao;

  setUp(() async {
    pasta = await Directory.systemTemp.createTemp('rn025b_');
    auth = FakeAuthService(uidInicial: 'u1', email: 'a@b.c');
    firestore = _FirestoreContado();
    repo = RepositorioDeTeste(firestore: firestore);
    exclusao = ExclusaoDeConta(auth: auth, repositorio: repo, pastaDoApp: () async => pasta);
  });

  tearDown(() async {
    if (await pasta.exists()) await pasta.delete(recursive: true);
  });

  CollectionReference<Map<String, dynamic>> col(String uid) =>
      firestore.collection('users').doc(uid).collection('receitas');

  Future<void> criarReceitas(String uid, int n, {String? Function(int i)? imagem}) async {
    for (var i = 0; i < n; i++) {
      await col(uid).doc('r$i').set({'titulo': 'R$i', 'imagem': imagem?.call(i)});
    }
  }

  Future<File> arquivo(String nome) async => File('${pasta.path}/$nome').create(recursive: true);

  group('RN-025 lotes do Firestore (limite de 500 operações)', () {
    for (final n in [0, 1, 399, 400, 401, 800, 801, 1203]) {
      test('$n receitas: todas apagadas, lotes ≤ 400 e só da conta', () async {
        await criarReceitas('u1', n);
        await criarReceitas('u2', 3);
        await exclusao.excluir('s');
        expect((await col('u1').get()).size, 0);
        expect((await col('u2').get()).size, 3, reason: 'RN-009: outra conta intacta');
        expect(firestore.tamanhos.length, (n / 400).ceil());
        expect(firestore.tamanhos.every((t) => t <= 400), isTrue, reason: '${firestore.tamanhos}');
        expect(firestore.tamanhos.fold<int>(0, (a, b) => a + b), n);
        expect(auth.chamadas.last, 'deleteAccount');
      });
    }

    test('falha no 2º lote (801 receitas): "Não foi possível concluir", conta mantida; nova tentativa termina', () async {
      await criarReceitas('u1', 801);
      firestore.falharNoCommit = 2;
      await expectLater(
        exclusao.excluir('s'),
        throwsA(isA<AuthFailure>()
            .having((e) => e.message, 'message', msgExclusaoFalhou)
            .having((e) => e.aposSenha, 'aposSenha', isTrue)),
      );
      expect(auth.chamadas, isNot(contains('deleteAccount')));
      expect((await col('u1').get()).size, 401, reason: 'só o 1º lote foi confirmado');
      firestore.falharNoCommit = null;
      await exclusao.excluir('s');
      expect((await col('u1').get()).size, 0);
      expect(auth.chamadas.where((c) => c == 'deleteAccount'), hasLength(1));
    });
  });

  group('RN-025 fotos e arquivos no aparelho', () {
    test('foto que não existe mais no aparelho: conclui e apaga o resto', () async {
      final existe = await arquivo('receitas_images/a.jpg');
      final rascunho = await arquivo('rascunho_receita.json');
      await col('u1').doc('x').set({'imagem': '${pasta.path}/receitas_images/sumiu.jpg'});
      await col('u1').doc('y').set({'imagem': existe.path});
      await exclusao.excluir('s');
      expect(await existe.exists(), isFalse);
      expect(await rascunho.exists(), isFalse);
      expect(auth.chamadas.last, 'deleteAccount');
    });

    test('caminho de foto inválido, vazio ou que aponta para pasta: não quebra', () async {
      final sub = await Directory('${pasta.path}/pasta_foto').create();
      await col('u1').doc('a').set({'imagem': sub.path});
      await col('u1').doc('b').set({'imagem': ''});
      await col('u1').doc('c').set({'imagem': 'Z:/nao/existe/\u{1F370}.jpg'});
      await col('u1').doc('d').set({'imagem': 123});
      await col('u1').doc('e').set({'titulo': 'sem imagem'});
      await exclusao.excluir('s');
      expect((await col('u1').get()).size, 0);
      expect(await sub.exists(), isTrue, reason: 'pasta não é foto: nada a apagar');
    });

    test('mesma foto em duas receitas: apagada uma vez, sem erro', () async {
      final f = await arquivo('receitas_images/dup.jpg');
      await col('u1').doc('a').set({'imagem': f.path});
      await col('u1').doc('b').set({'imagem': f.path});
      await exclusao.excluir('s');
      expect(await f.exists(), isFalse);
    });

    test('imagem do app e endereço da web não são tocados (como RN-019)', () async {
      await col('u1').doc('a').set({'imagem': 'assets/images/bolo.png'});
      await col('u1').doc('b').set({'imagem': 'https://exemplo.com/f.jpg'});
      await exclusao.excluir('s');
      expect((await col('u1').get()).size, 0);
    });

    // Com a trava S-05 (só apaga dentro da pasta do app), sem pasta nenhuma foto é apagada
    test('pasta do app indisponível: a conta é excluída mesmo assim (limpeza é best-effort)', () async {
      final f = await arquivo('receitas_images/a.jpg');
      await col('u1').doc('a').set({'imagem': f.path});
      final semPasta = ExclusaoDeConta(
        auth: auth,
        repositorio: repo,
        pastaDoApp: () async => throw const FileSystemException('sem pasta'),
      );
      await semPasta.excluir('s');
      expect(auth.chamadas.last, 'deleteAccount');
      expect((await col('u1').get()).size, 0);
    });

    test('S-05 foto fora da pasta do app (inclusive com ..) não é apagada', () async {
      final fora = await Directory.systemTemp.createTemp('rn025fora_');
      addTearDown(() => fora.delete(recursive: true));
      final alheio = await File('${fora.path}/importante.jpg').create();
      final travessia = await File('${fora.path}/travessia.jpg').create();
      final nomeFora = fora.uri.pathSegments.where((s) => s.isNotEmpty).last;
      await col('u1').doc('a').set({'imagem': alheio.path});
      await col('u1').doc('b').set({'imagem': '${pasta.path}/receitas_images/../../$nomeFora/travessia.jpg'});
      await exclusao.excluir('s');
      expect(await alheio.exists(), isTrue);
      expect(await travessia.exists(), isTrue);
      expect(auth.chamadas.last, 'deleteAccount');
    });

    test('rascunho/unidades de outra pasta ou outro nome não são tocados', () async {
      final outro = await arquivo('outro_app.json');
      await exclusao.excluir('s');
      expect(await outro.exists(), isTrue);
    });

    // As fotos só são conhecidas pela leitura das receitas; se uma tentativa já apagou
    // receitas na nuvem e falhou depois, a nova tentativa não sabe mais dessas fotos.
    test('RN-025 falha ao excluir a conta e nova tentativa: as fotos também são apagadas', () async {
      final f = await arquivo('receitas_images/bolo.jpg');
      await col('u1').doc('a').set({'imagem': f.path});
      auth.falhaExclusao = const AuthFailure(msgExclusaoFalhou);
      await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>()));
      auth.falhaExclusao = null;
      await exclusao.excluir('s');
      expect(auth.chamadas.last, 'deleteAccount');
      expect(await f.exists(), isFalse, reason: 'RN-025: fotos tiradas no app são apagadas ao excluir a conta');
    });

    test('BUG-L31 lote único aplicado sem resposta (timeout) e nova tentativa: fotos apagadas', () async {
      final fotos = [for (var i = 0; i < 3; i++) await arquivo('receitas_images/t$i.jpg')];
      await criarReceitas('u1', 3, imagem: (i) => fotos[i].path);
      firestore
        ..falharNoCommit = 1
        ..aplicarEFalhar = true;
      await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>()));
      expect((await col('u1').get()).size, 0, reason: 'o servidor aplicou o lote');
      firestore.falharNoCommit = null;
      await exclusao.excluir('s');
      expect(auth.chamadas.last, 'deleteAccount');
      final sobraram = [for (final f in fotos) if (await f.exists()) f.path];
      expect(sobraram, isEmpty, reason: 'RN-025: as 3 fotos tiradas no app deveriam ser apagadas');
    });

    test('BUG-L31 falha no 2º lote e nova tentativa: fotos do 1º lote também são apagadas', () async {
      final fotos = <File>[];
      for (var i = 0; i < 401; i++) {
        fotos.add(await arquivo('receitas_images/f$i.jpg'));
      }
      await criarReceitas('u1', 401, imagem: (i) => fotos[i].path);
      firestore.falharNoCommit = 2;
      await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>()));
      firestore.falharNoCommit = null;
      await exclusao.excluir('s');
      final sobraram = <String>[];
      for (final f in fotos) {
        if (await f.exists()) sobraram.add(f.path);
      }
      expect(sobraram, isEmpty, reason: '${sobraram.length} fotos ficaram no aparelho');
    });
  });

  group('RN-025 sem internet antes de apagar', () {
    test('gravações pendentes não enviadas: mensagem de internet e nada apagado', () async {
      final f = FakeFirebaseFirestore();
      await f.collection('users').doc('u1').collection('receitas').doc('a').set({'titulo': 'A'});
      final ex = ExclusaoDeConta(auth: auth, repositorio: _RepoPendente(f), pastaDoApp: () async => pasta);
      final rascunho = await arquivo('rascunho_receita.json');
      await expectLater(
        ex.excluir('s'),
        throwsA(isA<AuthFailure>().having((e) => e.message, 'message', msgExclusaoSemInternet)),
      );
      expect((await f.collection('users').doc('u1').collection('receitas').get()).size, 1);
      expect(auth.chamadas, isNot(contains('deleteAccount')));
      expect(await rascunho.exists(), isTrue);
    });

    test('senha sem internet (falha na reautenticação): nada é apagado', () async {
      await criarReceitas('u1', 2);
      auth.falhaReautenticacao = const AuthFailure(msgExclusaoSemInternet);
      await expectLater(exclusao.excluir('s'), throwsA(isA<AuthFailure>()));
      expect((await col('u1').get()).size, 2);
      expect(firestore.tamanhos, isEmpty);
    });
  });

  group('RN-025 senha', () {
    test('senha com espaços, acentos e emoji vai exatamente como digitada', () async {
      const senha = '  sénha 🍰 ';
      await exclusao.excluir(senha);
      expect(auth.chamadas.first, 'reauth:$senha');
    });

    test('senha enorme (5000 caracteres) é repassada sem cortar', () async {
      final senha = 'a' * 5000;
      await exclusao.excluir(senha);
      expect(auth.chamadas.first, 'reauth:$senha');
    });

    test('código INVALID_LOGIN_CREDENTIALS → "Senha incorreta."; desconhecido/vazio → falha genérica', () {
      expect(mensagemErroReautenticacao('INVALID_LOGIN_CREDENTIALS'), 'Senha incorreta.');
      expect(mensagemErroReautenticacao('user-mismatch'), msgExclusaoFalhou);
      expect(mensagemErroReautenticacao(''), msgExclusaoFalhou);
    });

    test('RN-008: mensagem de muitas tentativas começa como a tela espera', () {
      // A tela decide onde mostrar pelo prefixo "Muitas tentativas"
      expect(mensagemErroReautenticacao('too-many-requests'), startsWith('Muitas tentativas'));
    });
  });
}
