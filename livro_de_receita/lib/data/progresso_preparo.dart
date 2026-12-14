import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:livro_de_receita/data/arquivos_da_conta.dart';
import 'package:livro_de_receita/data/receita_repository.dart';

// RN-023 · Progresso do preparo, guardado no aparelho por conta (P21) e por
// receita: marcações de ingredientes e de passos, passo atual e modo (P22).
class ProgressoPreparo {
  const ProgressoPreparo({
    required this.ingredientes,
    required this.passos,
    required this.passoAtual,
    required this.modo,
  });

  final List<bool> ingredientes;
  final List<bool> passos;
  final int passoAtual;
  final String modo; // 'ingredientes' ou 'passos'

  bool get vazio => !ingredientes.contains(true) && !passos.contains(true) && passoAtual == 0 && modo == 'ingredientes';

  // Receita concluída: todos os passos marcados (RN-023 item 1)
  bool get concluido => passos.isNotEmpty && !passos.contains(false);
}

class ProgressoPreparoStore {
  ProgressoPreparoStore._();

  // Gravações em fila: duas marcações seguidas não podem se atropelar no arquivo
  static Future<void> _fila = Future.value();

  // Cada teste roda num relógio falso próprio: a fila de um não pode prender o outro
  @visibleForTesting
  static void reiniciarFila() => _fila = Future.value();

  /// Espera as gravações pendentes (a exclusão da conta apaga depois delas, M-02).
  static Future<void> esvaziarFila() => _fila;

  // A conta é fixada no pedido, não quando a fila chega nele: trocar de conta
  // no meio não leva o progresso de uma para a outra (BUG-L33, M-01)
  static String? _dono(String? uid) => uid ?? ReceitaRepository.uidConectado;

  /// "Impressão" das listas como aparecem na tela (nome, quantidade e unidade
  /// dos ingredientes; texto dos passos, na ordem). Mudou → o progresso não
  /// vale mais (P22). FNV-1a de 32 bits: basta para notar uma edição.
  @visibleForTesting
  static String impressao(List<String> ingredientes, List<String> passos) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(jsonEncode([ingredientes, passos]))) {
      hash = ((hash ^ byte) * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  static Future<Map<String, dynamic>> _ler(String? uid) async {
    if (uid == null) return {};
    final arquivo = await ArquivosDaConta.arquivo(arquivoProgresso, uid: uid);
    if (arquivo == null) return {};
    // Sobra de uma gravação cortada (app fechado entre gravar e trocar)
    final temporario = File('${arquivo.path}.tmp');
    if (await temporario.exists()) await temporario.delete();
    if (!await arquivo.exists()) return {};
    try {
      final dados = jsonDecode(await arquivo.readAsString());
      return dados is Map<String, dynamic> ? dados : {};
    } on FormatException {
      // Arquivo corrompido (ex.: gravação cortada): começa de novo, senão nada
      // mais seria guardado
      debugPrint('Progresso do preparo: arquivo inválido, recomeçando');
      return {};
    }
  }

  static Future<void> _gravar(String? uid, Map<String, dynamic> dados) async {
    if (uid == null) return;
    final arquivo = await ArquivosDaConta.arquivo(arquivoProgresso, uid: uid);
    if (arquivo == null) return;
    if (dados.isEmpty) {
      if (await arquivo.exists()) await arquivo.delete();
      return;
    }
    // Grava ao lado e troca: o app fechado no meio não deixa o arquivo cortado
    final temporario = File('${arquivo.path}.tmp');
    await temporario.writeAsString(jsonEncode(dados), flush: true);
    await temporario.rename(arquivo.path);
  }

  static Future<void> _naFila(String acao, Future<void> Function() tarefa) {
    final proxima = _fila.then((_) => tarefa()).catchError((Object e) {
      // Falha de disco não trava a tela: o preparo só não é lembrado
      debugPrint('Progresso do preparo: falha ao $acao (${e.runtimeType})');
    });
    _fila = proxima;
    return proxima;
  }

  /// Progresso guardado da receita (null se não há ou se o registro está
  /// inválido). [editada] = havia progresso, mas a receita mudou desde então:
  /// o registro é descartado e a receita abre do zero (P22).
  static Future<({ProgressoPreparo? progresso, bool editada})> carregar(
    String recipeId,
    List<String> ingredientes,
    List<String> passos, {
    String? uid,
  }) async {
    final dono = _dono(uid);
    ProgressoPreparo? progresso;
    var editada = false;
    await _naFila('ler', () async {
      final dados = await _ler(dono);
      final registro = dados[recipeId];
      if (registro == null) return;
      progresso = _valido(registro, ingredientes, passos);
      if (progresso == null) {
        editada = registro is Map && registro['impressao'] != impressao(ingredientes, passos);
        dados.remove(recipeId);
        await _gravar(dono, dados);
      }
    });
    return (progresso: progresso, editada: editada);
  }

  static ProgressoPreparo? _valido(Object? registro, List<String> ingredientes, List<String> passos) {
    if (registro is! Map) return null;
    if (registro['impressao'] != impressao(ingredientes, passos)) return null;
    final ing = registro['ingredientes'];
    final pas = registro['passos'];
    final atual = registro['passoAtual'];
    final modo = registro['modo'];
    if (ing is! List || ing.length != ingredientes.length || ing.any((v) => v is! bool)) return null;
    if (pas is! List || pas.length != passos.length || pas.any((v) => v is! bool)) return null;
    if (atual is! int || atual < 0 || (passos.isEmpty ? atual != 0 : atual >= passos.length)) return null;
    if (modo != 'ingredientes' && modo != 'passos') return null;
    final progresso = ProgressoPreparo(
      ingredientes: List<bool>.from(ing),
      passos: List<bool>.from(pas),
      passoAtual: atual,
      modo: modo as String,
    );
    return progresso.concluido ? null : progresso;
  }

  /// Guarda o progresso; receita concluída ou sem nada marcado apaga o
  /// registro (na próxima abertura, começa do zero).
  static Future<void> guardar(
    String recipeId,
    List<String> ingredientes,
    List<String> passos,
    ProgressoPreparo progresso, {
    String? uid,
  }) {
    final dono = _dono(uid);
    return _naFila('guardar', () async {
      final dados = await _ler(dono);
      if (progresso.concluido || progresso.vazio) {
        if (dados.remove(recipeId) == null) return;
      } else {
        dados[recipeId] = {
          'impressao': impressao(ingredientes, passos),
          'ingredientes': progresso.ingredientes,
          'passos': progresso.passos,
          'passoAtual': progresso.passoAtual,
          'modo': progresso.modo,
        };
      }
      await _gravar(dono, dados);
    });
  }

  /// Apaga o progresso da receita ("Recomeçar" ou receita excluída, RN-019).
  static Future<void> apagar(String recipeId, {String? uid}) {
    final dono = _dono(uid);
    return _naFila('apagar', () async {
      final dados = await _ler(dono);
      if (dados.remove(recipeId) == null) return;
      await _gravar(dono, dados);
    });
  }
}
