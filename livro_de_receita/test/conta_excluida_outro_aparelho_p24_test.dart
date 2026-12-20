// RN-025 / P24 · Conta excluída em outro aparelho (ou por pedido de e-mail): ao abrir ou
// voltar ao app, com internet, o app descobre, sai da conta, apaga o que é dela no aparelho
// e mostra o aviso próprio (msgContaExcluidaFora) no login. Sem internet nada é apagado.
import 'dart:async';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

void main() {
  group('LimpezaDeContaExcluida', () {
    late Directory pasta;
    late FakeAuthService auth;
    late FakeFirebaseFirestore firestore;
    late List<String> eventos;

    setUp(() async {
      pasta = await Directory.systemTemp.createTemp('p24_');
      auth = FakeAuthService(uidInicial: 'u1');
      firestore = FakeFirebaseFirestore();
      eventos = [];
    });

    tearDown(() async {
      if (await pasta.exists()) await pasta.delete(recursive: true);
    });

    LimpezaDeContaExcluida limpeza({Future<void> Function()? banco}) => LimpezaDeContaExcluida(
      auth: auth,
      repositorio: ReceitaRepository(firestore: firestore, uid: 'u1'),
      apagarBancoLocal: banco ??
          () async {
            eventos.add('banco:${auth.chamadas.contains('signOut') ? 'depois' : 'antes'}');
          },
      pastaDoApp: () async => pasta,
    );

    test('sai da conta, apaga fotos e pasta da conta e o banco local; outra conta fica', () async {
      final foto = await File('${pasta.path}/receitas_images/1_bolo.jpg').create(recursive: true);
      final fotoNova = await File('${pasta.path}/contas/u1/fotos/2.jpg').create(recursive: true);
      final fotoAlheia = await File('${pasta.path}/receitas_images/9_outra.jpg').create(recursive: true);
      final progresso = await File('${pasta.path}/contas/u1/progresso_preparo.json').create(recursive: true);
      final deOutra = await File('${pasta.path}/contas/u2/progresso_preparo.json').create(recursive: true);
      ReceitaRepository(firestore: firestore, uid: 'u1').save(receitaExemplo(titulo: 'Bolo', imagem: foto.path));
      ReceitaRepository(firestore: firestore, uid: 'u2').save(receitaExemplo(titulo: 'Alheia', imagem: fotoAlheia.path));

      await limpeza().limpar();

      expect(auth.chamadas, contains('signOut'));
      expect(eventos, ['banco:depois'], reason: 'sai da conta antes de apagar o banco local');
      expect(await foto.exists(), isFalse);
      expect(await fotoNova.exists(), isFalse);
      expect(await progresso.exists(), isFalse);
      expect(await fotoAlheia.exists(), isTrue, reason: 'foto de outra conta (P21)');
      expect(await deOutra.exists(), isTrue, reason: 'pasta de outra conta (P21)');
    });

    test('foto citada fora das pastas permitidas não é apagada (S-05)', () async {
      final fora = await File('${pasta.path}/outra_pasta/x.jpg').create(recursive: true);
      ReceitaRepository(firestore: firestore, uid: 'u1').save(receitaExemplo(titulo: 'X', imagem: fora.path));
      await limpeza().limpar();
      expect(await fora.exists(), isTrue);
    });

    test('falha ao apagar o banco local não impede o resto nem lança erro', () async {
      final progresso = await File('${pasta.path}/contas/u1/progresso_preparo.json').create(recursive: true);
      await limpeza(banco: () async => throw StateError('falhou')).limpar();
      expect(auth.chamadas, contains('signOut'));
      expect(await progresso.exists(), isFalse);
    });
  });

  group('AuthGate (P24)', () {
    setUp(() => avisoDoLogin.value = null);
    tearDown(() => avisoDoLogin.value = null);

    Widget app(FakeAuthService auth, List<String> limpezas) => MaterialApp(
      home: AuthGate(
        auth: auth,
        onSignedIn: (uid) async {},
        onSignedOut: () {},
        home: const Text('Tela inicial'),
        aoContaExcluida: (uid) async {
          limpezas.add(uid);
          await auth.signOut();
        },
      ),
    );

    testWidgets('conta excluída: limpa a conta e mostra o aviso no login', (tester) async {
      // Entra depois da tela montada: o fake só repassa eventos novos depois do 1º
      final auth = FakeAuthService()..contaFoiExcluida = true;
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(limpezas, ['u1']);
      expect(find.text('Tela inicial'), findsNothing);
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });

    testWidgets('conta existe (ou sem internet): nada é apagado e a tela inicial fica', (tester) async {
      final auth = FakeAuthService(uidInicial: 'u1');
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      expect(auth.verificacoesDaConta, 1);
      expect(limpezas, isEmpty);
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('ao voltar para o app confere de novo', (tester) async {
      final auth = FakeAuthService(uidInicial: 'u1');
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.contaFoiExcluida = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(auth.verificacoesDaConta, 2);
      expect(limpezas, ['u1']);
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });

    testWidgets('SEC-P24-01: enquanto limpa, o login não aparece (carregando)', (tester) async {
      final auth = FakeAuthService()..contaFoiExcluida = true;
      final fim = Completer<void>();
      await tester.pumpWidget(MaterialApp(
        home: AuthGate(
          auth: auth,
          onSignedIn: (uid) async {},
          onSignedOut: () {},
          home: const Text('Tela inicial'),
          aoContaExcluida: (uid) async {
            await auth.signOut();
            await fim.future;
          },
        ),
      ));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(msgContaExcluidaFora), findsNothing);
      fim.complete();
      await tester.pumpAndSettle();
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });

    testWidgets('T-372: B entra antes da resposta sobre A: não limpa nem avisa na tela de B', (tester) async {
      final auth = FakeAuthService();
      final respostaA = Completer<bool>();
      auth.respostaDaConta = (uid) => uid == 'a' ? respostaA.future : Future.value(false);
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('a');
      await tester.pumpAndSettle();
      auth.emitir(null); // o Firebase desconecta A sozinho
      await tester.pumpAndSettle();
      auth.emitir('b');
      await tester.pumpAndSettle();
      respostaA.complete(true);
      await tester.pumpAndSettle();
      expect(limpezas, isEmpty, reason: 'limpar agora desconectaria B e apagaria o banco dele');
      expect(avisoDoLogin.value, isNull);
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('T-372 controle: A sai e ninguém entra: limpa e avisa', (tester) async {
      final auth = FakeAuthService();
      final respostaA = Completer<bool>();
      auth.respostaDaConta = (uid) => respostaA.future;
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('a');
      await tester.pumpAndSettle();
      auth.emitir(null);
      await tester.pumpAndSettle();
      respostaA.complete(true);
      await tester.pumpAndSettle();
      expect(limpezas, ['a']);
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });

    testWidgets('sem usuário conectado não consulta o servidor', (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(auth.verificacoesDaConta, 0);
    });
  });
}
