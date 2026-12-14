// RN-025 · Tela de exclusão de conta: bordas (duplo toque, foco, fonte 200%, aviso do
// login, integração pelo menu real da tela inicial). TELA-EXCLUIR-CONTA.md seções 4 e 5.
// Complementa excluir_conta_page_rn025_test.dart (testador, 2026-12-13, commit 1e63086).
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/main.dart';
import 'package:livro_de_receita/pages/excluir_conta_page.dart';
import 'package:livro_de_receita/pages/login_page.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

class _ExclusaoFalsa extends ExclusaoDeConta {
  _ExclusaoFalsa(FakeAuthService auth)
      : super(auth: auth, repositorio: RepositorioDeTeste(), pastaDoApp: () async => Directory.systemTemp);
  final List<String> senhas = [];
  AuthFailure? falha;
  Object? erro;
  Completer<void>? segurar;

  @override
  Future<void> excluir(String senha) async {
    senhas.add(senha);
    if (segurar != null) await segurar!.future;
    if (erro != null) throw erro!;
    if (falha != null) throw falha!;
  }
}

const _senhaIncorreta = AuthFailure('Senha incorreta.', tipo: TipoFalha.senhaIncorreta);
const _muitas = AuthFailure('Muitas tentativas. Aguarde alguns minutos e tente de novo.',
    tipo: TipoFalha.muitasTentativas);

