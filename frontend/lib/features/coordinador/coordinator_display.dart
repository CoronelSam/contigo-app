import '../../core/i18n/contigo_language.dart';
import '../../core/i18n/followup_labels.dart' show familyPendingLabel;
import '../medico/medical_flow.dart' show fieldLabels;
import '../admin/admin_config_values.dart' show adminCodeLabel;
import '../seguimiento/followup_data.dart' show followupDateTime;

String coordinatorLabel(String raw) => ContigoLanguage.translate(raw);

/// Etiqueta del campo para lectura: sin la ayuda de formato del formulario
/// ("(AAAA, AAAA-MM o AAAA-MM-DD)"), que solo sirve al capturar.
String coordinatorMedicalField(String key) => coordinatorLabel(
  fieldLabels[key] ?? _humanize(key),
).replaceAll(RegExp(r'\s*\((AAAA|YYYY)[^)]*\)'), '');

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

/// Nombre del consentimiento: el mismo que ve la familia
/// (`familyPendingLabel`), para que ambos roles hablen de lo mismo. Un código
/// que la familia no conoce usa la etiqueta del catálogo de administración.
String coordinatorConsentName(String? code) {
  const known = {
    'divulgacion_informacion_medica',
    'marketing',
    'telesalud',
    'condiciones_atencion',
  };
  if (known.contains(code)) {
    return familyPendingLabel({'codigo': code, 'tipo': 'consentimiento'});
  }
  return coordinatorLabel(adminCodeLabel(code ?? ''));
}
String coordinatorConsentState(dynamic state) =>
    coordinatorLabel(switch (state?.toString()) {
      'acepta' => 'Acepta',
      'no_acepta' => 'No acepta',
      'firma_pendiente' => 'Firma pendiente',
      _ => 'Pendiente',
    });
String coordinatorDate(dynamic value) => followupDateTime(value);

/// Fecha sin hora (`2026-12-02`) en el formato de la app: 02/12/2026.
/// Si trae hora, se muestra con hora local.
String coordinatorDay(dynamic value) {
  final text = (value ?? '').toString().trim();
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match != null) return '${match[3]}/${match[2]}/${match[1]}';
  final withTime = followupDateTime(text);
  return withTime.isEmpty ? text : withTime;
}

/// Fecha elegida en un selector, en el formato de la app.
String coordinatorPickedDay(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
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
