/// Transformaciones puras de los contratos de seguimiento, mensajes y avisos.
/// No almacena información clínica en el dispositivo.
Map<String, dynamic> followupObject(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> followupObjects(dynamic value) => value is List
    ? value.whereType<Map>().map(followupObject).toList()
    : <Map<String, dynamic>>[];

List<Map<String, dynamic>> followupAppendUnique(
    List<Map<String, dynamic>> existing, List<Map<String, dynamic>> more) {
  final seen = <String>{};
  return [...existing, ...more].where((row) {
    final key = row['id']?.toString();
    return key != null && key.isNotEmpty && seen.add(key);
  }).toList();
}

bool followupRequiresCorrection(Map<String, dynamic> requirement) {
  final correction = followupObject(requirement['correccion']);
  return correction['estado'] == 'abierta' ||
      requirement['estado']?.toString().toUpperCase() == 'RECHAZADO';
}

String? followupFileId(Map<String, dynamic> requirement) {
  final document = followupObject(requirement['documento']);
  final pages = followupObjects(document['paginas']);
  if (pages.isEmpty) return null;
  final first = pages.first;
  return (first['archivoId'] ?? followupObject(first['archivo'])['id'])
      ?.toString();
}

bool followupIsUnread(Map<String, dynamic> message) =>
    message['esMio'] != true && message['leidoEn'] == null;

String followupString(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? fallback : text;
}

bool followupIsPlaceholderContent(String content) {
  final normalized = content.trim().toLowerCase();
  return normalized.startsWith('contenido de prueba:') ||
      normalized.startsWith('test content:');
}

String followupDateTime(dynamic value) {
  final time = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (time == null) return '';
  final hh = time.hour.toString().padLeft(2, '0');
  final mm = time.minute.toString().padLeft(2, '0');
  return '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year} $hh:$mm';
}

/// Etiquetas en español de los códigos del backend (`core/expediente/completitud.js`).
/// Se traducen al mostrarlas; un código desconocido se muestra tal cual.
String followupSectionStatus(dynamic value) => switch (value?.toString()) {
  'completa' || 'completada' => 'Completa',
  'incompleta' => 'Incompleta',
  'vacia' => 'Sin empezar',
  final other => other ?? '',
};

String followupMissingType(dynamic value) => switch (value?.toString()) {
  'seccion' => 'Sección',
  'documento' => 'Documento',
  'profesional' => 'Profesional de salud',
  'consentimiento' => 'Consentimiento',
  _ => 'Requisito',
};

String followupMissingReason(dynamic value) => switch (value?.toString()) {
  'falta' => 'Falta',
  'incompleta' => 'Incompleta',
  'rechazado' => 'Rechazado',
  'sin_validar' => 'Sin validar',
  'ocr_sin_revisar' => 'Pendiente de revisión',
  'firma_pendiente' => 'Firma pendiente',
  final other => other ?? '',
};

/// Títulos de los consentimientos (`TIPOS_CONSENTIMIENTO` del backend).
const followupConsentTitles = <String, String>{
  'divulgacion_informacion_medica':
      'Autorización para divulgar información médica',
  'marketing': 'Uso de fotografías e historias con fines de difusión',
  'telesalud': 'Consentimiento para atención por telesalud',
  'condiciones_atencion': 'Condiciones de la atención',
};

/// Un `faltante` del expediente listo para mostrarlo a la familia: qué falta
/// (`name`) y por qué (`reason`), en español, para traducir al mostrar.
///
/// [detail] es la respuesta de GET /solicitudes/:id (o el resumen del
/// expediente): de ahí salen los títulos de secciones y documentos. Nunca se
/// muestra el código interno (`antecedentes_medicos`) si hay un nombre.
/// Lo usan el resumen médico y el resumen del expediente, para que ambos
/// expliquen los pendientes igual.
({String name, String reason}) followupMissingItem(
    Map<dynamic, dynamic> missing, Map<dynamic, dynamic>? detail) {
  final code = followupString(missing['codigo']);
  String titleFrom(String listKey, String titleKey) {
    for (final row in followupObjects(detail?[listKey])) {
      if (row['codigo']?.toString() == code) {
        final title = followupString(row[titleKey]);
        if (title.isNotEmpty) return title;
      }
    }
    return _humanizeCode(code);
  }

  final type = missing['tipo']?.toString();
  final name = switch (type) {
    'seccion' => titleFrom('secciones', 'titulo'),
    'documento' => titleFrom('documentos', 'nombre'),
    'profesional' => 'Profesional de salud',
    'consentimiento' => followupConsentTitles[code] ?? _humanizeCode(code),
    _ => _humanizeCode(code),
  };
  var reason = followupMissingReason(missing['motivo']);
  // El backend marca al profesional "incompleto" también cuando sus datos
  // están completos pero falta la certificación (completitud.js,
  // estadoProfesional). Se dice qué falta en lugar de un "Incompleta" a secas.
  if (type == 'profesional' && missing['motivo'] == 'incompleta') {
    final professional = followupObject(detail?['profesional']);
    final dataComplete = ['nombre', 'especialidad', 'telefono']
        .every((key) => followupString(professional[key]).isNotEmpty);
    if (dataComplete) reason = 'Falta la certificación médica';
  }
  return (name: name, reason: reason);
}

/// `antecedentes_medicos` → `Antecedentes medicos`. Último recurso cuando el
/// backend no manda un título; evita mostrar guiones bajos.
String _humanizeCode(String code) {
  final words = code.replaceAll('_', ' ').trim();
  if (words.isEmpty) return 'Requisito';
  return words[0].toUpperCase() + words.substring(1);
}

String followupModality(dynamic value) => switch (value?.toString()) {
  'app' => 'Desde la app',
  'fotos' => 'Por fotos',
  _ => 'Sin elegir',
};
