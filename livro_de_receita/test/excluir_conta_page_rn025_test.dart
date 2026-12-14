// RN-025 · Tela de exclusão de conta (TELA-EXCLUIR-CONTA.md), menu da conta e aviso no login.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/pages/excluir_conta_page.dart';
import 'package:livro_de_receita/pages/login_page.dart';
import 'package:livro_de_receita/widgets/appbar_customizado.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

// Exclusão controlável: falha com a mensagem dada ou espera o Completer
class _ExclusaoFalsa extends ExclusaoDeConta {
  _ExclusaoFalsa(FakeAuthService auth)
      : super(auth: auth, repositorio: RepositorioDeTeste(), pastaDoApp: () async => Directory.systemTemp);
  final List<String> senhas = [];
  AuthFailure? falha;
  Completer<void>? segurar;

  @override
  Future<void> excluir(String senha) async {
    senhas.add(senha);
    if (segurar != null) await segurar!.future;
    if (falha != null) throw falha!;
  }
}

void main() {
  late FakeAuthService auth;
  late _ExclusaoFalsa exclusao;

  setUp(() {
    auth = FakeAuthService(uidInicial: 'u1', email: 'a@b.c');
    exclusao = _ExclusaoFalsa(auth);
    avisoDoLogin.value = null;
  });

  // Tela inicial falsa com um botão que abre a exclusão por cima
  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => ExcluirContaPage(exclusao: exclusao)),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Finder botaoExcluir() => find.widgetWithText(FilledButton, 'Excluir conta');

  testWidgets('mostra o que é apagado e que não pode ser desfeito', (tester) async {
    await abrir(tester);
    expect(find.text('Excluir sua conta?'), findsOneWidget);
    expect(find.text('Isto apaga para sempre:'), findsOneWidget);
    expect(find.text('sua conta (e-mail e senha).'), findsOneWidget);
    expect(find.text('Não é possível desfazer.'), findsOneWidget);
  });

  testWidgets('senha vazia: "Excluir conta" desabilitado', (tester) async {
    await abrir(tester);
    expect(tester.widget<FilledButton>(botaoExcluir()).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();
    await tester.pump();
    expect(tester.widget<FilledButton>(botaoExcluir()).onPressed, isNotNull);
  });

  testWidgets('Cancelar volta sem excluir', (tester) async {
    await abrir(tester);
    await tester.ensureVisible(find.text('Cancelar'));
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);
    expect(exclusao.senhas, isEmpty);
  });

  testWidgets('senha incorreta: erro no campo, campo limpo, continua na tela', (tester) async {
    exclusao.falha = falhaReautenticacao('wrong-password');
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 'errada');
    await tester.pump();
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
    await tester.pumpAndSettle();
    expect(find.text('Senha incorreta.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.text('Excluir sua conta?'), findsOneWidget);
    expect(avisoDoLogin.value, isNull);
  });

  testWidgets('muitas tentativas: erro no campo', (tester) async {
    exclusao.falha = falhaReautenticacao('too-many-requests');
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 's');
    await tester.pump();
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
    await tester.pumpAndSettle();
    expect(find.textContaining('Aguarde alguns minutos'), findsOneWidget);
  });

  testWidgets('sem internet: SnackBar e senha mantida', (tester) async {
    exclusao.falha = falhaSemInternet;
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 's');
    await tester.pump();
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
    await tester.pumpAndSettle();
    expect(find.text(msgExclusaoSemInternet), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 's');
  });

  testWidgets('falha no meio: aviso acima dos botões e o mesmo botão tenta de novo', (tester) async {
    exclusao.falha = const AuthFailure(msgExclusaoFalhou, tipo: TipoFalha.falha, aposSenha: true);
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 's');
    await tester.pump();
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
    await tester.pumpAndSettle();
    expect(find.text(msgExclusaoFalhou), findsOneWidget);
    exclusao.falha = null;
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
    await tester.pumpAndSettle();
    expect(exclusao.senhas, ['s', 's']);
    expect(find.text('abrir'), findsOneWidget);
  });

  testWidgets('carregando: botões desabilitados e o voltar não sai da tela', (tester) async {
    exclusao.segurar = Completer<void>();
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 's');
    await tester.pump();
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
    await tester.pump();
    expect(find.text('Excluindo sua conta… Não feche o app.'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Cancelar')).onPressed, isNull);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Excluir sua conta?'), findsOneWidget);
    exclusao.segurar!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('sucesso: volta à primeira tela e deixa o aviso para o login', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 'certa');
    await tester.pump();
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
    await tester.pumpAndSettle();
    expect(exclusao.senhas, ['certa']);
    expect(find.text('abrir'), findsOneWidget);
    expect(avisoDoLogin.value, 'Sua conta foi excluída.');
  });

  testWidgets('login mostra "Sua conta foi excluída." até a pessoa digitar', (tester) async {
    avisoDoLogin.value = 'Sua conta foi excluída.';
    await tester.pumpWidget(MaterialApp(home: LoginPage(auth: auth, aviso: avisoDoLogin)));
    expect(find.text('Sua conta foi excluída.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'a');
    await tester.pump();
    expect(find.text('Sua conta foi excluída.'), findsNothing);
  });

  testWidgets('menu da conta: "Excluir conta" por último, separado de "Sair"', (tester) async {
    var abriu = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppbarCustomizado(emailUsuario: 'a@b.c', aoSair: () {}, aoExcluirConta: () => abriu = true),
      ),
    ));
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    expect(find.byType(PopupMenuDivider), findsOneWidget);
    expect(tester.getTopLeft(find.text('Excluir conta')).dy, greaterThan(tester.getTopLeft(find.text('Sair')).dy));
    await tester.tap(find.text('Excluir conta'));
    await tester.pumpAndSettle();
    expect(abriu, isTrue);
  });
}
