import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, __, ___) => build());

/// Pantalla 39: edición real de un dato extraído, confirmada por el servidor.
class OcrFieldCorrectionPage extends StatefulWidget {
  final Session session;
  final String extractionId;
  final Map<String, dynamic> field;
  const OcrFieldCorrectionPage(
      {super.key,
      required this.session,
      required this.extractionId,
      required this.field});

  @override
  State<OcrFieldCorrectionPage> createState() => _OcrFieldCorrectionPageState();
}

class _OcrFieldCorrectionPageState extends State<OcrFieldCorrectionPage> {
  late final TextEditingController controller;
  bool saving = false;
  String? error;
  bool box = false;
  String? option;

  String get fieldType => widget.field['tipo']?.toString() ?? 'texto';

  List<String> get options => widget.field['opciones'] is List
      ? (widget.field['opciones'] as List).map((v) => v.toString()).toList()
      : <String>[];

  @override
  void initState() {
    super.initState();
    final value = widget.field['valorFinal']?.toString() ??
        widget.field['valorLeido']?.toString() ??
        '';
    controller = TextEditingController(text: value);
    box = value.toLowerCase() == 'true' || value == '1';
    option = options.contains(value) ? value : null;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving) return;
    dynamic value;
    if (fieldType == 'casilla') {
      value = box;
    } else if (fieldType == 'opcion') {
      if (option == null) {
        setState(() => error = _tr('Selecciona una opción.'));
        return;
      }
      value = option;
    } else if (fieldType == 'numero') {
      value = num.tryParse(controller.text.trim());
      if (value == null) {
        setState(() => error = _tr('Introduce un número válido.'));
        return;
      }
    } else {
      value = controller.text.trim();
      if (fieldType == 'fecha' && value.isEmpty) {
        setState(() => error = _tr('Introduce la fecha del documento.'));
        return;
      }
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.session.api.patch(
          '/extracciones/${widget.extractionId}/campos/${widget.field['id']}',
          {'valor': value});
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
        title: 'Corregir OCR',
        child: ListView(padding: const EdgeInsets.all(18), children: [
          const FamilyStepHeader(
              screen: 39,
              title: 'Corrección de campos',
              subtitle:
                  'Comprueba los valores extraídos y guarda el dato correcto.',
              icon: Icons.edit_outlined),
          const SizedBox(height: 14),
          const ContigoPanel(
              color: ContigoColors.amarillo,
              child: ContigoText(
                  'Verifica la información con el documento original antes de corregirla.')),
          const SizedBox(height: 16),
          Text(widget.field['campo']?.toString() ?? _tr('Campo'),
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 10),
          ContigoPanel(
              color: ContigoColors.rosa,
              child: Text(
                  '${_tr('Valor leído por OCR')}: ${widget.field['valorLeido'] ?? _tr('(vacío)')}')),
          const SizedBox(height: 14),
          if (fieldType == 'casilla')
            SwitchListTile(
              title: const ContigoText('Casilla marcada'),
              value: box,
              onChanged: saving ? null : (v) => setState(() => box = v),
            )
          else if (fieldType == 'opcion')
            DropdownButtonFormField<String>(
              initialValue: option,
              decoration: InputDecoration(labelText: _tr('Valor correcto')),
              items: options
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: saving ? null : (v) => setState(() => option = v),
            )
          else
            TextField(
              controller: controller,
              enabled: !saving,
              maxLines: 1,
              keyboardType: fieldType == 'numero'
                  ? const TextInputType.numberWithOptions(
                      decimal: true, signed: true)
                  : TextInputType.text,
              decoration: InputDecoration(
                labelText: _tr('Valor corregido'),
                helperText: fieldType == 'fecha'
                    ? _tr('Respeta el formato de fecha que indica el documento.')
                    : null,
              ),
            ),
          if (error != null) ...[
            const SizedBox(height: 12),
            ErrorNotice(error!),
          ],
          const SizedBox(height: 22),
          if (saving) const LinearProgressIndicator(),
          FilledButton.icon(
            onPressed: saving ? null : _save,
            icon: const Icon(Icons.check),
            label: Text(saving ? _tr('Guardando…') : _tr('Guardar corrección')),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: saving ? null : () => Navigator.pop(context, false),
            child: const ContigoText('Volver a revisar'),
          ),
        ]),
      ));
}
