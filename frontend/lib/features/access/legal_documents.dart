import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/i18n/contigo_language.dart';

/// Direcciones y versión **aprobadas por el responsable legal del proyecto**.
/// No se debe registrar aceptación de un documento inexistente o inventado.
class ContigoLegalDocuments {
  static const termsUrl = String.fromEnvironment('CONTIGO_TERMS_URL');
  static const privacyUrl = String.fromEnvironment('CONTIGO_PRIVACY_URL');
  static const version = String.fromEnvironment('CONTIGO_TERMS_VERSION');

  static bool get configured =>
      _secure(termsUrl) && _secure(privacyUrl) && version.trim().isNotEmpty;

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

  Future<void> _open(String url, bool terms) async {
    final launched = await ContigoLegalDocuments.open(context, url);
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
      Wrap(spacing: 8, runSpacing: 4, children: [
        TextButton.icon(
          onPressed: widget.disabled
              ? null
              : () => _open(ContigoLegalDocuments.termsUrl, true),
          icon: const Icon(Icons.description_outlined),
          label: const ContigoText('Términos y condiciones'),
        ),
        TextButton.icon(
          onPressed: widget.disabled
              ? null
              : () => _open(ContigoLegalDocuments.privacyUrl, false),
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
