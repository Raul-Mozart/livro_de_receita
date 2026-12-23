// T-409 (Q-P24-01, DONO 2026-12-20, opção b): servidor recusa o token da sessão → o app
// sai da conta e mostra no login o aviso de sessão inválida, SEM limpar nada do aparelho.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

void main() {
  group('tokenDaSessaoInvalido', () {
    test('códigos de token recusado', () {
      expect(tokenDaSessaoInvalido('user-token-expired', null), isTrue);
      expect(tokenDaSessaoInvalido('invalid-user-token', null), isTrue);
      expect(tokenDaSessaoInvalido('unknown', 'An internal error has occurred. [ INVALID_REFRESH_TOKEN ]'), isTrue);
      expect(tokenDaSessaoInvalido('unknown', '[ TOKEN_EXPIRED ]'), isTrue);
    });

    test('outros erros não contam (nada muda)', () {
      expect(tokenDaSessaoInvalido('unknown', null), isFalse);
      expect(tokenDaSessaoInvalido('unknown', 'An internal error has occurred.'), isFalse);
      expect(tokenDaSessaoInvalido('network-request-failed', 'TOKEN_EXPIRED'), isFalse);
      expect(tokenDaSessaoInvalido('user-not-found', null), isFalse);
      expect(tokenDaSessaoInvalido('too-many-requests', null), isFalse);
    });
  });

  group('AuthGate (T-409)', () {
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

    testWidgets('sessão inválida: vai ao login com o aviso, sem limpar nada', (tester) async {
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(limpezas, isEmpty, reason: 'nada do aparelho é apagado');
      expect(auth.chamadas, contains('signOut'));
      expect(find.text('Tela inicial'), findsNothing);
      expect(find.text(msgSessaoInvalida), findsOneWidget);
      expect(find.text(msgContaExcluidaFora), findsNothing);
    });

    testWidgets('ao voltar para o app com a sessão recusada, também vai ao login', (tester) async {
      final auth = FakeAuthService(uidInicial: 'u1');
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      expect(find.text('Tela inicial'), findsOneWidget);
      auth.sessaoFoiInvalidada = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(limpezas, isEmpty);
      expect(find.text(msgSessaoInvalida), findsOneWidget);
    });

    testWidgets('entrar de novo na mesma conta abre a tela inicial', (tester) async {
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(find.text(msgSessaoInvalida), findsOneWidget);
      auth.sessaoFoiInvalidada = false;
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('novo login (mesma conta) durante a conferência: resposta velha é ignorada', (tester) async {
      final resposta = Completer<bool>();
      final auth = FakeAuthService()
        ..sessaoFoiInvalidada = true
        ..respostaDaConta = ((_) => resposta.future);
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pump();
      auth.emitir(null);
      await tester.pump();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      resposta.complete(false);
      await tester.pumpAndSettle();
      expect(auth.chamadas, isNot(contains('signOut')));
      expect(find.text('Tela inicial'), findsOneWidget);
      expect(find.text(msgSessaoInvalida), findsNothing);
    });

    testWidgets('saiu durante a conferência: não mostra o aviso', (tester) async {
      final resposta = Completer<bool>();
      final auth = FakeAuthService()
        ..sessaoFoiInvalidada = true
        ..respostaDaConta = ((_) => resposta.future);
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pump();
      auth.emitir(null);
      await tester.pumpAndSettle();
      resposta.complete(false);
      await tester.pumpAndSettle();
      expect(avisoDoLogin.value, isNull);
    });

    testWidgets('designer: o e-mail da conta vem preenchido no login', (tester) async {
      final auth = FakeAuthService(email: 'ana@exemplo.test')..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(find.text('ana@exemplo.test'), findsOneWidget);
      // Designer: com o e-mail preenchido, o foco vai para a senha
      final senha = tester.widget<EditableText>(find.descendant(
        of: find.widgetWithText(TextFormField, 'Senha'),
        matching: find.byType(EditableText),
      ));
      expect(senha.focusNode.hasFocus, isTrue);
    });

    testWidgets('login normal (sem sessão recusada) não puxa o foco para a senha', (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      final senha = tester.widget<EditableText>(find.descendant(
        of: find.widgetWithText(TextFormField, 'Senha'),
        matching: find.byType(EditableText),
      ));
      expect(senha.focusNode.hasFocus, isFalse);
    });

    testWidgets('conta excluída tem prioridade sobre sessão inválida', (tester) async {
      final auth = FakeAuthService()
        ..contaFoiExcluida = true
        ..sessaoFoiInvalidada = true;
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(limpezas, ['u1']);
      expect(find.text(msgContaExcluidaFora), findsOneWidget);
    });
  });
}
