/// Convierte entradas de los objetos médicos al tipo indicado por el esquema.
/// Devuelve null cuando una entrada numérica no es válida; nunca envía números
/// como cadenas al backend.
Object? parseMedicalFieldValue(String input, String? jsonType) {
  final text = input.trim();
  if (text.isEmpty) return null;
  if (jsonType == 'integer') return int.tryParse(text);
  if (jsonType == 'number') return num.tryParse(text.replaceAll(',', '.'));
  return text;
}
