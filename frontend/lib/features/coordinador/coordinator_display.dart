import '../../core/i18n/contigo_language.dart';
import '../medico/medical_flow.dart' show fieldLabels;
import '../admin/admin_config_values.dart' show adminCodeLabel;
import '../seguimiento/followup_data.dart' show followupDateTime;

String coordinatorLabel(String raw) => ContigoLanguage.translate(raw);

String coordinatorMedicalField(String key) =>
    coordinatorLabel(fieldLabels[key] ?? _humanize(key));

String _humanize(String input) => input
    .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
    .replaceAll('_', ' ')
    .replaceFirstMapped(RegExp(r'^.'), (m) => m[0]!.toUpperCase());

String coordinatorMedicalValue(dynamic value) {
  if (value == null || value == '') return coordinatorLabel('No disponible');
  if (value is bool) return coordinatorLabel(value ? 'Sí' : 'No');
  if (value is List) {
    if (value.isEmpty) return coordinatorLabel('No disponible');
    return value.map(coordinatorMedicalValue).join('\n');
  }
  if (value is Map) {
    if (value['etiqueta'] != null)
      return coordinatorMedicalValue(value['etiqueta']);
    if (value.isEmpty) return coordinatorLabel('No disponible');
    return value.entries
        .map(
          (entry) =>
              '${coordinatorMedicalField(entry.key.toString())}: ${coordinatorMedicalValue(entry.value)}',
        )
        .join(' · ');
  }
  return value.toString();
}

String coordinatorConsentName(String? code) =>
    coordinatorLabel(adminCodeLabel(code ?? ''));
String coordinatorConsentState(dynamic state) =>
    coordinatorLabel(switch (state?.toString()) {
      'acepta' => 'Acepta',
      'no_acepta' => 'No acepta',
      'firma_pendiente' => 'Firma pendiente',
      _ => 'Pendiente',
    });
String coordinatorDate(dynamic value) => followupDateTime(value);
String coordinatorShipmentMethod(String? value) =>
    coordinatorLabel(switch (value) {
      'correo' => 'Correo',
      'mensajeria' => 'Mensajería',
      'portal' => 'Portal',
      'entrega_personal' => 'Entrega personal',
      'otro' => 'Otro',
      _ => 'No disponible',
    });
String coordinatorResponseResult(String? value) =>
    coordinatorLabel(switch (value) {
      'aceptada' => 'Aceptada',
      'denegada' => 'Denegada',
      'informacion_adicional' => 'Requiere más información',
      _ => 'Pendiente',
    });
