import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/seguimiento/followup_data.dart';

void main() {
  test('deduplica páginas al cargar mensajes anteriores', () {
    final data = followupAppendUnique(
      [
        {'id': 'a'},
        {'id': 'b'}
      ],
      [
        {'id': 'b'},
        {'id': 'c'}
      ],
    );
    expect(data.map((item) => item['id']).toList(), ['a', 'b', 'c']);
  });

  test('detecta correcciones abiertas y documentos rechazados', () {
    expect(followupRequiresCorrection({'estado': 'RECHAZADO'}), isTrue);
    expect(
        followupRequiresCorrection({
          'correccion': {'estado': 'abierta'}
        }),
        isTrue);
    expect(followupRequiresCorrection({'estado': 'VALIDADO'}), isFalse);
  });

  test('solo marca mensajes ajenos no leídos', () {
    expect(followupIsUnread({'esMio': false, 'leidoEn': null}), isTrue);
    expect(followupIsUnread({'esMio': true, 'leidoEn': null}), isFalse);
  });

  test('reconoce contenido de prueba en español e inglés', () {
    expect(
        followupIsPlaceholderContent(
            '  Contenido de prueba: reemplazar por la guía aprobada.'),
        isTrue);
    expect(followupIsPlaceholderContent('Test content: replace with guide.'),
        isTrue);
    expect(followupIsPlaceholderContent('Guía oficial de documentos.'), isFalse);
  });

  test('extrae identificador del archivo de una página', () {
    expect(
        followupFileId({
          'documento': {
            'paginas': [
              {'archivoId': '123'}
            ]
          }
        }),
        '123');
    expect(
        followupFileId({
          'documento': {'paginas': []}
        }),
        isNull);
  });
}
