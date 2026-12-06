import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/core/i18n/traducciones/familia_en.dart';
import 'package:contigo_frontend/features/medico/professional_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('teléfono del profesional (igual que el esquema Zod del backend)', () {
    test('normaliza números de Honduras a +504', () {
      expect(normalizeProfessionalPhone('9999-0000'), '+50499990000');
      expect(normalizeProfessionalPhone(' 2222 0000 '), '+50422220000');
      expect(normalizeProfessionalPhone('504 9999 0000'), '+50499990000');
      expect(normalizeProfessionalPhone('+504 (9999) 00.00'), '+50499990000');
      expect(normalizeProfessionalPhone('+52 55 1234 5678'), '+525512345678');
    });

    test('acepta + y de 8 a 15 dígitos; rechaza el resto', () {
      for (final valid in [
        '99990000',
        '+504 9999-0000',
        '50499990000',
        '+52 55 1234 5678',
        '+1 (813) 555-0100',
      ]) {
        expect(isValidProfessionalPhone(valid), isTrue, reason: valid);
      }
      for (final invalid in [
        '',
        '9999000',
        '999900001',
        '1234567',
        '+1234567',
        '+1234567890123456',
        'abc',
        '++50499990000',
      ]) {
        expect(isValidProfessionalPhone(invalid), isFalse, reason: invalid);
      }
    });
  });

  group('campos obligatorios', () {
    test('nombre, especialidad y teléfono son obligatorios', () {
      expect(validateProfessionalName('  '), isNotNull);
      expect(validateProfessionalName('Dra. Ficticia Prueba'), isNull);
      expect(validateProfessionalName('a' * 201), isNotNull);
      expect(validateProfessionalSpeciality(null), isNotNull);
      expect(validateProfessionalSpeciality(''), isNotNull);
      expect(validateProfessionalSpeciality('ortopedia'), isNull);
      expect(validateProfessionalPhone(''), isNotNull);
      expect(validateProfessionalPhone('123'), isNotNull);
      expect(validateProfessionalPhone('9999 0000'), isNull);
    });

    test('el correo es opcional, pero si se escribe debe ser válido', () {
      expect(validateProfessionalEmail(''), isNull);
      expect(validateProfessionalEmail('medica@ejemplo.test'), isNull);
      expect(validateProfessionalEmail('no-es-correo'), isNotNull);
    });

    test('sin teléfono el profesional no está completo', () {
      expect(
        isProfessionalComplete(
          name: 'Dra. Ficticia',
          speciality: 'ortopedia',
          phone: '',
        ),
        isFalse,
      );
      expect(
        isProfessionalComplete(
          name: 'Dra. Ficticia',
          speciality: 'ortopedia',
          phone: '9999-0000',
        ),
        isTrue,
      );
      expect(
        isProfessionalComplete(
          name: 'Dra. Ficticia',
          speciality: 'ortopedia',
          phone: '9999-0000',
          email: 'malo',
        ),
        isFalse,
      );
    });
  });

  group('payload de PUT /solicitudes/:id/profesional-salud', () {
    test('envía teléfono normalizado y nunca null en los obligatorios', () {
      final payload = buildProfessionalPayload(
        name: '  Dra.   Ficticia  Prueba ',
        speciality: 'ortopedia',
        phone: '9999-0000',
        email: ' Medica@Ejemplo.TEST ',
        certificationDocumentId: 'doc-1',
      );
      expect(payload, {
        'nombre': 'Dra. Ficticia Prueba',
        'especialidad': 'ortopedia',
        'telefono': '+50499990000',
        'correo': 'medica@ejemplo.test',
        'documentoCertificacionId': 'doc-1',
      });
    });

    test('correo vacío se borra con null; sin certificación no se envía', () {
      final payload = buildProfessionalPayload(
        name: 'Dr. Ficticio',
        speciality: 'pediatria',
        phone: '22220000',
      );
      expect(payload['correo'], isNull);
      expect(payload.containsKey('correo'), isTrue);
      // Un null en documentoCertificacionId borraría el vínculo existente.
      expect(payload.containsKey('documentoCertificacionId'), isFalse);
    });

    test('toma la certificación vigente del detalle de la solicitud', () {
      expect(
        certificationDocumentIdFrom({
          'documentos': [
            {'codigo': 'partida_nacimiento', 'documentoId': 'otro'},
            {'codigo': 'certificacion_medica', 'documentoId': 'cert-2'},
          ],
        }),
        'cert-2',
      );
      expect(
        certificationDocumentIdFrom({
          'documentos': [
            {'codigo': 'certificacion_medica', 'documentoId': null},
          ],
        }),
        isNull,
      );
      expect(certificationDocumentIdFrom({}), isNull);
    });

    test('no repite el guardado si nada cambió', () {
      final payload = buildProfessionalPayload(
        name: 'Dr. Ficticio',
        speciality: 'pediatria',
        phone: '22220000',
      );
      expect(
        professionalPayloadUnchanged({
          'nombre': 'Dr. Ficticio',
          'especialidad': 'pediatria',
          'telefono': '+50422220000',
          'correo': null,
          'documentoCertificacionId': 'cert-1',
        }, payload),
        isTrue,
      );
      expect(
        professionalPayloadUnchanged({
          'nombre': 'Dr. Ficticio',
          'especialidad': 'pediatria',
          'telefono': null,
          'correo': null,
        }, payload),
        isFalse,
      );
      expect(professionalPayloadUnchanged(null, payload), isFalse);
    });
  });

  group('envío a revisión', () {
    Map<String, dynamic> detail(String state, Map<String, dynamic> pro) => {
      'estado': state,
      'profesional': pro,
    };
    const complete = {
      'nombre': 'Dr. Ficticio',
      'especialidad': 'pediatria',
      'telefono': '+50422220000',
      'obligatorio': true,
    };

    test('detecta los campos obligatorios que faltan', () {
      expect(missingProfessionalFields({...complete, 'telefono': null}), [
        'telefono',
      ]);
      expect(missingProfessionalFields(null), [
        'nombre',
        'especialidad',
        'telefono',
      ]);
      expect(missingProfessionalFields(complete), isEmpty);
    });

    test('bloquea el envío en CAPTURA si falta el teléfono', () {
      expect(
        professionalBlocksSubmission(
          detail('CAPTURA', {...complete, 'telefono': null}),
        ),
        isTrue,
      );
      expect(
        professionalBlocksSubmission(detail('CAPTURA', complete)),
        isFalse,
      );
    });

    test(
      'no bloquea donde la familia ya no puede editar ni si no es obligatorio',
      () {
        final incomplete = {...complete, 'telefono': null};
        expect(
          professionalBlocksSubmission(detail('INFO_ADICIONAL', incomplete)),
          isFalse,
        );
        expect(
          professionalBlocksSubmission(
            detail('CAPTURA', {...incomplete, 'obligatorio': false}),
          ),
          isFalse,
        );
      },
    );
  });

  group('corrección del profesional tras el envío', () {
    test('solo cuenta una corrección abierta de profesional_salud', () {
      expect(
        professionalCorrectionOpen([
          {'tipo': 'seccion', 'seccion': 'educacion', 'estado': 'abierta'},
          {
            'tipo': 'seccion',
            'seccion': 'profesional_salud',
            'estado': 'abierta',
          },
        ]),
        isTrue,
      );
      expect(
        professionalCorrectionOpen([
          {
            'tipo': 'seccion',
            'seccion': 'profesional_salud',
            'estado': 'resuelta',
          },
          {'tipo': 'documento', 'seccion': null, 'estado': 'abierta'},
        ]),
        isFalse,
      );
      expect(professionalCorrectionOpen([]), isFalse);
      expect(professionalCorrectionOpen(null), isFalse);
      expect(professionalCorrectionOpen({'datos': []}), isFalse);
    });
  });

  group('mensajes para la familia', () {
    test('traduce los códigos del backend', () {
      expect(
        professionalErrorText(
          const ApiException(
            'No se puede editar',
            409,
            'SOLICITUD_EDICION_BLOQUEADA',
          ),
        ),
        contains('Equipo Vanguardia'),
      );
      expect(
        professionalErrorText(
          const ApiException('sin red', 0, 'API_NETWORK_ERROR'),
        ),
        contains('Revisa tu conexión'),
      );
      expect(
        professionalErrorText(
          const ApiException('Mensaje del servidor', 500, 'OTRO'),
        ),
        'Mensaje del servidor',
      );
    });

    test('todos los mensajes nuevos tienen su inglés', () {
      final messages = <String?>[
        validateProfessionalName(''),
        validateProfessionalName('a' * 201),
        validateProfessionalSpeciality(null),
        validateProfessionalPhone(''),
        validateProfessionalPhone('1'),
        validateProfessionalEmail('x'),
        for (final code in [
          'SOLICITUD_EDICION_BLOQUEADA',
          'VALIDACION',
          'NO_ENCONTRADO',
          'API_TIMEOUT',
          'NO_AUTENTICADO',
          'SIN_PERMISO',
          'DEMASIADOS_INTENTOS',
        ])
          professionalErrorText(ApiException('x', 409, code)),
      ];
      for (final message in messages) {
        expect(familiaEnglish.containsKey(message), isTrue, reason: message);
      }
    });

    test('las traducciones de familia no chocan con las generales', () {
      for (final key in familiaEnglish.keys) {
        expect(ContigoLanguage.english.containsKey(key), isFalse, reason: key);
      }
      ContigoLanguage.current.value = 'en';
      addTearDown(() => ContigoLanguage.current.value = 'es');
      expect(
        ContigoLanguage.translate('Teléfono de contacto *'),
        'Contact phone number *',
      );
    });
  });
}
