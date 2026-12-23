// Testador 2026-12-20: bordas que faltavam do T-409 (RN-025 bloco "Sessão expirada") e do
// T-387 (RN-005 bordas "ingredientes do próximo passo" e "mostra/abre os ingredientes do passo N").
// Só testes; não altera produção.
import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/assistant/local_recipe_interpreter.dart';
import 'package:livro_de_receita/assistant/recipe_assistant_service.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

import 'fakes.dart';

// Repositório com gravações pendentes que conta quantas vezes alguém esperou por elas
class _RepoComPendentes extends ReceitaRepository {
  _RepoComPendentes(FakeFirebaseFirestore f) : super(firestore: f, uid: 'u1');
  int esperas = 0;
  @override
  Future<bool> waitForPendingWrites({Duration timeout = const Duration(seconds: 5)}) async {
    esperas++;
    return false;
  }
}

const _ingredientes = [
  '1 xícara de açúcar',
  '100 gramas de manteiga',
  '3 ovos',
  '2 xícaras de farinha',
  '1 colher de fermento',
];
const _passos = [
  'Bata os ovos.',
  'Junte o açúcar e a manteiga.',
  'Acrescente a farinha e o fermento.',
  'Leve ao forno por 40 minutos.',
];
const _passo2 = 'O passo 2 usa 1 xícara de açúcar e 100 gramas de manteiga.';
const _passo3 = 'O passo 3 usa 2 xícaras de farinha e 1 colher de fermento.';
const _passo4 = 'O passo 4 não usa ingrediente da lista. Ele diz: Leve ao forno por 40 minutos.';
const _ultimo = 'Você está no último passo, não tem passo depois dele.';

LocalRecipeInterpreter _i({
  int passo = 0,
  String? modo = RecipeAssistantModes.passos,
  List<String> passos = _passos,
  List<bool>? concluidos,
}) =>
    LocalRecipeInterpreter(RecipeAssistantService.buildContext(
      title: 'Bolo simples',
      ingredients: _ingredientes,
      instructions: passos,
      currentStepIndex: passo,
      instructionChecked: concluidos,
      mode: modo,
    ));

