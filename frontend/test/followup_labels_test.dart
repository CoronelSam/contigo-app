import 'package:flutter_test/flutter_test.dart';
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
}
