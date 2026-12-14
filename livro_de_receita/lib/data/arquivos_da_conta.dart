import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:livro_de_receita/data/receita_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// Arquivos do app no aparelho que pertencem à conta (P21: separados por conta).
// Ficam em <pasta do app>/contas/<uid>/; a exclusão da conta (RN-025) apaga a
// pasta inteira, então todo arquivo novo da conta deve passar por aqui.
const String arquivoRascunho = 'rascunho_receita.json'; // RN-017
const String arquivoUnidades = 'unidades_salvas.json'; // RN-013
const String arquivoProgresso = 'progresso_preparo.json'; // RN-023

// Nomes dos arquivos da conta, também procurados na raiz da pasta do app
// (versões antigas gravavam ali, sem separar por conta).
const List<String> arquivosLocaisDaConta = [arquivoRascunho, arquivoUnidades, arquivoProgresso];

class ArquivosDaConta {
  ArquivosDaConta._();

  // Trocável nos testes
  static Future<Directory> Function() pastaDoApp = getApplicationDocumentsDirectory;

  // O uid do Firebase só tem letras e números; qualquer outra coisa poderia
  // apontar para fora da pasta (ex.: "..")
  static bool _uidValido(String uid) => RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(uid);

  static Future<Directory> _pastaDaConta(String uid, [Future<Directory> Function()? pasta]) async {
    if (!_uidValido(uid)) throw ArgumentError('uid inválido');
    final base = await (pasta ?? pastaDoApp)();
    return Directory(p.join(base.path, 'contas', uid));
  }

  // Contas excluídas nesta execução: nada mais é gravado para elas (M-02)
  static final Set<String> _excluidas = {};

  @visibleForTesting
  static void reiniciarExcluidas() => _excluidas.clear();

  /// Arquivo [nome] da conta [uid] (padrão: a logada); null sem conta ou com a
  /// conta excluída (o chamador ignora, como faz com falha de disco: esses
  /// arquivos são best-effort).
  static Future<File?> arquivo(String nome, {String? uid}) async {
    // Conta logada = a do repositório de receitas (definido no login)
    uid ??= ReceitaRepository.uidConectado;
    if (uid == null || _excluidas.contains(uid)) return null;
    final pasta = await _pastaDaConta(uid);
    if (!await pasta.exists()) await pasta.create(recursive: true);
    return File(p.join(pasta.path, nome));
  }

  /// Pasta das fotos da conta logada (RN-025, T-285): a exclusão da conta
  /// apaga a pasta da conta inteira, então foto trocada na edição ou de um
  /// cadastro abandonado não fica no aparelho. Null sem conta ou com a conta
  /// excluída (o chamador usa a pasta comum, como as versões antigas).
  static Future<Directory?> pastaDeFotos({String? uid}) async {
    uid ??= ReceitaRepository.uidConectado;
    if (uid == null || _excluidas.contains(uid)) return null;
    final pasta = Directory(p.join((await _pastaDaConta(uid)).path, 'fotos'));
    if (!await pasta.exists()) await pasta.create(recursive: true);
    return pasta;
  }

  /// P21: arquivos da versão anterior (na raiz, sem conta) passam para a
  /// primeira conta que entrar depois da atualização (hoje há uma conta por
  /// aparelho). Arquivo que a conta já tem não é sobrescrito: o antigo some.
  static Future<void> adotarArquivosAntigos(String uid) async {
    try {
      final base = await pastaDoApp();
      for (final nome in arquivosLocaisDaConta) {
        final antigo = File(p.join(base.path, nome));
        if (!await antigo.exists()) continue;
        final pasta = await _pastaDaConta(uid);
        if (!await pasta.exists()) await pasta.create(recursive: true);
        final novo = File(p.join(pasta.path, nome));
        if (await novo.exists()) {
          await antigo.delete();
        } else {
          await antigo.rename(novo.path);
        }
      }
    } catch (e) {
      debugPrint('Arquivos antigos não adotados (${e.runtimeType})');
    }
  }

  /// RN-025: apaga os arquivos da conta [uid] (só dela; outras contas do
  /// aparelho não são tocadas) e os arquivos antigos sem conta.
  static Future<void> apagarDaConta(String uid, {Future<Directory> Function()? pastaDoApp}) async {
    _excluidas.add(uid);
    try {
      final pasta = await _pastaDaConta(uid, pastaDoApp);
      if (await pasta.exists()) await pasta.delete(recursive: true);
    } catch (e) {
      debugPrint('Arquivos da conta não apagados (${e.runtimeType})');
    }
    try {
      final base = await (pastaDoApp ?? ArquivosDaConta.pastaDoApp)();
      for (final nome in arquivosLocaisDaConta) {
        final antigo = File(p.join(base.path, nome));
        if (await antigo.exists()) await antigo.delete();
      }
    } catch (e) {
      debugPrint('Arquivos antigos não apagados (${e.runtimeType})');
    }
  }
}
