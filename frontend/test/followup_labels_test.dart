import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/core/i18n/followup_labels.dart';

void main() {
  test('section pending uses readable name sent by backend', () {
    final name = familyPendingLabel(
      {'tipo': 'seccion', 'codigo': 'antecedentes_medicos'},
      sections: [{'codigo': 'antecedentes_medicos', 'titulo': 'Antecedentes médicos'}],
      language: 'es',
    );
    expect(name, 'Antecedentes médicos');
  });

  test('document pending uses backend title and never raw code', () {
    expect(familyPendingLabel(
      {'tipo': 'documento', 'codigo': 'fotos_condicion'},
      documents: [{'codigo': 'fotos_condicion', 'nombre': 'Fotos de la condición'}],
      language: 'es',
    ), 'Fotos de la condición');
    expect(familyPendingLabel({'tipo':'documento','codigo':'NO_EXISTE'}, language:'es'),
      'Requisito pendiente');
  });

  test('translation works without loaded catalog', () {
    expect(familyPendingLabel({'tipo':'profesional','codigo':'profesional_salud'}, language:'en'), 'Healthcare professional');
    expect(familyRelationshipLabel('madre', language:'es'), 'Madre');
    expect(familyRelationshipLabel('madre', language:'en'), 'Mother');
  });

  test('guardian phone formats Honduras numbers', () {
    expect(familyPhoneLabel('+50400000000'), '+504 0000-0000');
    expect(familyPhoneLabel('9999 8888'), '+504 9999-8888');
  });

  test('consentimientos y profesional tienen nombre legible', () {
    expect(familyPendingLabel({'tipo': 'consentimiento', 'codigo': 'telesalud'}, language: 'es'),
        'Consentimiento para atención por telesalud');
    expect(familyPendingLabel({'tipo': 'profesional', 'codigo': 'profesional_salud'}, language: 'es'),
        'Profesional de salud');
  });

  group('familyPendingReason (misma regla en ambos resúmenes)', () {
    const pending = {'tipo': 'profesional', 'codigo': 'profesional_salud', 'motivo': 'incompleta'};

    test('profesional con datos completos: falta la certificación', () {
      expect(familyPendingReason(pending, professional: {
        'nombre': 'Dra Demo', 'especialidad': 'pediatria', 'telefono': '99998888',
      }), 'Falta la certificación médica');
      expect(familyPendingReason(pending, professional: {'nombre': 'Dra Demo'}), 'Incompleta');
      expect(familyPendingReason({'tipo': 'documento', 'motivo': 'sin_validar'}), 'Sin validar');
    });

    test('se traduce al inglés', () {
      ContigoLanguage.current.value = 'en';
      addTearDown(() => ContigoLanguage.current.value = 'es');
      expect(familyPendingReason(pending, professional: {
        'nombre': 'A', 'especialidad': 'b', 'telefono': '1',
      }), 'Medical certification missing');
      expect(ContigoLanguage.translate(familyPendingSubmitNote), isNot(familyPendingSubmitNote));
    });
  });
}
