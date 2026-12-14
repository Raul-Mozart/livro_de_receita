import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:path_provider/path_provider.dart';

// Arquivos do app no aparelho que pertencem à conta (RN-025). O progresso do
// preparo (RN-023) entra aqui quando for implementado.
const List<String> arquivosLocaisDaConta = ['rascunho_receita.json', 'unidades_salvas.json'];

// RN-025 · Excluir conta, nesta ordem obrigatória:
// 1. confirmar a senha no servidor;
// 2. apagar todas as receitas na nuvem e esperar a confirmação;
// 3. excluir a conta (nunca antes das receitas: sem conta ninguém mais as apaga, RN-009);
// 4. apagar os dados do app no aparelho.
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

  Future<void> excluir(String senha) async {
    await auth.reauthenticate(senha);

    List<String> fotos;
    try {
      fotos = await repositorio.excluirTodasNoServidor();
    } on FirebaseException catch (e) {
      debugPrint('Exclusão de conta: falha ao apagar receitas (${e.code})');
      throw AuthFailure(e.code == 'unavailable' ? msgExclusaoSemInternet : msgExclusaoFalhou);
    } on TimeoutException {
      throw const AuthFailure(msgExclusaoSemInternet);
    } catch (e) {
      debugPrint('Exclusão de conta: falha ao apagar receitas (${e.runtimeType})');
      throw const AuthFailure(msgExclusaoFalhou);
    }

    await auth.deleteAccount();
    await _apagarDadosLocais(fotos);
  }

  // Best-effort: a conta já não existe; arquivo que sobrar não tem mais dono na nuvem
  Future<void> _apagarDadosLocais(List<String> fotos) async {
    for (final caminho in fotos) {
      await _apagar(File(caminho));
    }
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
