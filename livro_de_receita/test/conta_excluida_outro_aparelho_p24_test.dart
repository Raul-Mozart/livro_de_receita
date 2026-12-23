// RN-025 / P24 · Conta excluída em outro aparelho (ou por pedido de e-mail): ao abrir ou
// voltar ao app, com internet, o app descobre, sai da conta, apaga o que é dela no aparelho
// e mostra o aviso próprio (msgContaExcluidaFora) no login. Sem internet nada é apagado.
import 'dart:async';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/auth_service.dart';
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

    test('T-389: apagarPastaDaConta apaga só contas/<uid>/ (com fotos); outra conta e arquivos antigos ficam', () async {
      final fotoA = await File('${pasta.path}/contas/a/fotos/1.jpg').create(recursive: true);
      final rascunhoA = await File('${pasta.path}/contas/a/rascunho_receita.json').create(recursive: true);
      final deB = await File('${pasta.path}/contas/b/progresso_preparo.json').create(recursive: true);
      final fotoB = await File('${pasta.path}/contas/b/fotos/2.jpg').create(recursive: true);
      final antigo = await File('${pasta.path}/unidades_salvas.json').create(recursive: true);
      final fotoComum = await File('${pasta.path}/receitas_images/3.jpg').create(recursive: true);

      await ArquivosDaConta.apagarPastaDaConta('a', pastaDoApp: () async => pasta);

      expect(await fotoA.exists(), isFalse);
      expect(await rascunhoA.exists(), isFalse);
      expect(await Directory('${pasta.path}/contas/a').exists(), isFalse);
      expect(await deB.exists(), isTrue, reason: 'pasta da conta conectada');
      expect(await fotoB.exists(), isTrue);
      expect(await antigo.exists(), isTrue, reason: 'arquivo antigo pode ser da conta conectada');
      expect(await fotoComum.exists(), isTrue, reason: 'pasta comum antiga não é lida sem o banco de A');
      ArquivosDaConta.reiniciarExcluidas();
    });

    test('T-389: limpeza parcial apaga a pasta e as fotos antigas de A; B, banco local e raiz ficam', () async {
      final fotoAntigaA = await File('${pasta.path}/receitas_images/1_pudim.jpg').create(recursive: true);
      final fotoNovaA = await File('${pasta.path}/contas/a/fotos/bolo.jpg').create(recursive: true);
      final rascunhoA = await File('${pasta.path}/contas/a/rascunho_receita.json').create(recursive: true);
      final fotoAntigaB = await File('${pasta.path}/receitas_images/9_torta.jpg').create(recursive: true);
      final deB = await File('${pasta.path}/contas/b/progresso_preparo.json').create(recursive: true);
      final antigo = await File('${pasta.path}/unidades_salvas.json').create(recursive: true);
      final fora = await File('${pasta.path}/outra_pasta/x.jpg').create(recursive: true);
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'Pudim', imagem: fotoAntigaA.path));
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'Bolo', imagem: fotoNovaA.path));
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'X', imagem: fora.path));
      ReceitaRepository(firestore: firestore, uid: 'b').save(receitaExemplo(titulo: 'Torta', imagem: fotoAntigaB.path));

      await limparPastaDeContaExcluida(
        ReceitaRepository(firestore: firestore, uid: 'a'),
        pastaDoApp: () async => pasta,
      );

      expect(await fotoAntigaA.exists(), isFalse, reason: 'citada por receita de A no banco local');
      expect(await fotoNovaA.exists(), isFalse);
      expect(await rascunhoA.exists(), isFalse);
      expect(await fotoAntigaB.exists(), isTrue, reason: 'foto de B');
      expect(await deB.exists(), isTrue);
      expect(await antigo.exists(), isTrue, reason: 'arquivo antigo da raiz pode ser de B');
      expect(await fora.exists(), isTrue, reason: 'fora das pastas permitidas (S-05)');
      expect(auth.chamadas, isNot(contains('signOut')), reason: 'B continua conectada');
      final deBNoBanco = await ReceitaRepository(firestore: firestore, uid: 'b').getAll();
      expect(deBNoBanco, hasLength(1), reason: 'banco local fica');
      ArquivosDaConta.reiniciarExcluidas();
    });

    test('SEC-T389-01: foto antiga citada por A e também pela conta conectada B fica', () async {
      final comum = await File('${pasta.path}/receitas_images/5_comum.jpg').create(recursive: true);
      final soDeA = await File('${pasta.path}/receitas_images/6_a.jpg').create(recursive: true);
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'Pudim', imagem: comum.path));
      ReceitaRepository(firestore: firestore, uid: 'a').save(receitaExemplo(titulo: 'Bolo', imagem: soDeA.path));
      // Mesmo arquivo citado por B com outra grafia do caminho (canonicalize iguala)
      ReceitaRepository(firestore: firestore, uid: 'b')
          .save(receitaExemplo(titulo: 'Torta', imagem: '${pasta.path}/receitas_images/./5_comum.jpg'));

      await limparPastaDeContaExcluida(
        ReceitaRepository(firestore: firestore, uid: 'a'),
        contaConectada: ReceitaRepository(firestore: firestore, uid: 'b'),
        pastaDoApp: () async => pasta,
      );

      expect(await comum.exists(), isTrue, reason: 'B também usa');
      expect(await soDeA.exists(), isFalse);
      ArquivosDaConta.reiniciarExcluidas();
    });

    test('SEC-T389-02: a conta fica marcada como excluída antes de esperar a fila', () async {
      final marcadaAntes = <bool>[];
      await limparPastaDeContaExcluida(
        _RepositorioQueObserva(firestore, () => marcadaAntes.add(ArquivosDaConta.estaExcluida('a'))),
        pastaDoApp: () async => pasta,
      );
      expect(marcadaAntes, [true], reason: 'marcada antes de ler o banco e esperar a fila');
      ArquivosDaConta.reiniciarExcluidas();
    });

    test('SEC-T389-03: uid inválido não amplia a pasta permitida das fotos', () async {
      final deB = await File('${pasta.path}/contas/b/fotos/1.jpg').create(recursive: true);
      await apagarFotosDaConta([deB.path], uid: '', pastaDoApp: () async => pasta);
      expect(await deB.exists(), isTrue);
    });

    test('T-389: falha ao ler o banco local de A não impede apagar a pasta', () async {
      final rascunhoA = await File('${pasta.path}/contas/a/rascunho_receita.json').create(recursive: true);
      await limparPastaDeContaExcluida(_RepositorioQueFalha(firestore), pastaDoApp: () async => pasta);
      expect(await rascunhoA.exists(), isFalse);
      ArquivosDaConta.reiniciarExcluidas();
    });

    test('BUG-L85: leitura das fotos que lança erro (de A ou da conectada) não impede apagar a pasta de A', () async {
      final rascunhoA = await File('${pasta.path}/contas/a/rascunho_receita.json').create(recursive: true);
      await limparPastaDeContaExcluida(
        _RepositorioQueLanca(firestore, 'a'),
        contaConectada: _RepositorioQueLanca(firestore, 'b'),
        pastaDoApp: () async => pasta,
      );
      expect(await rascunhoA.exists(), isFalse);
      ArquivosDaConta.reiniciarExcluidas();
    });

    test('T-389: uid inválido não apaga nada fora da pasta', () async {
      final fora = await File('${pasta.path}/contas/a/x.json').create(recursive: true);
      await ArquivosDaConta.apagarPastaDaConta('../contas', pastaDoApp: () async => pasta);
      expect(await fora.exists(), isTrue);
      ArquivosDaConta.reiniciarExcluidas();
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

    Widget app(FakeAuthService auth, List<String> limpezas, {List<String>? pastasApagadas}) => MaterialApp(
      home: AuthGate(
        auth: auth,
        onSignedIn: (uid) async {},
        onSignedOut: () {},
        home: const Text('Tela inicial'),
        aoContaExcluida: (uid) async {
          limpezas.add(uid);
          await auth.signOut();
        },
        aoContaExcluidaComOutraConectada: pastasApagadas == null ? null : (uid) async => pastasApagadas.add(uid),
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

    testWidgets('T-372/T-389: B entra antes da resposta sobre A: só a pasta de A sai; B fica, sem aviso', (tester) async {
      final auth = FakeAuthService();
      final respostaA = Completer<bool>();
      auth.respostaDaConta = (uid) => uid == 'a' ? respostaA.future : Future.value(false);
      final limpezas = <String>[];
      final pastasApagadas = <String>[];
      await tester.pumpWidget(app(auth, limpezas, pastasApagadas: pastasApagadas));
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
      expect(pastasApagadas, ['a'], reason: 'T-389 (DONO 2026-12-22): só a pasta e as fotos de A');
      expect(auth.chamadas, isNot(contains('signOut')), reason: 'B continua conectada');
      expect(avisoDoLogin.value, isNull);
      expect(find.text('Tela inicial'), findsOneWidget);
    });

    testWidgets('T-389: sessão recusada de A com B já conectada não apaga a pasta de A', (tester) async {
      final auth = FakeAuthService();
      final respostaA = Completer<EstadoDaConta>();
      auth.estadoDaConta = (uid) => uid == 'a' ? respostaA.future : Future.value(EstadoDaConta.ativa);
      final pastasApagadas = <String>[];
      await tester.pumpWidget(app(auth, [], pastasApagadas: pastasApagadas));
      await tester.pumpAndSettle();
      auth.emitir('a');
      await tester.pumpAndSettle();
      auth.emitir(null);
      await tester.pumpAndSettle();
      auth.emitir('b');
      await tester.pumpAndSettle();
      respostaA.complete(EstadoDaConta.sessaoInvalida);
      await tester.pumpAndSettle();
      expect(pastasApagadas, isEmpty, reason: 'sessão recusada não é conta excluída (T-409: nada é apagado)');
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

// T-389: banco local ilegível (ex.: terminado) → a leitura das fotos falha
class _RepositorioQueFalha extends ReceitaRepository {
  _RepositorioQueFalha(FakeFirebaseFirestore firestore) : super(firestore: firestore, uid: 'a');

  @override
  Future<List<String>> fotosNoAparelho() async => const [];
}

// SEC-T389-02: avisa quando a limpeza lê o banco local de A (logo antes de esperar a fila)
class _RepositorioQueObserva extends ReceitaRepository {
  _RepositorioQueObserva(FakeFirebaseFirestore firestore, this.aoLer) : super(firestore: firestore, uid: 'a');

  final void Function() aoLer;

  @override
  Future<List<String>> fotosNoAparelho() async {
    aoLer();
    return const [];
  }
}

// BUG-L85: leitura do banco local que lança erro em vez de devolver lista vazia
class _RepositorioQueLanca extends ReceitaRepository {
  _RepositorioQueLanca(FakeFirebaseFirestore firestore, String uid) : super(firestore: firestore, uid: uid);

  @override
  Future<List<String>> fotosNoAparelho() async => throw StateError('banco terminado');
}