void main() {
  late FakeAuthService auth;
  late _ExclusaoFalsa exclusao;

  setUp(() {
    auth = FakeAuthService(uidInicial: 'u1', email: 'a@b.c');
    exclusao = _ExclusaoFalsa(auth);
    avisoDoLogin.value = null;
  });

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
  FocusNode focoSenha(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).focusNode!;

  Future<void> digitarETocar(WidgetTester tester, String senha) async {
    await tester.enterText(find.byType(TextField), senha);
    await tester.pump();
    await tester.ensureVisible(botaoExcluir());
    await tester.tap(botaoExcluir());
  }

  // Tela pequena (360x640 dp) com fonte em 200%
  void fonte200(WidgetTester tester) {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  group('RN-025 repetição', () {
    testWidgets('duplo toque rápido em "Excluir conta": o processo roda uma vez só', (tester) async {
      exclusao.segurar = Completer<void>();
      await abrir(tester);
      await tester.enterText(find.byType(TextField), 's');
      await tester.pump();
      await tester.ensureVisible(botaoExcluir());
      final centro = tester.getCenter(botaoExcluir());
      // Mesmo quadro: o callback antigo ainda está no botão
      final callback = tester.widget<FilledButton>(botaoExcluir()).onPressed!;
      await tester.tapAt(centro);
      callback();
      await tester.pump();
      // Quadro seguinte: botão já desabilitado
      await tester.tapAt(centro);
      await tester.pump();
      expect(exclusao.senhas, ['s']);
      exclusao.segurar!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('"concluído" do teclado não dispara a exclusão (TELA seção 3)', (tester) async {
      await abrir(tester);
      await tester.enterText(find.byType(TextField), 's');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(exclusao.senhas, isEmpty);
    });
  });

  group('RN-025 foco e estado após erro', () {
    // Caso real: a confirmação demora, a tela passa por "Excluindo…" (campo desabilitado)
    // e só depois a senha é recusada.
    testWidgets('BUG-L32 senha incorreta depois de "Excluindo…": foco volta ao campo', (tester) async {
      exclusao.segurar = Completer<void>();
      exclusao.falha = _senhaIncorreta;
      await abrir(tester);
      await digitarETocar(tester, 'errada');
      await tester.pump();
      expect(find.text('Excluindo sua conta… Não feche o app.'), findsOneWidget);
      exclusao.segurar!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Senha incorreta.'), findsOneWidget);
      expect(focoSenha(tester).hasFocus, isTrue, reason: 'TELA seção 5: senha errada → foco volta ao campo');
    });

    testWidgets('BUG-L32 muitas tentativas depois de "Excluindo…": foco no campo e senha mantida', (tester) async {
      exclusao.segurar = Completer<void>();
      exclusao.falha = _muitas;
      await abrir(tester);
      await digitarETocar(tester, 'abc');
      await tester.pump();
      exclusao.segurar!.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Aguarde alguns minutos'), findsOneWidget);
      expect(focoSenha(tester).hasFocus, isTrue);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'abc');
      expect(tester.widget<FilledButton>(botaoExcluir()).onPressed, isNotNull, reason: 'o servidor decide');
    });

    testWidgets('erro da senha some ao digitar de novo', (tester) async {
      exclusao.falha = _senhaIncorreta;
      await abrir(tester);
      await digitarETocar(tester, 'errada');
      await tester.pumpAndSettle();
      expect(find.text('Senha incorreta.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'n');
      await tester.pump();
      expect(find.text('Senha incorreta.'), findsNothing);
    });

    testWidgets('sem internet ANTES da senha: SnackBar; DEPOIS da senha: aviso fixo', (tester) async {
      exclusao.falha = falhaSemInternet;
      await abrir(tester);
      await digitarETocar(tester, 's');
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text(msgExclusaoSemInternet)), findsOneWidget);

      exclusao.falha = const AuthFailure(msgExclusaoSemInternet, tipo: TipoFalha.semInternet, aposSenha: true);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await tester.ensureVisible(botaoExcluir());
      await tester.tap(botaoExcluir());
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(SnackBar), matching: find.text(msgExclusaoSemInternet)), findsNothing);
      expect(find.text(msgExclusaoSemInternet), findsOneWidget);
    });

    testWidgets('erro inesperado (não AuthFailure): não fica presa em "Excluindo…"', (tester) async {
      exclusao.erro = StateError('plugin');
      await abrir(tester);
      await digitarETocar(tester, 's');
      await tester.pumpAndSettle();
      expect(find.text('Excluindo sua conta… Não feche o app.'), findsNothing);
      expect(find.text(msgExclusaoFalhou), findsOneWidget);
      expect(tester.widget<FilledButton>(botaoExcluir()).onPressed, isNotNull);
    });

    testWidgets('carregando: sem seta de voltar na barra', (tester) async {
      exclusao.segurar = Completer<void>();
      await abrir(tester);
      await digitarETocar(tester, 's');
      await tester.pump();
      expect(find.byType(BackButton), findsNothing);
      exclusao.segurar!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('RN-025 acessibilidade: fonte 200% em 360x640', () {
    testWidgets('estado inicial e senha incorreta: sem overflow e tudo alcançável', (tester) async {
      fonte200(tester);
      exclusao.falha = _senhaIncorreta;
      await abrir(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await digitarETocar(tester, 'x');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Senha incorreta.'), findsOneWidget);
    });

    testWidgets('carregando e falha no meio: sem overflow', (tester) async {
      fonte200(tester);
      exclusao.segurar = Completer<void>();
      exclusao.falha = falhaExclusao;
      await abrir(tester);
      await digitarETocar(tester, 'x');
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Excluindo sua conta… Não feche o app.'), findsOneWidget);
      exclusao.segurar!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(msgExclusaoFalhou));
      expect(find.text(msgExclusaoFalhou), findsOneWidget);
    });

    testWidgets('login com "Sua conta foi excluída.": sem overflow', (tester) async {
      fonte200(tester);
      avisoDoLogin.value = ExcluirContaPage.msgSucesso;
      await tester.pumpWidget(MaterialApp(home: LoginPage(auth: auth, aviso: avisoDoLogin)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(ExcluirContaPage.msgSucesso), findsOneWidget);
    });
  });

  group('RN-025 aviso no login', () {
    Future<void> login(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(home: LoginPage(auth: auth, aviso: avisoDoLogin)));
      await tester.pumpAndSettle();
    }

    testWidgets('some ao digitar e não volta ao apagar o texto nem ao reabrir o login', (tester) async {
      avisoDoLogin.value = ExcluirContaPage.msgSucesso;
      await login(tester);
      await tester.enterText(find.byType(TextFormField).first, 'a');
      await tester.pump();
      await tester.enterText(find.byType(TextFormField).first, '');
      await tester.pump();
      expect(find.text(ExcluirContaPage.msgSucesso), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await login(tester);
      expect(find.text(ExcluirContaPage.msgSucesso), findsNothing);
    });

    testWidgets('some ao digitar a senha', (tester) async {
      avisoDoLogin.value = ExcluirContaPage.msgSucesso;
      await login(tester);
      await tester.enterText(find.byType(TextFormField).at(1), 'x');
      await tester.pump();
      expect(find.text(ExcluirContaPage.msgSucesso), findsNothing);
    });

    testWidgets('some ao tocar em "Entrar" mesmo com campos vazios', (tester) async {
      avisoDoLogin.value = ExcluirContaPage.msgSucesso;
      await login(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Entrar'));
      await tester.pumpAndSettle();
      expect(find.text(ExcluirContaPage.msgSucesso), findsNothing);
    });

    testWidgets('alternar para "Criar conta" e voltar sem digitar: o aviso continua', (tester) async {
      avisoDoLogin.value = ExcluirContaPage.msgSucesso;
      await login(tester);
      final alternar = find.byType(TextButton).last;
      await tester.ensureVisible(alternar);
      await tester.tap(alternar);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(TextButton).last);
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();
      expect(find.text(ExcluirContaPage.msgSucesso), findsOneWidget);
    });
  });

  group('RN-025 integração pelo app real (MainApp → menu Conta → tela → login)', () {
    late RepositorioDeTeste repo;

    setUp(() {
      repo = RepositorioDeTeste();
    });

    tearDown(ReceitaRepository.desconectar);

    Future<void> abrirApp(WidgetTester tester, FakeAuthService a) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MainApp(auth: a, conectarUsuario: (uid) async => ReceitaRepository.conectar(repo)));
      await tester.pumpAndSettle();
    }

    Future<void> menuExcluir(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Conta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir conta'));
      await tester.pumpAndSettle();
    }

    testWidgets('menu "Excluir conta" abre a tela e "Cancelar" volta sem apagar', (tester) async {
      repo.save(receitaExemplo(titulo: 'Bolo de cenoura'));
      await abrirApp(tester, auth);
      await menuExcluir(tester);
      expect(find.text('Excluir sua conta?'), findsOneWidget);
      await tester.ensureVisible(find.text('Cancelar'));
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Bolo de cenoura'), findsOneWidget);
      expect(auth.chamadas, isEmpty);
    });

    testWidgets('fluxo completo: senha → receitas apagadas → conta → login com aviso', (tester) async {
      repo.save(receitaExemplo(titulo: 'Bolo de cenoura'));
      await abrirApp(tester, auth);
      await menuExcluir(tester);
      await tester.enterText(find.byType(TextField), 'segredo');
      await tester.pump();
      await tester.ensureVisible(botaoExcluir());
      await tester.tap(botaoExcluir());
      // A exclusão real passa por E/S de verdade (path_provider/arquivos): deixar rodar fora do FakeAsync
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      }
      await tester.pumpAndSettle();
      expect(auth.chamadas.where((c) => c != 'signOut'), ['reauth:segredo', 'deleteAccount']);
      expect(await repo.getAll(), isEmpty);
      expect(find.byType(ExcluirContaPage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(ExcluirContaPage.msgSucesso), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('senha incorreta no app real: continua conectado e com as receitas', (tester) async {
      repo.save(receitaExemplo(titulo: 'Bolo de cenoura'));
      auth.falhaReautenticacao = _senhaIncorreta;
      await abrirApp(tester, auth);
      await menuExcluir(tester);
      await tester.enterText(find.byType(TextField), 'errada');
      await tester.pump();
      await tester.ensureVisible(botaoExcluir());
      await tester.tap(botaoExcluir());
      await tester.pumpAndSettle();
      expect(find.text('Senha incorreta.'), findsOneWidget);
      expect(auth.chamadas, ['reauth:errada']);
      expect(await repo.getAll(), hasLength(1));
    });
  });
}
