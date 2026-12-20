// J-04 · ADR-004 · TEXTOS.md "Política de Privacidade": link no login, no menu da conta e na exclusão.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/pages/excluir_conta_page.dart';
import 'package:livro_de_receita/pages/login_page.dart';
import 'package:livro_de_receita/util/links.dart';
import 'package:livro_de_receita/widgets/appbar_customizado.dart';

import 'fakes.dart';

const _url = 'https://exemplo.pages.dev/livro-de-receitas/privacidade/';

void main() {
  late List<Uri> abertas;
  late bool abre;

  setUp(() {
    abertas = [];
    abre = true;
    LinksDoApp.urlPolitica = _url;
    LinksDoApp.abridor = (uri) async {
      abertas.add(uri);
      return abre;
    };
  });

  tearDown(() {
    LinksDoApp.urlPolitica = kUrlPoliticaPrivacidade;
  });

  test('constante vazia até a página existir: links ocultos (não publicar placeholder)', () {
    LinksDoApp.urlPolitica = kUrlPoliticaPrivacidade;
    expect(kUrlPoliticaPrivacidade.isEmpty || kUrlPoliticaPrivacidade.startsWith('https://'), isTrue);
    expect(kAncoraExclusao, 'como-excluir-sua-conta');
  });

  testWidgets('login: sem URL, não mostra o link', (tester) async {
    LinksDoApp.urlPolitica = '';
    await tester.pumpWidget(MaterialApp(home: LoginPage(auth: FakeAuthService())));
    expect(find.text('Política de Privacidade'), findsNothing);
  });

  testWidgets('login: link abre a Política nos dois modos', (tester) async {
    await tester.pumpWidget(MaterialApp(home: LoginPage(auth: FakeAuthService())));
    await tester.ensureVisible(find.text('Política de Privacidade'));
    await tester.tap(find.text('Política de Privacidade'));
    await tester.pump();
    expect(abertas, [Uri.parse(_url)]);

    await tester.ensureVisible(find.text('Não tem conta? Criar conta'));
    await tester.tap(find.text('Não tem conta? Criar conta'));
    await tester.pumpAndSettle();
    expect(find.text('Política de Privacidade'), findsOneWidget);
    expect(find.bySemanticsLabel('Política de Privacidade, abre no navegador'), findsOneWidget);
  });

  testWidgets('navegador não abre: SnackBar e "Copiar link" copia a URL', (tester) async {
    abre = false;
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copiado = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(MaterialApp(home: LoginPage(auth: FakeAuthService())));
    await tester.ensureVisible(find.text('Política de Privacidade'));
    await tester.tap(find.text('Política de Privacidade'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível abrir o navegador. Copie o link e abra em outro aplicativo.'), findsOneWidget);
    await tester.tap(find.text('Copiar link'));
    await tester.pumpAndSettle();
    expect(copiado, _url);
    expect(find.text('Link copiado.'), findsOneWidget);
  });

  testWidgets('menu da conta: Sair, Política, divisor, Excluir conta', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppbarCustomizado(emailUsuario: 'a@b.c', aoSair: () {}, aoExcluirConta: () {}),
      ),
    ));
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    final ySair = tester.getTopLeft(find.text('Sair')).dy;
    final yPol = tester.getTopLeft(find.text('Política de Privacidade')).dy;
    final yExc = tester.getTopLeft(find.text('Excluir conta')).dy;
    expect(ySair < yPol && yPol < yExc, isTrue);
    await tester.tap(find.text('Política de Privacidade'));
    await tester.pumpAndSettle();
    expect(abertas, [Uri.parse(_url)]);
  });

  // Testador 2026-12-20: fonte grande (acessibilidade) em tela estreita
  for (final escala in [2.0, 3.0]) {
    testWidgets('menu da conta com fonte ${escala}x em 320 px: sem estouro, item tocável', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: Scaffold(appBar: AppbarCustomizado(emailUsuario: 'nome.bem.comprido@exemplo.com.br', aoSair: () {}, aoExcluirConta: () {})),
      ));
      await tester.tap(find.byTooltip('Conta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Política de Privacidade'));
      await tester.pumpAndSettle();
      expect(abertas, [Uri.parse(_url)]);
    }); // BUG-L67 corrigido: Flexible em "Sair" e "Excluir conta"
  }

  testWidgets('abridor lança exceção: não quebra, mostra a SnackBar de copiar', (tester) async {
    LinksDoApp.abridor = (uri) async => throw StateError('sem navegador');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(appBar: AppbarCustomizado(emailUsuario: 'a@b.c', aoSair: () {}, aoExcluirConta: () {})),
    ));
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Política de Privacidade'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível abrir o navegador. Copie o link e abra em outro aplicativo.'), findsOneWidget);
  });

  testWidgets('menu da conta: sem URL, sem o item', (tester) async {
    LinksDoApp.urlPolitica = '';
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(appBar: AppbarCustomizado(emailUsuario: 'a@b.c', aoSair: () {}, aoExcluirConta: () {})),
    ));
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    expect(find.text('Política de Privacidade'), findsNothing);
  });

  testWidgets('exclusão: "O que acontece com os meus dados" abre a seção da Política', (tester) async {
    final auth = FakeAuthService(uidInicial: 'u1', email: 'a@b.c');
    final exclusao = ExclusaoDeConta(
      auth: auth,
      repositorio: RepositorioDeTeste(),
      pastaDoApp: () async => Directory.systemTemp,
    );
    await tester.pumpWidget(MaterialApp(home: ExcluirContaPage(exclusao: exclusao)));
    await tester.ensureVisible(find.text('O que acontece com os meus dados'));
    await tester.tap(find.text('O que acontece com os meus dados'));
    await tester.pump();
    expect(abertas, [Uri.parse('$_url#como-excluir-sua-conta')]);
  });

  testWidgets('exclusão: pedido de cópia pelo e-mail de contato (dono, 2026-12-20)', (tester) async {
    final exclusao = ExclusaoDeConta(
      auth: FakeAuthService(uidInicial: 'u1', email: 'a@b.c'),
      repositorio: RepositorioDeTeste(),
      pastaDoApp: () async => Directory.systemTemp,
    );
    await tester.pumpWidget(MaterialApp(home: ExcluirContaPage(exclusao: exclusao)));
    expect(find.text('Quer uma cópia das suas receitas antes? Peça por e-mail: mozartlabs.suporte@gmail.com'), findsOneWidget);
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copiado = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.ensureVisible(find.text('Copiar e-mail'));
    await tester.tap(find.text('Copiar e-mail'));
    await tester.pumpAndSettle();
    expect(copiado, 'mozartlabs.suporte@gmail.com');
    expect(find.text('E-mail copiado.'), findsOneWidget);
  });
}
