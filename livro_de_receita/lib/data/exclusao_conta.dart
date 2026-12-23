import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/progresso_preparo.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// RN-025 · Excluir conta, nesta ordem obrigatória:
// 1. confirmar a senha no servidor;
// 2. apagar todas as receitas na nuvem e esperar a confirmação;
// 3. excluir a conta (nunca antes das receitas: sem conta ninguém mais as apaga, RN-009);
// 4. apagar os dados do app no aparelho (feito logo depois do passo 2, antes do 3:
//    as receitas já saíram da nuvem, e assim a limpeza não depende da resposta do
//    pedido de exclusão da conta, que pode estourar o tempo · S-03).
// Falha em qualquer passo lança AuthFailure com a mensagem para a pessoa; os
// passos seguintes não rodam e uma nova tentativa termina o processo.
class ExclusaoDeConta {
  ExclusaoDeConta({
    required this.auth,
    required this.repositorio,
    Future<Directory> Function()? pastaDoApp,
  }) : _pastaDoApp = pastaDoApp ?? getApplicationDocumentsDirectory;

  final AuthService auth;
  final ReceitaRepository repositorio;
  final Future<Directory> Function() _pastaDoApp;

  // Uma tentativa anterior já pediu a exclusão da conta (passo 3), com receitas e
  // aparelho já limpos: se a conta sumiu (o pedido terminou no servidor depois do
  // tempo limite), a nova tentativa só conclui.
  bool _pediuExclusaoDaConta = false;

  bool get _contaSumiu => _pediuExclusaoDaConta && auth.currentEmail == null;

  Future<void> excluir(String senha) async {
    if (_contaSumiu) return;

    await auth.reauthenticate(senha);

    List<String> fotos;
    try {
      fotos = await repositorio.excluirTodasNoServidor();
    } on ExclusaoIncompleta catch (e) {
      final causa = e.causa;
      debugPrint('Exclusão de conta: exclusão incompleta (${causa is FirebaseException ? causa.code : causa.runtimeType})');
      await _apagarFotos(e.fotos);
      throw const AuthFailure(msgExclusaoFalhou, tipo: TipoFalha.falha, aposSenha: true);
    } on FirebaseException catch (e) {
      debugPrint('Exclusão de conta: falha ao apagar receitas (${e.code})');
      throw AuthFailure(
        e.code == 'unavailable' ? msgExclusaoSemInternet : msgExclusaoFalhou,
        tipo: e.code == 'unavailable' ? TipoFalha.semInternet : TipoFalha.falha,
        aposSenha: true,
      );
    } on TimeoutException {
      throw const AuthFailure(msgExclusaoSemInternet, tipo: TipoFalha.semInternet, aposSenha: true);
    } catch (e) {
      debugPrint('Exclusão de conta: falha ao apagar receitas (${e.runtimeType})');
      throw const AuthFailure(msgExclusaoFalhou, tipo: TipoFalha.falha, aposSenha: true);
    }

    await _apagarDadosLocais(fotos);

    _pediuExclusaoDaConta = true;
    try {
      await auth.deleteAccount();
    } on AuthFailure catch (e) {
      if (!_contaSumiu) throw AuthFailure(e.message, tipo: e.tipo, aposSenha: true);
    }
  }

  Future<void> _apagarFotos(List<String> fotos) =>
      apagarFotosDaConta(fotos, uid: repositorio.uid, pastaDoApp: _pastaDoApp);

  Future<void> _apagarDadosLocais(List<String> fotos) async {
    ArquivosDaConta.marcarExcluida(repositorio.uid);
    await _apagarFotos(fotos);
    // P21: só os arquivos desta conta; os de outras contas do aparelho ficam
    // M-02: gravação de progresso pendente termina antes, senão recriaria a pasta
    await ProgressoPreparoStore.esvaziarFila();
    await ArquivosDaConta.apagarDaConta(repositorio.uid, pastaDoApp: _pastaDoApp);
  }
}

// Best-effort: a conta já não existe; arquivo que sobrar não tem mais dono na nuvem.
// S-05 / SEC-T285-01: o campo imagem vem da nuvem; só apaga na pasta comum de fotos
// antigas ou na pasta desta conta, nunca na de outra conta.
Future<void> apagarFotosDaConta(
  List<String> fotos, {
  required String uid,
  required Future<Directory> Function() pastaDoApp,
}) async {
  // SEC-T389-03: uid vazio ou com ".." faria a pasta permitida ser "contas/" inteira
  if (!ArquivosDaConta.uidValido(uid)) return;
  try {
    final app = (await pastaDoApp()).path;
    final permitidas = [
      p.canonicalize(p.join(app, 'receitas_images')),
      p.canonicalize(p.join(app, 'contas', uid)),
    ];
    for (final caminho in fotos) {
      final alvo = p.canonicalize(caminho);
      if (permitidas.any((base) => p.isWithin(base, alvo))) await _apagarArquivo(File(caminho));
    }
  } catch (e) {
    debugPrint('Exclusão de conta: pasta do app indisponível (${e.runtimeType})');
  }
}

