/// Reglas puras del formulario médico (pantallas 13–20), sin widgets.
library;

/// Códigos de las 6 secciones con JSON, en el orden del formulario.
const medicalSectionCodes = [
  'informacion_medica',
  'embarazo_nacimiento',
  'antecedentes_medicos',
  'medicamentos_alergias',
  'crecimiento_movilidad',
  'educacion',
];

/// Índices de los pasos que no son secciones (0-based, como `MedicalFlowPage`).
const medicalProfessionalStep = 6;
const medicalConsentsStep = 7;
const medicalSummaryStep = 8;

/// Estado de cada parte del expediente (`codigo` → `estado`) a partir de
/// GET /solicitudes/:id. Incluye `profesional_salud` y `consentimientos`.
Map<String, String> medicalStatesFrom(Map<dynamic, dynamic>? detail) {
  final states = <String, String>{};
  final sections = detail?['secciones'];
  if (sections is List) {
    for (final row in sections.whereType<Map>()) {
      final code = row['codigo']?.toString();
      final state = row['estado']?.toString();
      if (code != null && state != null) states[code] = state;
    }
  }
  return states;
}

/// La familia ya hizo su parte con el profesional: nombre, especialidad y
/// teléfono guardados. El backend lo deja "incompleto" hasta que se sube la
/// certificación, que se hace en Documentos; por eso no se usa su estado aquí.
bool professionalDataComplete(Map<dynamic, dynamic>? detail) {
  final professional = detail?['profesional'];
  if (professional is! Map) return false;
  return [
    'nombre',
    'especialidad',
    'telefono',
  ].every((key) => (professional[key]?.toString().trim() ?? '').isNotEmpty);
}

/// Pasos completos, de 1 a 8, para el encabezado del formulario.
Set<int> medicalCompletedSteps(Map<dynamic, dynamic>? detail) {
  final states = medicalStatesFrom(detail);
  return {
    for (var i = 0; i < medicalSectionCodes.length; i++)
      if (states[medicalSectionCodes[i]] == 'completa') i + 1,
    if (professionalDataComplete(detail)) medicalProfessionalStep + 1,
    if (states['consentimientos'] == 'completa') medicalConsentsStep + 1,
  };
}

/// Paso en el que se retoma el formulario: el primero que no está completo,
/// o el resumen si todo lo está.
int medicalResumeStep(Map<dynamic, dynamic>? detail) {
  final done = medicalCompletedSteps(detail);
  for (var step = 1; step <= medicalConsentsStep + 1; step++) {
    if (!done.contains(step)) return step - 1;
  }
  return medicalSummaryStep;
}

final _approximateDate = RegExp(r'^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?$');

/// Valida una fecha `fecha-aproximada` del esquema (AAAA, AAAA-MM o
/// AAAA-MM-DD, desde 1900 y no futura), igual que el backend
/// (`esquemas/index.js`). Devuelve el mensaje en español o null si es válida.
/// Un campo vacío es válido: las secciones se guardan como borrador.
String? medicalDateError(String? value, {DateTime? today}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  const format =
      'Usa el formato AAAA, AAAA-MM o AAAA-MM-DD (por ejemplo, 2024-03).';
  final match = _approximateDate.firstMatch(text);
  if (match == null) return format;
  final year = int.parse(match.group(1)!);
  if (year < 1900) return format;
  final month = match.group(2) == null ? null : int.parse(match.group(2)!);
  final day = match.group(3) == null ? null : int.parse(match.group(3)!);
  if (month != null && (month < 1 || month > 12)) return format;
  if (month != null && day != null) {
    final date = DateTime.utc(year, month, day);
    if (date.month != month || date.day != day) return format;
  }
  final now = today ?? DateTime.now();
  final todayText =
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
  if (text.compareTo(todayText.substring(0, text.length)) > 0) {
    return 'La fecha no puede ser posterior a hoy.';
  }
  return null;
}

/// Valida un número escrito por la familia según su tipo y mínimo del esquema.
String? medicalNumberError(String? raw, {String? type, num? minimum}) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return null;
  final parsed = type == 'integer'
      ? int.tryParse(text)
      : num.tryParse(text.replaceAll(',', '.'));
  if (parsed == null) {
    return type == 'integer'
        ? 'Escribe un número entero, sin decimales.'
        : 'Escribe solo números.';
  }
  if (minimum != null && parsed < minimum) {
    return 'El número no puede ser negativo.';
  }
  return null;
}
