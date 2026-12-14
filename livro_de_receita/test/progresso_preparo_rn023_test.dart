// RN-023 (P12, P22) progresso do preparo no aparelho e P21 arquivos por conta.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/progresso_preparo.dart';
import 'package:livro_de_receita/data/receita_repository.dart';

import 'fakes.dart';

void main() {
  late Directory docs;
  const ing = ['3 un de cenoura', '1,5 xícara de açúcar'];
  const pas = ['Bater a cenoura', 'Assar por 40 minutos', 'Desenformar'];

  ProgressoPreparo progresso({
    List<bool> ingredientes = const [true, false],
    List<bool> passos = const [true, false, false],
    int passoAtual = 1,
    String modo = 'passos',
  }) =>
      ProgressoPreparo(ingredientes: ingredientes, passos: passos, passoAtual: passoAtual, modo: modo);

  File arquivoDe(String uid, String nome) => File('${docs.path}/contas/$uid/$nome');

  setUp(() {
    docs = Directory.systemTemp.createTempSync('rn023_');
    ArquivosDaConta.pastaDoApp = () async => docs;
    ProgressoPreparoStore.reiniciarFila();
    ArquivosDaConta.reiniciarExcluidas();
    ReceitaRepository.conectar(RepositorioDeTeste(uid: 'u1'));
  });

  tearDown(() {
    ReceitaRepository.desconectar();
    if (docs.existsSync()) docs.deleteSync(recursive: true);
  });

  group('ProgressoPreparoStore (RN-023, P22)', () {
    test('guarda e devolve os quatro campos', () async {
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      final lido = await ProgressoPreparoStore.carregar('r1', ing, pas);
      expect(lido.editada, isFalse);
      expect(lido.progresso!.ingredientes, [true, false]);
      expect(lido.progresso!.passos, [true, false, false]);
      expect(lido.progresso!.passoAtual, 1);
      expect(lido.progresso!.modo, 'passos');
    });

    test('fica na pasta da conta logada (P21)', () async {
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      expect(arquivoDe('u1', arquivoProgresso).existsSync(), isTrue);
      expect(File('${docs.path}/$arquivoProgresso').existsSync(), isFalse);
    });

    test('outra conta no mesmo aparelho não vê o progresso (P21)', () async {
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      ReceitaRepository.conectar(RepositorioDeTeste(uid: 'u2'));
      final lido = await ProgressoPreparoStore.carregar('r1', ing, pas);
      expect(lido.progresso, isNull);
      expect(lido.editada, isFalse);
    });

    test('receita concluída (todos os passos) apaga o registro', () async {
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso(passos: [true, true, true], passoAtual: 2));
      final lido = await ProgressoPreparoStore.carregar('r1', ing, pas);
      expect(lido.progresso, isNull);
      expect(lido.editada, isFalse);
    });

    test('nada marcado, modo ingredientes e passo 1 não grava arquivo', () async {
      await ProgressoPreparoStore.guardar(
        'r1',
        ing,
        pas,
        progresso(ingredientes: [false, false], passos: [false, false, false], passoAtual: 0, modo: 'ingredientes'),
      );
      expect(arquivoDe('u1', arquivoProgresso).existsSync(), isFalse);
    });

    test('modo passos sem marcação é guardado (pessoa pediu os passos)', () async {
      final p = progresso(ingredientes: [false, false], passos: [false, false, false], passoAtual: 0);
      await ProgressoPreparoStore.guardar('r1', ing, pas, p);
      final lido = await ProgressoPreparoStore.carregar('r1', ing, pas);
      expect(lido.progresso!.modo, 'passos');
    });

    test('texto de um passo mudou: descarta e avisa que foi editada (P22)', () async {
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      final lido = await ProgressoPreparoStore.carregar('r1', ing, ['Bater a cenoura', 'Assar por 45 minutos', 'Desenformar']);
      expect(lido.progresso, isNull);
      expect(lido.editada, isTrue);
      // Descartado: abrir de novo com a lista antiga também começa do zero
      final deNovo = await ProgressoPreparoStore.carregar('r1', ing, pas);
      expect(deNovo.progresso, isNull);
      expect(deNovo.editada, isFalse);
    });

    test('ingrediente reordenado ou com quantidade diferente descarta (P22)', () async {
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      expect((await ProgressoPreparoStore.carregar('r1', ing.reversed.toList(), pas)).editada, isTrue);
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      expect((await ProgressoPreparoStore.carregar('r1', ['4 un de cenoura', ing[1]], pas)).editada, isTrue);
    });

    test('apagar remove só aquela receita', () async {
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      await ProgressoPreparoStore.guardar('r2', ing, pas, progresso());
      await ProgressoPreparoStore.apagar('r1');
      expect((await ProgressoPreparoStore.carregar('r1', ing, pas)).progresso, isNull);
      expect((await ProgressoPreparoStore.carregar('r2', ing, pas)).progresso, isNotNull);
    });

    test('arquivo corrompido não quebra: abre do zero', () async {
      arquivoDe('u1', arquivoProgresso)
        ..createSync(recursive: true)
        ..writeAsStringSync('{"r1": {"impressao":');
      final lido = await ProgressoPreparoStore.carregar('r1', ing, pas);
      expect(lido.progresso, isNull);
      // E continua gravando depois (o arquivo inválido é substituído)
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      expect((await ProgressoPreparoStore.carregar('r1', ing, pas)).progresso, isNotNull);
    });

    test('registro com tamanho ou passo atual fora da lista é descartado', () async {
      final impressao = ProgressoPreparoStore.impressao(ing, pas);
      arquivoDe('u1', arquivoProgresso)
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode({
          'r1': {'impressao': impressao, 'ingredientes': [true], 'passos': [true, false, false], 'passoAtual': 0, 'modo': 'passos'},
          'r2': {'impressao': impressao, 'ingredientes': [true, false], 'passos': [true, false, false], 'passoAtual': 7, 'modo': 'passos'},
          'r3': {'impressao': impressao, 'ingredientes': [true, false], 'passos': [true, false, false], 'passoAtual': 0, 'modo': 'x'},
        }));
      for (final id in ['r1', 'r2', 'r3']) {
        expect((await ProgressoPreparoStore.carregar(id, ing, pas)).progresso, isNull, reason: id);
      }
    });

    test('sem conta logada: não grava nem quebra', () async {
      ReceitaRepository.desconectar();
      await ProgressoPreparoStore.guardar('r1', ing, pas, progresso());
      expect((await ProgressoPreparoStore.carregar('r1', ing, pas)).progresso, isNull);
      expect(Directory('${docs.path}/contas').existsSync(), isFalse);
    });

    test('gravações seguidas sem await terminam na ordem (fila)', () async {
      for (var i = 0; i < 3; i++) {
        ProgressoPreparoStore.guardar('r1', ing, pas, progresso(passoAtual: i));
      }
      await ProgressoPreparoStore.apagar('r9');
      expect((await ProgressoPreparoStore.carregar('r1', ing, pas)).progresso!.passoAtual, 2);
    });
  });

  group('ArquivosDaConta (P21)', () {
    test('adota os arquivos antigos da raiz para a conta que entrou', () async {
      File('${docs.path}/$arquivoRascunho').writeAsStringSync('{"nome":"Pudim"}');
      File('${docs.path}/$arquivoUnidades').writeAsStringSync('["pitada"]');
      await ArquivosDaConta.adotarArquivosAntigos('u1');
      expect(File('${docs.path}/$arquivoRascunho').existsSync(), isFalse);
      expect(arquivoDe('u1', arquivoRascunho).readAsStringSync(), '{"nome":"Pudim"}');
      expect(arquivoDe('u1', arquivoUnidades).readAsStringSync(), '["pitada"]');
    });

    test('arquivo que a conta já tem não é sobrescrito pelo antigo', () async {
      arquivoDe('u1', arquivoRascunho)
        ..createSync(recursive: true)
        ..writeAsStringSync('novo');
      File('${docs.path}/$arquivoRascunho').writeAsStringSync('antigo');
      await ArquivosDaConta.adotarArquivosAntigos('u1');
      expect(arquivoDe('u1', arquivoRascunho).readAsStringSync(), 'novo');
      expect(File('${docs.path}/$arquivoRascunho').existsSync(), isFalse);
    });

    test('apagarDaConta apaga só a pasta da conta e os arquivos antigos', () async {
      for (final uid in ['u1', 'u2']) {
        arquivoDe(uid, arquivoProgresso)
          ..createSync(recursive: true)
          ..writeAsStringSync('{}');
      }
      File('${docs.path}/$arquivoUnidades').writeAsStringSync('[]');
      final foto = File('${docs.path}/foto.jpg')..writeAsStringSync('x');
      await ArquivosDaConta.apagarDaConta('u1');
      expect(Directory('${docs.path}/contas/u1').existsSync(), isFalse);
      expect(arquivoDe('u2', arquivoProgresso).existsSync(), isTrue);
      expect(File('${docs.path}/$arquivoUnidades').existsSync(), isFalse);
      expect(foto.existsSync(), isTrue);
    });

    test('M-02: conta excluída não volta a ganhar pasta com gravação depois', () async {
      final pendente = ProgressoPreparoStore.guardar('r1', ['a'], ['p'], const ProgressoPreparo(ingredientes: [true], passos: [false], passoAtual: 0, modo: 'ingredientes'));
      await ProgressoPreparoStore.esvaziarFila();
      await pendente;
      await ArquivosDaConta.apagarDaConta('u1');
      await ProgressoPreparoStore.guardar('r2', ['a'], ['p'], const ProgressoPreparo(ingredientes: [true], passos: [false], passoAtual: 0, modo: 'ingredientes'), uid: 'u1');
      expect(Directory('${docs.path}/contas/u1').existsSync(), isFalse);
    });

    test('uid com ".." ou barra não sai da pasta do app', () async {
      final fora = Directory('${docs.path}/fora')..createSync();
      File('${fora.path}/x.txt').writeAsStringSync('x');
      await ArquivosDaConta.apagarDaConta('../fora');
      await ArquivosDaConta.apagarDaConta('..');
      expect(File('${fora.path}/x.txt').existsSync(), isTrue);
      ReceitaRepository.conectar(RepositorioDeTeste(uid: '../fora'));
      expect(await ArquivosDaConta.arquivo(arquivoProgresso).catchError((_) => null), isNull);
    });
  });
}
