import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// Arquivos do app no aparelho que pertencem à conta (RN-025). O progresso do
// preparo (RN-023) entra aqui quando for implementado.
const List<String> arquivosLocaisDaConta = ['rascunho_receita.json', 'unidades_salvas.json'];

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

  // Best-effort: a conta já não existe; arquivo que sobrar não tem mais dono na nuvem
  Future<void> _apagarFotos(List<String> fotos) async {
    try {
      final base = p.canonicalize((await _pastaDoApp()).path);
      for (final caminho in fotos) {
        // S-05: o campo imagem vem da nuvem; só apaga o que está dentro da pasta do app
        if (p.isWithin(base, p.canonicalize(caminho))) await _apagar(File(caminho));
      }
    } catch (e) {
      debugPrint('Exclusão de conta: pasta do app indisponível (${e.runtimeType})');
    }
  }

  Future<void> _apagarDadosLocais(List<String> fotos) async {
    await _apagarFotos(fotos);
    try {
      final pasta = await _pastaDoApp();
      for (final nome in arquivosLocaisDaConta) {
        await _apagar(File('${pasta.path}/$nome'));
      }
    } catch (e) {
      debugPrint('Exclusão de conta: pasta do app indisponível (${e.runtimeType})');
    }
  }

  Future<void> _apagar(File arquivo) async {
    try {
      if (await arquivo.exists()) await arquivo.delete();
    } catch (e) {
      debugPrint('Exclusão de conta: arquivo não apagado (${e.runtimeType})');
    }
  }
}
