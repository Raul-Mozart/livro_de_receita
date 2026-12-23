import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/pages/login_page.dart';

// Aviso fixo mostrado no login até a pessoa começar a digitar (ex.: "Sua conta foi
// excluída.", RN-025). Fica fora do AuthGate porque a conta some antes de a tela
// de exclusão terminar.
final ValueNotifier<String?> avisoDoLogin = ValueNotifier<String?>(null);

// P24: conta excluída fora deste aparelho (outro aparelho ou pedido por e-mail).
// Não cita o aparelho: o pedido pode ter vindo por e-mail (designer, TEXTOS.md).
const String msgContaExcluidaFora =
    'Esta conta foi excluída. As receitas guardadas neste celular também foram apagadas.';

// T-409: sessão recusada pelo servidor; nada foi apagado (designer, TEXTOS.md)
const String msgSessaoInvalida =
    'Por segurança, entre de novo na sua conta. Nada foi apagado: suas receitas voltam assim que você entrar.';

// Mostra a tela de login sem usuário conectado e a tela inicial com usuário conectado.
// A sessão fica salva no aparelho: depois do 1º login o app abre direto, mesmo sem internet.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.auth,
    required this.onSignedIn,
    required this.onSignedOut,
    required this.home,
    this.aoContaExcluida,
    this.aoContaExcluidaComOutraConectada,
  });

  final AuthService auth;
  // Prepara os dados do usuário (repositório, migração) antes de mostrar a tela inicial
  final Future<void> Function(String uid) onSignedIn;
  final VoidCallback onSignedOut;
  final Widget home;
  // RN-025 / P24: limpa o aparelho quando a conta conectada foi excluída em outro lugar
  final Future<void> Function(String uid)? aoContaExcluida;
  // T-389: a conta excluída já não é a conectada (outra entrou): apaga só a pasta dela
  final Future<void> Function(String uid)? aoContaExcluidaComOutraConectada;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  StreamSubscription<String?>? _subscription;
  bool _aguardandoSessao = true;
  String? _uid;
  bool _pronto = false;
  // SEC-P24-03: uid em verificação (a de outra conta não é ignorada)
  String? _verificandoConta;
  // SEC-P24-01: enquanto limpa, nada de login novo (o banco local ainda vai ser apagado)
  bool _limpando = false;
  // Preparo da conta em andamento (adoção de arquivos antigos): a limpeza espera por ele,
  // senão arquivos adotados depois cairiam na pasta da conta excluída (analista, risco 2)
  Future<void>? _conectando;
  // T-409: conta os logins para ignorar a resposta de uma conferência anterior a um login novo
  int _logins = 0;
  // T-409: e-mail preenchido no login depois da sessão recusada (só em memória)
  String? _emailDoLogin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription = widget.auth.uidChanges().listen(_aoMudarUsuario);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }

  // P24: ao voltar para o app, confere de novo (a conta pode ter sido excluída enquanto isso)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _verificarConta(_uid);
  }

  // P24: com internet, pergunta ao servidor se a conta ainda existe. Excluída → aviso no
  // login e limpeza do aparelho. Sem internet nada muda (a cópia fica até a próxima conexão).
  Future<void> _verificarConta(String? uid) async {
    final limpar = widget.aoContaExcluida;
    if (uid == null || limpar == null || _verificandoConta == uid) return;
    _verificandoConta = uid;
    final loginNoInicio = _logins;
    try {
      final estado = await widget.auth.verificarConta(uid);
      if (estado == EstadoDaConta.ativa) return;
      // T-372: outra conta entrou enquanto o servidor respondia. Limpar agora desconectaria
      // essa conta e apagaria o banco local dela; o aviso também ficaria na tela errada.
      if (_uid != null && _uid != uid) {
        // T-389 (DONO 2026-12-22): conta excluída → apaga só a pasta dela (rascunho, unidades,
        // progresso e fotos), sem sair da conta conectada nem tocar no banco local nem no aviso
        final apagarPasta = widget.aoContaExcluidaComOutraConectada;
        if (estado == EstadoDaConta.excluida && apagarPasta != null) {
          debugPrint('Conta excluída: outra conta já conectada, apagando só a pasta da excluída');
          await apagarPasta(uid);
        } else {
          debugPrint('Conta: outra conta já conectada, resposta ignorada');
        }
        return;
      }
      // T-409 (DONO 2026-12-20, opção b): token recusado → login com aviso, SEM limpar nada.
      // As gravações pendentes ficam na fila do Firestore desta conta e seguem ao entrar de novo.
      if (estado == EstadoDaConta.sessaoInvalida) {
        // Ninguém conectado (já saiu) ou novo login durante a conferência: resposta velha, ignora
        if (_uid != uid || _logins != loginNoInicio) return;
        debugPrint('Conta: sessão recusada pelo servidor, indo ao login sem limpar');
        avisoDoLogin.value = msgSessaoInvalida;
        _emailDoLogin = widget.auth.currentEmail;
        await widget.auth.signOut();
        if (mounted) SemanticsService.sendAnnouncement(View.of(context), msgSessaoInvalida, TextDirection.ltr);
        return;
      }
      avisoDoLogin.value = msgContaExcluidaFora;
      if (mounted) setState(() => _limpando = true);
      try {
        try {
          await _conectando;
        } catch (_) {}
        await limpar(uid);
      } finally {
        if (mounted) setState(() => _limpando = false);
      }
      // O cartão do login nasce junto com a tela: o anúncio garante a leitura (TalkBack, WCAG 4.1.3)
      if (mounted) SemanticsService.sendAnnouncement(View.of(context), msgContaExcluidaFora, TextDirection.ltr);
    } catch (e) {
      debugPrint('Conta excluída: limpeza incompleta (${e.runtimeType})');
    } finally {
      if (_verificandoConta == uid) _verificandoConta = null;
    }
  }

  Future<void> _aoMudarUsuario(String? uid) async {
    if (uid == null) {
      widget.onSignedOut();
      if (mounted) {
        setState(() {
          _aguardandoSessao = false;
          _uid = null;
          _pronto = false;
        });
      }
      return;
    }
    if (uid == _uid) return;
    _logins++;
    _emailDoLogin = null;
    setState(() {
      _aguardandoSessao = false;
      _uid = uid;
      _pronto = false;
    });
    // Antes de abrir as receitas: o pedido ao servidor sai enquanto a conta ainda está
    // conectada (o Firebase desconecta sozinho quando descobre que ela não existe)
    final conectando = widget.onSignedIn(uid);
    _conectando = conectando;
    _verificarConta(uid);
    await conectando;
    if (mounted && _uid == uid) setState(() => _pronto = true);
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (_aguardandoSessao || _limpando || (uid != null && !_pronto)) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.red.shade600),
          ),
        ),
      );
    }
    if (uid == null) return LoginPage(auth: widget.auth, aviso: avisoDoLogin, emailInicial: _emailDoLogin);
    // Chave por usuário: trocar de conta recria a tela inicial com os dados do novo usuário
    return KeyedSubtree(key: ValueKey(uid), child: widget.home);
  }
}
