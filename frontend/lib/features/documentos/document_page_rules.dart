import '../pacientes/family_errors.dart';

/// Reglas para ordenar páginas y corregir una captura. Siguen al backend:
///
/// - PUT /documentos/:id/paginas/orden solo con el documento vigente en FALTA,
///   y con todas sus páginas (una permutación exacta).
/// - POST /documentos/:id/cancelar solo con el documento vigente en CAPTURADO
///   y sin OCR terminado: sin extracción, en cola, procesando o cancelada.
///   Si el OCR ya terminó hay que repetir la captura (versión nueva).

/// Estados de la extracción OCR que todavía permiten cancelar la captura.
const ocrStatesThatAllowCancel = {'en_cola', 'procesando', 'cancelada'};

bool canReorderPages(
  String? documentState,
  int pageCount, {
  bool current = true,
}) => current && documentState == 'FALTA' && pageCount >= 2;

bool canCancelCapture(
  String? documentState,
  String? ocrState, {
  bool current = true,
}) =>
    current &&
    documentState == 'CAPTURADO' &&
    (ocrState == null || ocrStatesThatAllowCancel.contains(ocrState));

/// Estado de la extracción (`extraccion.estado`) de un documento o requisito.
String? ocrStateOf(Map<String, dynamic>? document) {
  final extraction = document?['extraccion'];
  return extraction is Map ? extraction['estado']?.toString() : null;
}

/// Mueve un elemento de `from` a `to` y devuelve una lista nueva.
List<T> movedItem<T>(List<T> items, int from, int to) {
  if (from < 0 || from >= items.length || to < 0 || to >= items.length) {
    return List<T>.of(items);
  }
  final result = List<T>.of(items);
  final item = result.removeAt(from);
  result.insert(to, item);
  return result;
}

/// Cuerpo de PUT /documentos/:id/paginas/orden con las páginas en el orden
/// nuevo. Las páginas se ordenan primero por `orden` del servidor.
Map<String, dynamic> pageOrderPayload(
  List<Map<String, dynamic>> pages,
  int from,
  int to,
) {
  final sorted = List<Map<String, dynamic>>.of(pages)
    ..sort((a, b) => _order(a).compareTo(_order(b)));
  final ids = [
    for (final page in sorted)
      if ((page['id']?.toString() ?? '').isNotEmpty) page['id'].toString(),
  ];
  return {'paginas': movedItem(ids, from, to)};
}

int _order(Map<String, dynamic> page) {
  final value = page['orden'];
  return value is num ? value.toInt() : int.tryParse('$value') ?? 0;
}

/// Error del backend al ordenar o corregir páginas, en palabras para la familia.
String documentPageErrorText(Object error) => familyErrorText(error, const {
  'DOCUMENTO_NO_EDITABLE':
      'Las páginas solo se pueden ordenar o quitar mientras la captura está abierta. Usa «Corregir páginas» para volver a abrirla.',
  'DOCUMENTO_OCR_EN_REVISION':
      'Este documento ya se procesó y está en revisión. Para cambiar sus páginas, repite la captura completa.',
  'DOCUMENTO_ESTADO_INVALIDO':
      'El documento cambió de estado. Actualiza la pantalla e inténtalo de nuevo.',
  'DOCUMENTO_NO_VIGENTE':
      'Esta es una versión anterior del documento y ya no se puede cambiar.',
  'SOLICITUD_EDICION_BLOQUEADA':
      'Tu solicitud ya fue enviada y este documento no se puede cambiar desde la app. Si necesitas corregirlo, escribe al Equipo Vanguardia en Mensajes.',
  'VALIDACION':
      'Las páginas del documento cambiaron. Actualiza la pantalla e inténtalo de nuevo.',
  'NO_ENCONTRADO':
      'No encontramos este documento. Actualiza la pantalla e inténtalo de nuevo.',
});
