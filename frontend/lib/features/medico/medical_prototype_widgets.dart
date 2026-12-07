import 'package:material_ui/material_ui.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/i18n/contigo_language.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, __, ___) => build());

/// Presentación de las pantallas 13–20 basada en los prototipos oficiales.
/// Es una vista real que recibe el estado del formulario; no utiliza datos de ejemplo.
class MedicalPrototypeHeader extends StatelessWidget {
  final int step;
  final String title;
  final String description;
  final IconData icon;
  final String? stageLabel;

  const MedicalPrototypeHeader({
    super.key,
    required this.step,
    required this.title,
    required this.description,
    required this.icon,
    this.stageLabel,
  });

  @override
  Widget build(BuildContext context) => _localized(() => _build());

  Widget _build() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 2),
        const ContigoText(
          'Solicitud de atención',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: ContigoColors.vinoOscuro,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(6, (i) {
            final number = i + 1;
            final completed = number < step;
            final selected = number == step;
            return Expanded(
              child: Row(children: [
                Container(
                  width: 23,
                  height: 23,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: completed || selected
                        ? ContigoColors.vino
                        : Colors.white,
                    border: Border.all(
                      color: completed || selected
                          ? ContigoColors.vino
                          : const Color(0xFFB8BAC1),
                      width: 1.5,
                    ),
                  ),
                  child: completed
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : selected
                          ? Text('$number',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold))
                          : null,
                ),
                if (number < 6)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: completed
                          ? ContigoColors.vino
                          : const Color(0xFFE1D6D8),
                    ),
                  ),
              ]),
            );
          }),
        ),
        const SizedBox(height: 6),
        Text(
          stageLabel != null
              ? _tr(stageLabel!)
              : '${_tr('Paso')} $step ${_tr('de')} 6',
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: ContigoColors.vinoOscuro,
              fontSize: 13,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(colors: [
              Color(0xFFFFE6EB),
              Color(0xFFFBE9F0),
            ]),
          ),
          child: Row(
            children: [
              Icon(icon, color: ContigoColors.vino, size: 34),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ContigoText(title,
                        style: const TextStyle(
                            color: ContigoColors.vinoOscuro,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    ContigoText(description,
                        style: const TextStyle(
                            fontSize: 12.5, color: Color(0xFF35323A))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

const medicalDescriptions = <String, String>{
  'informacion_medica':
      'Cuéntanos el motivo de la solicitud y la atención que necesita tu hijo(a).',
  'embarazo_nacimiento':
      'Información sobre el embarazo, el parto y el nacimiento de tu hijo(a).',
  'antecedentes_medicos':
      'Condiciones de salud previas, familiares y atenciones médicas importantes.',
  'medicamentos_alergias':
      'Indica los medicamentos que usa tu hijo(a) y si tiene alguna alergia.',
  'crecimiento_movilidad':
      'Cuéntanos sobre el desarrollo motor y la movilidad de tu hijo(a).',
  'educacion': 'Información escolar y otras observaciones relevantes.',
};

const medicalIcons = <String, IconData>{
  'informacion_medica': Icons.medical_services_outlined,
  'embarazo_nacimiento': Icons.child_care_outlined,
  'antecedentes_medicos': Icons.monitor_heart_outlined,
  'medicamentos_alergias': Icons.medication_outlined,
  'crecimiento_movilidad': Icons.directions_walk_outlined,
  'educacion': Icons.school_outlined,
};

class MedicalSummaryHeader extends StatelessWidget {
  const MedicalSummaryHeader({super.key});

  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ContigoText('Resumen de la solicitud',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: ContigoColors.vinoOscuro)),
          SizedBox(height: 8),
          ContigoText('Revisa la información registrada y el estado de cada sección.',
              textAlign: TextAlign.center),
        ],
      );
}
