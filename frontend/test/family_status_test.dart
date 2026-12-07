import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/core/i18n/family_status.dart';

void main() {
  test('internal capture and family documents-needed status agree', () {
    expect(familyStatusCode(null, 'CAPTURA'), 'DOCUMENTOS_PENDIENTES');
    expect(familyStatusCode('DOCUMENTOS_PENDIENTES', 'CAPTURA'),
        'DOCUMENTOS_PENDIENTES');
    expect(familyStatusCode(null, 'INFO_ADICIONAL'),
        'DOCUMENTOS_PENDIENTES');
  });

  test('family labels are friendly in Spanish and English', () {
    expect(familyStatusLabel('BORRADOR', language: 'es'), 'Borrador');
    expect(familyStatusLabel('DOCUMENTOS_PENDIENTES', language: 'es'),
        'Faltan documentos');
    expect(familyStatusLabel(null, internalCode: 'CAPTURA', language: 'es'),
        'Faltan documentos');
    expect(familyStatusLabel(null, internalCode: 'CAPTURA', language: 'en'),
        'Documents needed');
    expect(familyStatusLabel('EN_REVISION', language: 'en'), 'Under review');
  });

  test('unexpected codes do not expose raw internal identifiers', () {
    expect(familyStatusLabel('INTERNAL_UNKNOWN', language: 'es'),
        'Estado no disponible');
  });
}
