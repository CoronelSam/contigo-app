import 'package:contigo_frontend/core/i18n/contigo_language.dart';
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

  group('followupMissingItem', () {
    final detail = {
      'secciones': [
        {'codigo': 'antecedentes_medicos', 'titulo': 'Antecedentes médicos'},
      ],
      'documentos': [
        {'codigo': 'fotos_condicion', 'nombre': 'Fotos de la condición'},
      ],
      'profesional': {
        'nombre': 'Dra Demo',
        'especialidad': 'pediatria',
        'telefono': '99998888',
      },
    };

    test('usa los títulos del expediente, no los códigos', () {
      expect(
          followupMissingItem(
              {'tipo': 'seccion', 'codigo': 'antecedentes_medicos', 'motivo': 'falta'},
              detail),
          (name: 'Antecedentes médicos', reason: 'Falta'));
      expect(
          followupMissingItem(
              {'tipo': 'documento', 'codigo': 'fotos_condicion', 'motivo': 'sin_validar'},
              detail),
          (name: 'Fotos de la condición', reason: 'Sin validar'));
      expect(
          followupMissingItem(
              {'tipo': 'consentimiento', 'codigo': 'telesalud', 'motivo': 'falta'},
              detail).name,
          'Consentimiento para atención por telesalud');
    });

    test('sin título, no muestra guiones bajos', () {
      expect(
          followupMissingItem(
              {'tipo': 'seccion', 'codigo': 'crecimiento_movilidad', 'motivo': 'falta'},
              null).name,
          'Crecimiento movilidad');
    });

    test('profesional con datos completos: falta la certificación', () {
      expect(
          followupMissingItem(
              {'tipo': 'profesional', 'codigo': 'profesional_salud', 'motivo': 'incompleta'},
              detail),
          (name: 'Profesional de salud', reason: 'Falta la certificación médica'));
      expect(
          followupMissingItem(
              {'tipo': 'profesional', 'codigo': 'profesional_salud', 'motivo': 'incompleta'},
              {'profesional': {'nombre': 'Dra Demo'}}).reason,
          'Incompleta');
    });

    test('todas las etiquetas tienen inglés', () {
      ContigoLanguage.current.value = 'en';
      addTearDown(() => ContigoLanguage.current.value = 'es');
      for (final text in [
        ...followupConsentTitles.values,
        'Falta la certificación médica',
      ]) {
        expect(ContigoLanguage.translate(text), isNot(text), reason: text);
      }
    });
  });
}
