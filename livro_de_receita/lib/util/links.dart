import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Política de Privacidade na web (J-04 · ADR-004 · `docs/design/TEXTOS.md`).
/// Vazia enquanto a página não estiver publicada: os links ficam ocultos
/// (não publicar com placeholder). Preencher com a URL do Cloudflare Pages.
const String kUrlPoliticaPrivacidade = '';

/// E-mail de contato único dos apps (dono, 2026-12-20): pedidos de cópia e de exclusão.
const String kEmailContato = 'mozartlabs.suporte@gmail.com';

/// Âncora da seção "Como excluir sua conta" (id em `POLITICA-PRIVACIDADE.md`).
const String kAncoraExclusao = 'como-excluir-sua-conta';

/// Abridor de URL trocável nos testes.
typedef AbridorDeUrl = Future<bool> Function(Uri uri);

class LinksDoApp {
  LinksDoApp._();

  static String urlPolitica = kUrlPoliticaPrivacidade;

  static AbridorDeUrl abridor =
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

  static bool get temPolitica => urlPolitica.isNotEmpty;

  static String urlCompleta({String? ancora}) =>
      ancora == null ? urlPolitica : '$urlPolitica#$ancora';

  /// Abre a Política no navegador externo; se não abrir, avisa e oferece copiar o link.
  /// Passe o [messenger] já capturado quando o contexto puder sumir (ex.: menu).
  static Future<void> abrirPolitica(
    BuildContext context, {
    String? ancora,
    ScaffoldMessengerState? messenger,
  }) async {
    final m = messenger ?? ScaffoldMessenger.of(context);
    final url = urlCompleta(ancora: ancora);
    var abriu = false;
    try {
      abriu = await abridor(Uri.parse(url));
    } catch (e) {
      debugPrint('abrirPolitica: ${e.runtimeType}');
    }
    if (abriu) return;
    m.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: const Text(
          'Não foi possível abrir o navegador. Copie o link e abra em outro aplicativo.',
        ),
        action: SnackBarAction(
          label: 'Copiar link',
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            m.showSnackBar(
              const SnackBar(
                duration: Duration(seconds: 3),
                content: Text('Link copiado.'),
              ),
            );
          },
        ),
      ),
    );
  }
}