Future<void> _apagarArquivo(File arquivo) async {
  try {
    if (await arquivo.exists()) await arquivo.delete();
  } catch (e) {
    debugPrint('Exclusão de conta: arquivo não apagado (${e.runtimeType})');
  }
}

// RN-025 / P24 · Conta excluída em outro aparelho (ou por pedido de e-mail): quando o
// servidor diz que a conta não existe mais, o app sai dela e apaga o que é dela no
// aparelho: fotos das receitas, pasta da conta (rascunho, unidades, progresso) e o
// banco local das receitas (com as alterações não enviadas). Outras contas do
// aparelho mantêm os seus arquivos (P21).
class LimpezaDeContaExcluida {
  LimpezaDeContaExcluida({
    required this.auth,
    required this.repositorio,
    required this.apagarBancoLocal,
    Future<Directory> Function()? pastaDoApp,
  }) : _pastaDoApp = pastaDoApp ?? getApplicationDocumentsDirectory;

  final AuthService auth;
  // Repositório da conta excluída (só para ler o banco local e saber o uid)
  final ReceitaRepository repositorio;
  final Future<void> Function() apagarBancoLocal;
  final Future<Directory> Function() _pastaDoApp;

  Future<void> limpar() async {
    final uid = repositorio.uid;
    // Antes de apagar o banco: as fotos citadas pelas receitas desta conta
    final fotos = await repositorio.fotosNoAparelho();
    ArquivosDaConta.marcarExcluida(uid);
    // Sair primeiro: as telas da conta fecham e param de gravar
    try {
      await auth.signOut();
    } catch (e) {
      debugPrint('Conta excluída: falha ao sair (${e.runtimeType})');
    }
    await ProgressoPreparoStore.esvaziarFila();
    await apagarFotosDaConta(fotos, uid: uid, pastaDoApp: _pastaDoApp);
    await ArquivosDaConta.apagarDaConta(uid, pastaDoApp: _pastaDoApp);
    try {
      await apagarBancoLocal();
    } catch (e) {
      debugPrint('Conta excluída: banco local não apagado (${e.runtimeType})');
    }
  }
}

// T-389 (DONO 2026-12-22) · A conta excluída já não está conectada e outra entrou no
// aparelho: apaga só o que é da excluída (pasta da conta, com as fotos novas, e as fotos
// antigas citadas pelas receitas dela no banco local). Não sai da conta conectada, não
// apaga o banco local nem os arquivos antigos da raiz, que podem ser da outra conta.
Future<void> limparPastaDeContaExcluida(
  ReceitaRepository repositorio, {
  ReceitaRepository? contaConectada,
  Future<Directory> Function()? pastaDoApp,
}) async {
  final pasta = pastaDoApp ?? getApplicationDocumentsDirectory;
  ArquivosDaConta.marcarExcluida(repositorio.uid);
  // Só o banco local (sem servidor); falhou → lista vazia e segue (BUG-L85: a pasta sai mesmo assim)
  final fotos = await _fotosOuNada(repositorio);
  // SEC-T389-01: a pasta comum de fotos antigas não é separada por conta; foto que a
  // conta conectada também cita fica
  final conectada = contaConectada ?? ReceitaRepository.conectado;
  final emUso = conectada == null ? const <String>{} : (await _fotosOuNada(conectada)).map(p.canonicalize).toSet();
  // Espera o progresso já na fila (gravação de A em andamento não recria a pasta)
  await ProgressoPreparoStore.esvaziarFila();
  await apagarFotosDaConta(
    [for (final foto in fotos) if (!emUso.contains(p.canonicalize(foto))) foto],
    uid: repositorio.uid,
    pastaDoApp: pasta,
  );
  await ArquivosDaConta.apagarPastaDaConta(repositorio.uid, pastaDoApp: pasta);
}

Future<List<String>> _fotosOuNada(ReceitaRepository repositorio) async {
  try {
    return await repositorio.fotosNoAparelho();
  } catch (e) {
    debugPrint('Conta excluída: fotos do banco local não lidas (${e.runtimeType})');
    return const [];
  }
}
