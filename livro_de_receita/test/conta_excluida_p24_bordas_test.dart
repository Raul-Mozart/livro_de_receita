// RN-025 / P24 (testador, 2026-12-20) · bordas da conta excluída em outro aparelho:
// FirebaseAuthService.contaExcluida (só user-not-found = true; SEC-P24-03), limpeza
// (conta sem receitas, falhas no meio, caminhos fora das pastas permitidas) e AuthGate
// (troca rápida de conta, resumed repetido, limpeza que lança, espera do onSignedIn).
import 'dart:async';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

class _User extends Fake implements User {
  _User(this.uid, this.aoRecarregar);
  @override
  final String uid;
  final Future<void> Function() aoRecarregar;
  int recargas = 0;
  @override
  Future<void> reload() {
    recargas++;
    return aoRecarregar();
  }
}

class _FirebaseAuth extends Fake implements FirebaseAuth {
  _FirebaseAuth(this.currentUser);
  @override
  final User? currentUser;
}

// Auth falso cuja verificação pode lançar ou demorar
class _AuthComFalha extends FakeAuthService {
  _AuthComFalha({super.uidInicial});
  Object? falhaSaida;
  @override
  Future<void> signOut() async {
    chamadas.add('signOut');
    if (falhaSaida != null) throw falhaSaida!;
    emitir(null);
  }
}

class _RepositorioQueFalha extends ReceitaRepository {
  _RepositorioQueFalha(FakeFirebaseFirestore f) : super(firestore: f, uid: 'u1');
  @override
  // Contrato de fotosNoAparelho: falha de leitura do cache → lista vazia (não lança)
  Future<List<String>> fotosNoAparelho() async => const [];
}

