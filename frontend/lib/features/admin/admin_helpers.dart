import 'dart:convert';

/// Páginas que realmente devuelve la paginación de la API.
int adminPageCount(int total, int limit) {
  if (limit < 1) throw ArgumentError.value(limit, 'limit');
  return total <= 0 ? 1 : (total + limit - 1) ~/ limit;
}

/// Evita mostrar un porcentaje inventado cuando todavía no hay revisiones OCR.
String adminOcrPrecision(dynamic raw) {
  if (raw is! num || raw < 0 || raw > 1) return '—';
  return '${(raw * 100).toStringAsFixed(1)}%';
}

/// El backend exige una lista no vacía, con el origen, tipo y destino de cada campo.
/// La validez semántica de cada origen y el tipo de campo PDF la confirma el servidor.
bool adminHasTemplateMap(String input) {
  try {
    final value = jsonDecode(input);
    return value is List &&
        value.isNotEmpty &&
        value.every((field) {
          if (field is! Map) return false;
          final origin = field['origen'];
          final type = field['tipo'];
          return origin is String &&
              origin.trim().isNotEmpty &&
              (type == 'texto' || type == 'fecha' || type == 'casilla') &&
              (field['destino'] is Map || field['destinoCoordenadas'] is Map);
        });
  } catch (_) {
    return false;
  }
}
