import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/i18n/contigo_language.dart';
import 'legal_demo_documents.dart';

/// Documentos legales que se aceptan al crear una cuenta.
///
/// Los oficiales son direcciones y versión **aprobadas por el responsable legal
/// del proyecto** (`CONTIGO_TERMS_URL`, `CONTIGO_PRIVACY_URL`,
/// `CONTIGO_TERMS_VERSION`). Mientras no existan, el MVP usa los documentos de
/// demostración de [LegalDemoDocuments], marcados como tales y con la versión
/// `demo-…`. Para que un build no use nunca la demostración, pasa
/// `--dart-define=CONTIGO_LEGAL_DEMO=false`.
class ContigoLegalDocuments {
  static const termsUrl = String.fromEnvironment('CONTIGO_TERMS_URL');
  static const privacyUrl = String.fromEnvironment('CONTIGO_PRIVACY_URL');
  static const _officialVersion = String.fromEnvironment('CONTIGO_TERMS_VERSION');
  static const demoAllowed =
      bool.fromEnvironment('CONTIGO_LEGAL_DEMO', defaultValue: true);

  /// Los tres parámetros oficiales están presentes y son válidos.
  static bool get official =>
      _secure(termsUrl) &&
      _secure(privacyUrl) &&
      _officialVersion.trim().isNotEmpty;

  /// Sin documentos oficiales, el registro usa los de demostración.
  static bool get usingDemo => !official && demoAllowed;

  /// Hay documentos (oficiales o de demostración) para aceptar.
  static bool get configured => official || usingDemo;

  /// Versión que se guarda al registrar la aceptación.
  static String get version => official
      ? _officialVersion
      : (usingDemo ? LegalDemoDocuments.version : '');

  static bool _secure(String source) {
    final parsed = Uri.tryParse(source);
    return parsed != null && parsed.scheme == 'https' && parsed.host.isNotEmpty;
  }

  static Future<bool> open(BuildContext context, String source) async {
    if (!_secure(source)) return false;
    try {
      return await launchUrl(Uri.parse(source),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

class LegalAcceptanceFields extends StatefulWidget {
  const LegalAcceptanceFields(
      {super.key, required this.onChanged, required this.disabled});
  final ValueChanged<bool> onChanged;
  final bool disabled;
  @override
  State<LegalAcceptanceFields> createState() => _LegalAcceptanceFieldsState();
}

class _LegalAcceptanceFieldsState extends State<LegalAcceptanceFields> {
  bool termsOpened = false;
  bool privacyOpened = false;
  bool accepted = false;

  Future<void> _open(bool terms) async {
    final bool launched;
    if (ContigoLegalDocuments.usingDemo) {
      final language = ContigoLanguage.current.value;
      await showLegalDemoDocument(
          context,
          terms
              ? LegalDemoDocuments.terms(language)
              : LegalDemoDocuments.privacy(language));
      launched = true;
    } else {
      launched = await ContigoLegalDocuments.open(
          context,
          terms
              ? ContigoLegalDocuments.termsUrl
              : ContigoLegalDocuments.privacyUrl);
    }
    if (!mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: ContigoText(
            'No se pudo abrir el documento legal. Intenta nuevamente.'),
      ));
      return;
    }
    setState(() {
      if (terms) {
        termsOpened = true;
      } else {
        privacyOpened = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!ContigoLegalDocuments.configured) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: false,
              onChanged: null,
              title: const ContigoText('Acepto términos y privacidad'),
            ),
            const ContigoText(
              'Configura los documentos legales oficiales para habilitar el registro.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (ContigoLegalDocuments.usingDemo)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: ContigoText(
            'Documentos de demostración: no son los términos oficiales.',
            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
          ),
        ),
      Wrap(spacing: 8, runSpacing: 4, children: [
        TextButton.icon(
          onPressed: widget.disabled ? null : () => _open(true),
          icon: const Icon(Icons.description_outlined),
          label: const ContigoText('Términos y condiciones'),
        ),
        TextButton.icon(
          onPressed: widget.disabled ? null : () => _open(false),
          icon: const Icon(Icons.privacy_tip_outlined),
          label: const ContigoText('Política de privacidad'),
        ),
      ]),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: const Color(0xFF941638),
        title: const ContigoText('Acepto términos y privacidad'),
        subtitle: ContigoText(!termsOpened || !privacyOpened
            ? 'Abre los dos documentos para habilitar la aceptación.'
            : '${ContigoLanguage.translate('Versión:')} ${ContigoLegalDocuments.version}'),
        value: accepted,
        onChanged: widget.disabled || !termsOpened || !privacyOpened
            ? null
            : (value) {
                setState(() => accepted = value ?? false);
                widget.onChanged(accepted);
              },
      ),
    ]);
  }
}

/// Muestra un documento de demostración dentro de la app.
Future<void> showLegalDemoDocument(
    BuildContext context, LegalDemoDocument document) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(document.title),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (heading, body) in document.sections) ...[
                Text(heading,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(height: 1.4)),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const ContigoText('Cerrar'),
        ),
      ],
    ),
  );
}
