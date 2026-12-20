import 'package:flutter/material.dart';
import 'package:livro_de_receita/util/links.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:livro_de_receita/data/auth_service.dart';
import 'package:livro_de_receita/data/exclusao_conta.dart';
import 'package:livro_de_receita/widgets/auth_gate.dart';

// RN-025 · Excluir conta (layout: docs/design/TELA-EXCLUIR-CONTA.md; textos: TEXTOS.md
// e parecer jurídico 2026-12-13, item A). A ordem do processo fica em ExclusaoDeConta.
class ExcluirContaPage extends StatefulWidget {
  const ExcluirContaPage({super.key, required this.exclusao});

  final ExclusaoDeConta exclusao;

  static const String msgSucesso = 'Sua conta foi excluída.';

  @override
  State<ExcluirContaPage> createState() => _ExcluirContaPageState();
}

class _ExcluirContaPageState extends State<ExcluirContaPage> {
  final _senhaController = TextEditingController();
  final _senhaFocus = FocusNode();
  bool _senhaVisivel = false;
  bool _excluindo = false;
  // Erro da senha (no campo) e falha do processo (aviso acima dos botões)
  String? _erroSenha;
  String? _falha;

  static const _itensApagados = [
    'todas as suas receitas, na nuvem e neste celular;',
    'as fotos das receitas guardadas no app (as fotos da galeria do celular não são apagadas);',
    'o rascunho, as unidades salvas e o progresso do preparo;',
    'sua conta (e-mail e senha).',
  ];

  @override
  void initState() {
    super.initState();
    _senhaController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _senhaController.dispose();
    _senhaFocus.dispose();
    super.dispose();
  }

  Future<void> _excluir() async {
    final senha = _senhaController.text;
    if (senha.isEmpty || _excluindo) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _excluindo = true;
      _erroSenha = null;
      _falha = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final view = View.of(context);
    try {
      await widget.exclusao.excluir(senha);
      avisoDoLogin.value = ExcluirContaPage.msgSucesso;
      navigator.popUntil((route) => route.isFirst);
      // O cartão do login nasce junto com a tela; o anúncio garante a leitura (TalkBack)
      SemanticsService.sendAnnouncement(view, ExcluirContaPage.msgSucesso, TextDirection.ltr);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _excluindo = false;
        switch (e.tipo) {
          case TipoFalha.senhaIncorreta:
            _erroSenha = e.message;
            _senhaController.clear();
          case TipoFalha.muitasTentativas:
            _erroSenha = e.message;
          // Antes da senha confirmada nada foi apagado: aviso passageiro basta
          case TipoFalha.semInternet when !e.aposSenha:
            messenger.showSnackBar(SnackBar(content: Text(e.message)));
          default:
            _falha = e.message;
        }
      });
      // BUG-L32: o campo só aceita foco depois de redesenhado habilitado
      if (_erroSenha != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _senhaFocus.requestFocus();
        });
      }
    } catch (e) {
      // Erro inesperado (plugin, plataforma): nunca deixar a tela presa em "Excluindo…"
      debugPrint('Exclusão de conta: erro inesperado (${e.runtimeType})');
      if (!mounted) return;
      setState(() {
        _excluindo = false;
        _falha = msgExclusaoFalhou;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    final podeExcluir = _senhaController.text.isNotEmpty && !_excluindo;

    return PopScope(
      canPop: !_excluindo,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Excluir conta'),
          automaticallyImplyLeading: !_excluindo,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text('Excluir sua conta?', style: texto.headlineSmall),
                ),
                const SizedBox(height: 16),
                Text('Isto apaga para sempre:', style: texto.bodyLarge),
                const SizedBox(height: 8),
                for (final item in _itensApagados)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(child: Text('•  ', style: texto.bodyLarge)),
                        Expanded(child: Text(item, style: texto.bodyLarge)),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Alterações que ainda não foram enviadas à nuvem também se perdem.',
                  style: texto.bodyMedium?.copyWith(color: cores.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Text(
                  'Se a conta estiver aberta em outro celular, ele sai da conta e apaga as receitas '
                  'guardadas nele quando se conectar à internet.',
                  style: texto.bodyMedium?.copyWith(color: cores.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cores.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      ExcludeSemantics(child: Icon(Icons.warning_amber, color: cores.onErrorContainer)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Não é possível desfazer.',
                          style: texto.titleMedium?.copyWith(
                            color: cores.onErrorContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // TELA-EXCLUIR-CONTA.md: pedido de cópia pelo e-mail de contato
                const SizedBox(height: 16),
                SelectableText(
                  'Quer uma cópia das suas receitas antes? Peça por e-mail: $kEmailContato',
                  style: texto.bodyMedium?.copyWith(color: cores.onSurfaceVariant),
                ),
                // Designer MÉDIO 2: copiar sem precisar pressionar e segurar
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    icon: const Icon(Icons.copy),
                    label: const Text('Copiar e-mail'),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await Clipboard.setData(const ClipboardData(text: kEmailContato));
                      messenger.showSnackBar(
                        const SnackBar(duration: Duration(seconds: 3), content: Text('E-mail copiado.')),
                      );
                    },
                  ),
                ),
                // J-04 (ADR-004): seção 'Como excluir sua conta' da Política
                if (LinksDoApp.temPolitica) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    link: true,
                    label: 'O que acontece com os meus dados, abre no navegador',
                    excludeSemantics: true,
                    child: TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: () => LinksDoApp.abrirPolitica(context, ancora: kAncoraExclusao),
                      child: const Text('O que acontece com os meus dados'),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                TextField(
                  controller: _senhaController,
                  focusNode: _senhaFocus,
                  enabled: !_excluindo,
                  obscureText: !_senhaVisivel,
                  autofillHints: const [AutofillHints.password],
                  keyboardType: _senhaVisivel ? TextInputType.visiblePassword : TextInputType.text,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) {
                    if (_erroSenha != null) setState(() => _erroSenha = null);
                  },
                  decoration: InputDecoration(
                    labelText: 'Digite sua senha para confirmar',
                    border: const OutlineInputBorder(),
                    errorText: _erroSenha,
                    suffixIcon: IconButton(
                      tooltip: _senhaVisivel ? 'Esconder senha' : 'Mostrar senha',
                      icon: Icon(_senhaVisivel ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                if (_falha != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cores.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(_falha!, style: texto.bodyMedium?.copyWith(color: cores.onErrorContainer)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  onPressed: podeExcluir ? _excluir : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: cores.error,
                    foregroundColor: cores.onError,
                    // Excluindo: o botão fica desabilitado, mas o estado precisa ser legível
                    disabledBackgroundColor: _excluindo ? cores.error : null,
                    disabledForegroundColor: _excluindo ? cores.onError : null,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: _excluindo
                      ? Semantics(
                          liveRegion: true,
                          label: 'Excluindo sua conta… Não feche o app.',
                          child: ExcludeSemantics(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: cores.onError),
                                ),
                                const SizedBox(width: 12),
                                const Flexible(child: Text('Excluindo sua conta… Não feche o app.')),
                              ],
                            ),
                          ),
                        )
                      : const Text('Excluir conta'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _excluindo ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