void main() {
  // ---------------------------------------------------------------- T-409
  group('T-409 / RN-025 "Sessão expirada": bordas', () {
    late List<String> anuncios;

    setUp(() {
      avisoDoLogin.value = null;
      anuncios = [];
    });
    tearDown(() {
      avisoDoLogin.value = null;
      ReceitaRepository.desconectar();
    });

    void ouvirAnuncios(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
        SystemChannels.accessibility,
        (msg) async {
          anuncios.add(msg.toString());
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, null));
    }

    Widget app(FakeAuthService auth, List<String> limpezas, {List<String>? saidas}) => MaterialApp(
          home: AuthGate(
            auth: auth,
            onSignedIn: (uid) async {},
            onSignedOut: () => saidas?.add('out'),
            home: const Text('Tela inicial'),
            aoContaExcluida: (uid) async {
              limpezas.add(uid);
              await auth.signOut();
            },
          ),
        );

    test('RN-025: texto exato do aviso (TEXTOS.md T-409) e sem jargão', () {
      expect(msgSessaoInvalida,
          'Por segurança, entre de novo na sua conta. Nada foi apagado: suas receitas voltam assim que você entrar.');
      final t = msgSessaoInvalida.toLowerCase();
      for (final jargao in ['sessão', 'token', 'expirou', 'neste celular']) {
        expect(t.contains(jargao), isFalse, reason: 'TEXTOS.md proíbe "$jargao"');
      }
      expect(msgSessaoInvalida, isNot(msgContaExcluidaFora));
    });

    testWidgets('RN-025/RN-010: com gravações pendentes, não abre o diálogo "Alterações ainda não enviadas" '
        'nem espera a fila; nada é apagado', (tester) async {
      final repo = _RepoComPendentes(FakeFirebaseFirestore());
      ReceitaRepository.conectar(repo);
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(find.text('Alterações ainda não enviadas'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(repo.esperas, 0, reason: 'sem sessão válida nada pode ser enviado; não espera a fila');
      expect(limpezas, isEmpty);
      expect(auth.chamadas.where((c) => c == 'signOut'), hasLength(1));
      expect(find.text(msgSessaoInvalida), findsOneWidget);
    });

    testWidgets('RN-025: o aviso é anunciado ao TalkBack (uma vez)', (tester) async {
      ouvirAnuncios(tester);
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(anuncios.where((a) => a.contains(msgSessaoInvalida)), hasLength(1));
      expect(anuncios.where((a) => a.contains(msgContaExcluidaFora)), isEmpty);
    });

    testWidgets('TEXTOS.md: o aviso some quando a pessoa digita o e-mail', (tester) async {
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(find.text(msgSessaoInvalida), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'a');
      await tester.pump();
      expect(find.text(msgSessaoInvalida), findsNothing);
      expect(avisoDoLogin.value, isNull);
    });

    testWidgets('TEXTOS.md: o aviso também some ao digitar a senha', (tester) async {
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth.emitir('u1');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(1), 'x');
      await tester.pump();
      expect(find.text(msgSessaoInvalida), findsNothing);
    });

    testWidgets('RN-025 + RN-010/RN-009: sessão inválida de A e login de OUTRA conta (B) pelo formulário: '
        'B abre a tela inicial, nada de A é limpo, aviso não volta', (tester) async {
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('A');
      await tester.pumpAndSettle();
      expect(find.text(msgSessaoInvalida), findsOneWidget);

      auth.sessaoFoiInvalidada = false;
      await tester.enterText(find.byType(TextFormField).at(0), 'b@exemplo.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'senha123');
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();
      expect(auth.chamadas, contains('signIn:b@exemplo.com:senha123'));
      auth.emitir('B');
      await tester.pumpAndSettle();
      expect(find.text('Tela inicial'), findsOneWidget);
      expect(limpezas, isEmpty, reason: 'sessão inválida não apaga A nem B');
      expect(avisoDoLogin.value, isNull);
      expect(auth.chamadas.where((c) => c == 'signOut'), hasLength(1));

      // B sai depois: o login abre sem o aviso antigo de A
      await auth.signOut();
      await tester.pumpAndSettle();
      expect(find.text(msgSessaoInvalida), findsNothing);
    });

    testWidgets('RN-025 (T-372): resposta "sessão inválida" de A chega com B já conectado → ignora', (tester) async {
      final resposta = Completer<bool>();
      final auth = FakeAuthService()
        ..sessaoFoiInvalidada = true
        ..respostaDaConta = ((uid) => uid == 'A' ? resposta.future : Future.value(false));
      final limpezas = <String>[];
      await tester.pumpWidget(app(auth, limpezas));
      await tester.pumpAndSettle();
      auth.emitir('A');
      await tester.pump();
      auth.sessaoFoiInvalidada = false; // B tem sessão boa
      auth.emitir('B');
      await tester.pumpAndSettle();
      auth.sessaoFoiInvalidada = true; // a resposta atrasada de A é "sessão inválida"
      resposta.complete(false);
      await tester.pumpAndSettle();
      expect(auth.chamadas, isNot(contains('signOut')));
      expect(find.text('Tela inicial'), findsOneWidget);
      expect(avisoDoLogin.value, isNull);
      expect(limpezas, isEmpty);
    });

    testWidgets('RN-025: voltar ao app várias vezes durante a conferência → sai uma vez só', (tester) async {
      final resposta = Completer<bool>();
      final auth = FakeAuthService(uidInicial: 'u1');
      await tester.pumpWidget(app(auth, []));
      await tester.pumpAndSettle();
      auth
        ..sessaoFoiInvalidada = true
        ..respostaDaConta = ((_) => resposta.future);
      for (var k = 0; k < 3; k++) {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
      }
      resposta.complete(false);
      await tester.pumpAndSettle();
      expect(auth.chamadas.where((c) => c == 'signOut'), hasLength(1));
      expect(find.text(msgSessaoInvalida), findsOneWidget);
    });

    testWidgets('RN-025: sessão inválida chama onSignedOut (desconecta o repositório) só pela saída normal',
        (tester) async {
      final saidas = <String>[];
      final auth = FakeAuthService()..sessaoFoiInvalidada = true;
      await tester.pumpWidget(app(auth, [], saidas: saidas));
      await tester.pumpAndSettle();
      final antes = saidas.length;
      auth.emitir('u1');
      await tester.pumpAndSettle();
      expect(saidas.length - antes, 1);
    });
  });

  // ---------------------------------------------------------------- T-387
  group('T-387 / RN-005 "mostra/abre": bordas', () {
    test('"mostra os ingredientes" sem passo segue a lista geral (não lista passo, não move)', () {
      final geral = _i(passo: 1).interpret('quais são os ingredientes?');
      final r = _i(passo: 1).interpret('mostra os ingredientes');
      expect(r.responseText, isNot(startsWith('O passo ')));
      expect(r.responseText, contains('açúcar'));
      expect(r.responseText, contains('fermento'));
      expect(r.responseText, geral.responseText);
      expect(r.stepIndex, anyOf(isNull, 1));
    });

    test('"abre os ingredientes" sem passo segue a lista geral', () {
      final r = _i(passo: 1).interpret('abre os ingredientes');
      expect(r.responseText, isNot(startsWith('O passo ')));
      expect(r.responseText, contains('farinha'));
    });

    for (final fala in ['abre o passo 2', 'abra o passo 2', 'mostra o passo 2', 'mostre a etapa 2']) {
      test('"$fala" (sem ingrediente) segue movendo ao passo 2', () {
        final r = _i(passo: 3).interpret(fala);
        expect(r.action, 'go_to_step');
        expect(r.stepIndex, 1);
        expect(r.responseText, isNot(_passo2));
      });
    }

    test('"vai para o passo 3 e mostra os ingredientes" → ordem de mover vence', () {
      final r = _i(passo: 0).interpret('vai para o passo 3 e mostra os ingredientes');
      expect(r.action, 'go_to_step');
      expect(r.stepIndex, 2);
    });

    test('"mostra os ingredientes do passo 9" → fora do intervalo, não move', () {
      final r = _i(passo: 0).interpret('mostra os ingredientes do passo 9');
      expect(r.responseText, startsWith('Essa receita tem só 4 passos.'));
      expect(r.stepIndex, anyOf(isNull, 0));
    });

    test('"MOSTRA OS INGREDIENTES DO PASSO 3!! 🍰" (caixa alta + emoji) lista sem mover', () {
      final r = _i(passo: 0).interpret('MOSTRA OS INGREDIENTES DO PASSO 3!! 🍰');
      expect(r.responseText, _passo3);
      expect(r.stepIndex, anyOf(isNull, 0));
    });
  });

  group('T-387 / RN-005 / BUG-L77 "ingredientes do próximo passo": bordas', () {
    test('cozinhando, todos os passos concluídos, no último passo → "não há próximo", não move', () {
      final r = _i(passo: 3, concluidos: [true, true, true, true]).interpret('quais os ingredientes do próximo passo?');
      expect(r.responseText, startsWith(_ultimo));
      expect(r.stepIndex, anyOf(isNull, 3));
    });

    test('fora do preparo, todos os passos concluídos → a fala do último passo (analista, BAIXO)', () {
      final r = _i(passo: 3, modo: RecipeAssistantModes.ingredientes, concluidos: [true, true, true, true])
          .interpret('quais os ingredientes do próximo passo?');
      expect(r.responseText, startsWith(_ultimo));
    });

    test('fora do preparo, passos 1 e 2 concluídos → passo atual (3), sem mover nem mudar o modo', () {
      final r = _i(passo: 2, modo: RecipeAssistantModes.ingredientes, concluidos: [true, true, false, false])
          .interpret('quais os ingredientes do próximo passo?');
      expect(r.responseText, _passo3);
      expect(r.stepIndex, anyOf(isNull, 2));
    });

    test('cozinhando no passo 3 → passo 4 sem ingrediente lê o texto do passo', () {
      final r = _i(passo: 2).interpret('o que vai no próximo passo?');
      expect(r.responseText, _passo4);
      expect(r.stepIndex, anyOf(isNull, 2));
    });

    test('receita com 1 passo, cozinhando → "não há próximo"', () {
      final r = _i(passo: 0, passos: const ['Misture tudo.']).interpret('quais os ingredientes do próximo passo?');
      expect(r.responseText, startsWith(_ultimo));
    });

    test('receita sem passos → "ainda não tem passos de preparo cadastrados"', () {
      final r = _i(passo: 0, passos: const []).interpret('quais os ingredientes do próximo passo?');
      expect(r.responseText, contains('ainda não tem passos de preparo cadastrados'));
    });

    for (final fala in [
      'quais os ingredientes do proximo passo',
      'QUAIS OS INGREDIENTES DO PRÓXIMO PASSO? 🍰',
      'o que entra no próximo passo?',
      'o que a próxima etapa leva?',
      'mostra os ingredientes do próximo passo',
      'ingredientes da etapa seguinte',
    ]) {
      test('"$fala" cozinhando no passo 1 → lista o passo 2, sem mover', () {
        final r = _i(passo: 0).interpret(fala);
        expect(r.responseText, _passo2);
        expect(r.stepIndex, anyOf(isNull, 0));
      });
    }

    // BUG-L81 (BAIXO, corrigido 2026-12-20): "o que <verbo> o próximo passo" lista sem mover
    for (final fala in ['o que leva a próxima etapa?', 'o que usa o próximo passo?', 'o que precisa a próxima etapa?']) {
      test('"$fala" cozinhando no passo 1 → não move (BUG-L81)', () {
        final r = _i(passo: 0).interpret(fala);
        expect(r.action, isNot('next_step'));
        expect(r.stepIndex, anyOf(isNull, 0));
      });
    }

    test('"vai para o próximo passo e mostra os ingredientes" → move (ordem de mover vence)', () {
      final r = _i(passo: 0).interpret('vai para o próximo passo e mostra os ingredientes');
      expect(r.action, anyOf('next_step', 'go_to_step'));
      expect(r.stepIndex, 1);
    });

    test('"qual o próximo passo?" (sem ingrediente) segue avançando (P16)', () {
      final r = _i(passo: 0).interpret('qual o próximo passo?');
      expect(r.action, 'next_step');
      expect(r.responseText, isNot(startsWith('O passo 2 usa')));
    });

    test('"qual o próximo ingrediente?" segue a P25 (não vira passo)', () {
      final r = _i(passo: 0, modo: RecipeAssistantModes.ingredientes).interpret('qual o próximo ingrediente?');
      expect(r.responseText, isNot(startsWith('O passo ')));
    });

    test('"ingredientes do próximo passo" pedido duas vezes: mesma resposta, não acumula (idempotente)', () {
      final i = _i(passo: 0);
      final a = i.interpret('quais os ingredientes do próximo passo?');
      final b = i.interpret('quais os ingredientes do próximo passo?');
      expect(a.responseText, _passo2);
      expect(b.responseText, _passo2);
    });
  });
}
