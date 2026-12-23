import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

// Falha de login/cadastro com mensagem pronta para o usuário
// Tipo da falha: a tela decide pelo tipo, nunca comparando o texto (exclusão de conta)
enum TipoFalha { senhaIncorreta, muitasTentativas, semInternet, falha, outro }

class AuthFailure implements Exception {
  final String message;
  final TipoFalha tipo;
  // RN-025: a falha aconteceu depois de a senha ser confirmada (algo pode já ter sido apagado)
  final bool aposSenha;
  const AuthFailure(this.message, {this.tipo = TipoFalha.outro, this.aposSenha = false});

  @override
  String toString() => message;
}

// Traduz o código de erro do Firebase Auth para uma mensagem em português
String mensagemErroAuth(String code) {
  switch (code) {
    case 'invalid-email':
      return 'E-mail inválido.';
    case 'user-disabled':
      return 'Esta conta foi desativada.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'E-mail ou senha incorretos.';
    case 'email-already-in-use':
      return 'Já existe uma conta com este e-mail. Use "Entrar".';
    case 'weak-password':
      return 'Senha fraca: use pelo menos 6 caracteres.';
    case 'too-many-requests':
      return 'Muitas tentativas. Aguarde alguns minutos e tente de novo.';
    case 'network-request-failed':
      return 'Sem conexão. Entrar na conta pela primeira vez precisa de internet.';
    case 'operation-not-allowed':
      return 'Login por e-mail não está ativado no projeto do Firebase.';
    default:
      return 'Não foi possível concluir. Tente de novo.';
  }
}

// RN-025: mensagens da exclusão de conta
const String msgExclusaoSemInternet = 'Excluir a conta precisa de internet. Conecte-se e tente de novo.';
const String msgExclusaoFalhou = 'Não foi possível concluir a exclusão. Tente de novo.';

// Confirmação de senha antes de excluir a conta: a mensagem fala só da senha
String mensagemErroReautenticacao(String code) {
  switch (code) {
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Senha incorreta.';
    case 'too-many-requests':
      return 'Muitas tentativas. Aguarde alguns minutos e tente de novo.';
    case 'network-request-failed':
      return msgExclusaoSemInternet;
    default:
      return msgExclusaoFalhou;
  }
}

AuthFailure falhaReautenticacao(String code) {
  final tipo = switch (code) {
    'wrong-password' || 'invalid-credential' || 'INVALID_LOGIN_CREDENTIALS' => TipoFalha.senhaIncorreta,
    'too-many-requests' => TipoFalha.muitasTentativas,
    'network-request-failed' => TipoFalha.semInternet,
    _ => TipoFalha.falha,
  };
  return AuthFailure(mensagemErroReautenticacao(code), tipo: tipo);
}

const AuthFailure falhaSemInternet = AuthFailure(msgExclusaoSemInternet, tipo: TipoFalha.semInternet);
const AuthFailure falhaExclusao = AuthFailure(msgExclusaoFalhou, tipo: TipoFalha.falha);

// Login do app (o Firebase fica atrás desta interface para os testes de tela)
abstract class AuthService {
  // UID do usuário conectado; null quando ninguém está conectado
  Stream<String?> uidChanges();

  String? get currentEmail;

  Future<void> signIn(String email, String password);

  Future<void> register(String email, String password);

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();

  // Confirma a senha da conta conectada no servidor (RN-025, antes de excluir)
  Future<void> reauthenticate(String password);

  // Exclui a conta conectada; só depois de apagar as receitas (RN-025)
  Future<void> deleteAccount();

  // RN-025 / P24: excluida só quando o servidor responde que a conta conectada não existe
  // mais (excluída em outro aparelho ou por pedido de e-mail). T-409 (Q-P24-01, DONO
  // 2026-12-20, opção b): sessaoInvalida quando o servidor recusa o token da sessão.
  // Sem internet, tempo esgotado ou qualquer outra falha: ativa (nada muda).
  // SEC-P24-03: ativa se a conta conectada não for a do uid informado.
  Future<EstadoDaConta> verificarConta(String uid);
}

enum EstadoDaConta { ativa, excluida, sessaoInvalida }

// T-409: códigos do Firebase para token recusado; no Android o refresh token inválido
// chega como "unknown" com o motivo só na mensagem
bool tokenDaSessaoInvalido(String code, String? message) =>
    code == 'user-token-expired' ||
    code == 'invalid-user-token' ||
    (code == 'unknown' && RegExp('INVALID_REFRESH_TOKEN|TOKEN_EXPIRED').hasMatch(message ?? ''));

class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth, {this.timeout = const Duration(seconds: 20)});

  final FirebaseAuth _auth;
  final Duration timeout;

  @override
  Stream<String?> uidChanges() => _auth.authStateChanges().map((user) => user?.uid);

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  Future<void> signIn(String email, String password) => _run(
    () => _auth.signInWithEmailAndPassword(email: email.trim(), password: password),
  );

  @override
  Future<void> register(String email, String password) => _run(
    () => _auth.createUserWithEmailAndPassword(email: email.trim(), password: password),
  );

  @override
  Future<void> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> reauthenticate(String password) {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) throw falhaExclusao;
    return _run(
      () => user.reauthenticateWithCredential(EmailAuthProvider.credential(email: email, password: password)),
      falha: falhaReautenticacao,
      falhaTimeout: falhaSemInternet,
    );
  }

  @override
  Future<void> deleteAccount() {
    final user = _auth.currentUser;
    if (user == null) throw falhaExclusao;
    return _run(
      user.delete,
      falha: (code) => code == 'network-request-failed' ? falhaSemInternet : falhaExclusao,
      falhaTimeout: falhaExclusao,
    );
  }

  @override
  Future<EstadoDaConta> verificarConta(String uid) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) return EstadoDaConta.ativa;
    try {
      await user.reload().timeout(timeout);
      return EstadoDaConta.ativa;
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth: verificação da conta (${e.code})');
      if (e.code == 'user-not-found') return EstadoDaConta.excluida;
      if (tokenDaSessaoInvalido(e.code, e.message)) {
        // SEC-LB-08: diz qual sinal casou, sem a mensagem
        debugPrint('Firebase Auth: sessão recusada (${e.code}, sinal=${e.code == 'unknown' ? 'mensagem' : 'codigo'})');
        return EstadoDaConta.sessaoInvalida;
      }
      return EstadoDaConta.ativa;
    } on TimeoutException {
      return EstadoDaConta.ativa;
    } catch (e) {
      debugPrint('Firebase Auth: verificação da conta (${e.runtimeType})');
      return EstadoDaConta.ativa;
    }
  }

  Future<void> _run(
    Future<Object?> Function() action, {
    AuthFailure Function(String code)? falha,
    AuthFailure falhaTimeout = const AuthFailure('O servidor não respondeu. Confira a internet e tente de novo.'),
  }) async {
    try {
      await action().timeout(timeout);
    } on FirebaseAuthException catch (e) {
      // Só o código no log (a mensagem do Firebase pode conter o e-mail)
      debugPrint('Firebase Auth: falha (${e.code})');
      throw falha != null ? falha(e.code) : AuthFailure(mensagemErroAuth(e.code));
    } on TimeoutException {
      throw falhaTimeout;
    }
  }
}