void main() {
  group('RN-025/P24 FirebaseAuthService.contaExcluida', () {
    Future<bool> verifica(Future<void> Function() reload, {String uidConectado = 'u1', String uid = 'u1'}) =>
        FirebaseAuthService(_FirebaseAuth(_User(uidConectado, reload)), timeout: const Duration(milliseconds: 50))
            .verificarConta(uid).then((e) => e == EstadoDaConta.excluida);

    test('user-not-found → true (conta não existe mais)', () async {
      expect(await verifica(() async => throw FirebaseAuthException(code: 'user-not-found')), isTrue);
    });

    test('conta existe (reload ok) → false', () async {
      expect(await verifica(() async {}), isFalse);
    });

    for (final codigo in ['network-request-failed', 'user-disabled', 'user-token-expired', 'too-many-requests', 'internal-error']) {
      test('falha "$codigo" → false (nada é apagado)', () async {
        expect(await verifica(() async => throw FirebaseAuthException(code: codigo)), isFalse);
      });
    }

    // T-409: token recusado → sessaoInvalida (não apaga nada; só leva ao login)
    Future<EstadoDaConta> estado(Object erro) =>
        FirebaseAuthService(_FirebaseAuth(_User('u1', () async => throw erro)), timeout: const Duration(milliseconds: 50))
            .verificarConta('u1');
    test('T-409: user-token-expired, invalid-user-token e unknown com INVALID_REFRESH_TOKEN → sessaoInvalida', () async {
      expect(await estado(FirebaseAuthException(code: 'user-token-expired')), EstadoDaConta.sessaoInvalida);
      expect(await estado(FirebaseAuthException(code: 'invalid-user-token')), EstadoDaConta.sessaoInvalida);
      expect(await estado(FirebaseAuthException(code: 'unknown', message: '[ INVALID_REFRESH_TOKEN ]')),
          EstadoDaConta.sessaoInvalida);
    });
    test('T-409: unknown genérico, user-disabled e sem internet → ativa (nada muda)', () async {
      expect(await estado(FirebaseAuthException(code: 'unknown')), EstadoDaConta.ativa);
      expect(await estado(FirebaseAuthException(code: 'user-disabled')), EstadoDaConta.ativa);
      expect(await estado(FirebaseAuthException(code: 'network-request-failed')), EstadoDaConta.ativa);
    });

    test('tempo esgotado (sem resposta) → false', () async {
      expect(await verifica(() => Completer<void>().future), isFalse);
    });

    test('exceção qualquer (SocketException, StateError) → false', () async {
      expect(await verifica(() async => throw const SocketException('sem rede')), isFalse);
      expect(await verifica(() async => throw StateError('x')), isFalse);
    });

    test('SEC-P24-03: uid diferente do conectado → false, sem consultar o servidor', () async {
      final user = _User('u2', () async => throw FirebaseAuthException(code: 'user-not-found'));
      final r = await FirebaseAuthService(_FirebaseAuth(user)).verificarConta('u1').then((e) => e == EstadoDaConta.excluida);
      expect(r, isFalse);
      expect(user.recargas, 0);
    });

    test('sem usuário conectado → false', () async {
      expect(await FirebaseAuthService(_FirebaseAuth(null)).verificarConta('u1').then((e) => e == EstadoDaConta.excluida), isFalse);
    });
  });

  group('RN-025/P24 fotosNoAparelho e limpeza (bordas)', () {
    late Directory pasta;
    late FakeFirebaseFirestore firestore;

    setUp(() async {
      pasta = await Directory.systemTemp.createTemp('p24b_');
      firestore = FakeFirebaseFirestore();
    });

    tearDown(() async {
      if (await pasta.exists()) await pasta.delete(recursive: true);
    });

    test('fotosNoAparelho: só fotos locais da própria conta (sem assets, web, vazio)', () async {
      final repo = ReceitaRepository(firestore: firestore, uid: 'u1');
      repo.save(receitaExemplo(titulo: 'A', imagem: '/x/receitas_images/a.jpg'));
      repo.save(receitaExemplo(titulo: 'B', imagem: 'assets/images/bolo.png'));
      repo.save(receitaExemplo(titulo: 'C', imagem: 'https://exemplo.com/c.jpg'));
      repo.save(receitaExemplo(titulo: 'D', imagem: ''));
      ReceitaRepository(firestore: firestore, uid: 'u2').save(receitaExemplo(titulo: 'E', imagem: '/x/receitas_images/e.jpg'));
      expect(await repo.fotosNoAparelho(), ['/x/receitas_images/a.jpg']);
    });

    test('fotosNoAparelho: conta sem receitas → lista vazia', () async {
      expect(await ReceitaRepository(firestore: firestore, uid: 'u1').fotosNoAparelho(), isEmpty);
    });

    LimpezaDeContaExcluida limpeza(FakeAuthService auth, {ReceitaRepository? repo, Future<void> Function()? banco, Future<Directory> Function()? dir}) =>
        LimpezaDeContaExcluida(
          auth: auth,
          repositorio: repo ?? ReceitaRepository(firestore: firestore, uid: 'u1'),
          apagarBancoLocal: banco ?? () async {},
          pastaDoApp: dir ?? () async => pasta,
        );

    test('conta sem receitas: sai, apaga a pasta da conta e o banco', () async {
      final auth = FakeAuthService(uidInicial: 'u1');
      final rascunho = await File('${pasta.path}/contas/u1/rascunho.json').create(recursive: true);
      var banco = 0;
      await limpeza(auth, banco: () async => banco++).limpar();
      expect(auth.chamadas, ['signOut']);
      expect(await rascunho.exists(), isFalse);
      expect(banco, 1);
    });

    test('leitura das fotos falha: segue com saída, pasta e banco', () async {
      final auth = FakeAuthService(uidInicial: 'u1');
      final rascunho = await File('${pasta.path}/contas/u1/rascunho.json').create(recursive: true);
      var banco = 0;
      await limpeza(auth, repo: _RepositorioQueFalha(firestore), banco: () async => banco++).limpar();
      expect(auth.chamadas, contains('signOut'));
      expect(await rascunho.exists(), isFalse);
      expect(banco, 1);
    });

    test('signOut lança: limpeza continua (pasta e banco apagados) e não propaga erro', () async {
      final auth = _AuthComFalha(uidInicial: 'u1')..falhaSaida = StateError('saída');
      final rascunho = await File('${pasta.path}/contas/u1/rascunho.json').create(recursive: true);
      var banco = 0;
      await limpeza(auth, banco: () async => banco++).limpar();
      expect(await rascunho.exists(), isFalse);
      expect(banco, 1);
    });

    test('pasta do app indisponível: não lança e ainda apaga o banco local', () async {
      final auth = FakeAuthService(uidInicial: 'u1');
      var banco = 0;
      await limpeza(auth, banco: () async => banco++, dir: () async => throw const FileSystemException('sem pasta')).limpar();
      expect(banco, 1);
      expect(auth.chamadas, contains('signOut'));
    });

    test('S-05: "..", pasta de outra conta e prefixo parecido (u10) não são apagados', () async {
      final auth = FakeAuthService(uidInicial: 'u1');
      final alheia = await File('${pasta.path}/contas/u2/fotos/x.jpg').create(recursive: true);
      final u10 = await File('${pasta.path}/contas/u10/fotos/y.jpg').create(recursive: true);
      final raiz = await File('${pasta.path}/segredo.txt').create(recursive: true);
      final repo = ReceitaRepository(firestore: firestore, uid: 'u1');
      repo.save(receitaExemplo(titulo: 'A', imagem: '${pasta.path}/contas/u1/../u2/fotos/x.jpg'));
      repo.save(receitaExemplo(titulo: 'B', imagem: u10.path));
      repo.save(receitaExemplo(titulo: 'C', imagem: '${pasta.path}/receitas_images/../segredo.txt'));
      await limpeza(auth).limpar();
      expect(await alheia.exists(), isTrue);
      expect(await u10.exists(), isTrue);
      expect(await raiz.exists(), isTrue);
    });

    test('foto citada que não existe mais no disco: não lança', () async {
      final auth = FakeAuthService(uidInicial: 'u1');
      ReceitaRepository(firestore: firestore, uid: 'u1')
          .save(receitaExemplo(titulo: 'A', imagem: '${pasta.path}/receitas_images/sumiu.jpg'));
      await limpeza(auth).limpar();
      expect(auth.chamadas, contains('signOut'));
    });

    test('regressão RN-025 (este aparelho): apagarFotosDaConta extraída mantém S-05', () async {
      final propria = await File('${pasta.path}/contas/u1/fotos/1.jpg').create(recursive: true);
      final antiga = await File('${pasta.path}/receitas_images/2.jpg').create(recursive: true);
      final alheia = await File('${pasta.path}/contas/u2/fotos/3.jpg').create(recursive: true);
      final fora = await File('${pasta.path}/outra/4.jpg').create(recursive: true);
      await apagarFotosDaConta([propria.path, antiga.path, alheia.path, fora.path, 'assets/x.png', ''],
          uid: 'u1', pastaDoApp: () async => pasta);
      expect(await propria.exists(), isFalse);
      expect(await antiga.exists(), isFalse);
      expect(await alheia.exists(), isTrue);
      expect(await fora.exists(), isTrue);
    });

    test('apagarFotosDaConta com lista vazia e pasta que lança: não lança', () async {
      await apagarFotosDaConta(const [], uid: 'u1', pastaDoApp: () async => pasta);
      await apagarFotosDaConta(['/a.jpg'], uid: 'u1', pastaDoApp: () async => throw StateError('x'));
    });
  });

  group('RN-025/P24 AuthGate (bordas)', () {
    setUp(() => avisoDoLogin.value = null);
    tearDown(() => avisoDoLogin.value = null);

    Widget gate(FakeAuthService auth,
            {required Future<void> Function(String uid) limpar, Future<void> Function(String uid)? conectar}) =>
        MaterialApp(
          home: AuthGate(
            auth: auth,
            onSignedIn: conectar ?? (uid) async {},
            onSignedOut: () {},
            home: const Text('Tela inicial'),
            aoContaExcluida: limpar,
          ),
        );

    testWidgets('resumed repetido durante a limpeza: limpa uma vez só', (tester) async {
      final auth = FakeAuthService(uidInicial: 'u1');
      final fim = Completer<void>();
      final limpezas = <String>[];
      await tester.pumpWidget(gate(auth, limpar: (uid) async {
        limpezas.add(uid);
        await fim.future;
        await auth.signOut();
      }));
      await tester.pumpAndSettle();
      auth.contaFoiExcluida = true;
      for (var i = 0; i < 3; i++) {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
      }
      expect(limpezas, ['u1']);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      fim.complete();
      await tester.pumpAndSettle();
      expect(limpezas, ['u1']);
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });

    testWidgets('limpeza que lança: sai do carregando e não quebra o app', (tester) async {
      final auth = FakeAuthService()..contaFoiExcluida = true;
      await tester.pumpWidget(gate(auth, limpar: (uid) async {
        await auth.signOut();
        throw StateError('falhou');
      }));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });

    testWidgets('espera o onSignedIn (adoção de arquivos) antes de limpar', (tester) async {
      final auth = FakeAuthService()..contaFoiExcluida = true;
      final conectado = Completer<void>();
      final limpezas = <String>[];
      await tester.pumpWidget(gate(auth, conectar: (uid) => conectado.future, limpar: (uid) async {
        limpezas.add(uid);
        await auth.signOut();
      }));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pump();
      await tester.pump();
      expect(auth.verificacoesDaConta, 1, reason: 'a pergunta ao servidor sai antes do fim do onSignedIn');
      expect(limpezas, isEmpty);
      conectado.complete();
      await tester.pumpAndSettle();
      expect(limpezas, ['u1']);
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });

    testWidgets('troca rápida: A excluída limpando, B entra; só A é limpa e B fica na tela inicial', (tester) async {
      final auth = FakeAuthService();
      final fim = Completer<void>();
      final limpezas = <String>[];
      await tester.pumpWidget(gate(auth, limpar: (uid) async {
        limpezas.add(uid);
        await auth.signOut();
        await fim.future;
      }));
      await tester.pumpAndSettle();
      auth.contaFoiExcluida = true;
      auth.emitir('A');
      await tester.pump();
      await tester.pump();
      expect(limpezas, ['A']);
      auth.contaFoiExcluida = false;
      auth.emitir('B');
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget, reason: 'SEC-P24-01: nada abre durante a limpeza');
      fim.complete();
      await tester.pumpAndSettle();
      expect(limpezas, ['A']);
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('sem aoContaExcluida (null): não consulta o servidor', (tester) async {
      final auth = FakeAuthService(uidInicial: 'u1')..contaFoiExcluida = true;
      await tester.pumpWidget(MaterialApp(
        home: AuthGate(auth: auth, onSignedIn: (uid) async {}, onSignedOut: () {}, home: const Text('Tela inicial')),
      ));
      await tester.pumpAndSettle();
      expect(auth.verificacoesDaConta, 0);
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('aviso no login: msgContaExcluidaFora, sem citar aparelho', (tester) async {
      expect(msgContaExcluidaFora, isNot(contains('aparelho')));
      expect(msgContaExcluidaFora, contains('excluída'));
    });
  });
}
