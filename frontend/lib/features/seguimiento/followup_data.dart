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
