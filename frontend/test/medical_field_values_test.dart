import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/medico/medical_field_values.dart';

void main() {
  test('La edad o cantidad entera se convierte a int', () {
    expect(parseMedicalFieldValue('12', 'integer'), 12);
    expect(parseMedicalFieldValue('12.5', 'integer'), isNull);
  });
  test('Valores decimales admiten coma o punto', () {
    expect(parseMedicalFieldValue('3,75', 'number'), 3.75);
    expect(parseMedicalFieldValue('3.75', 'number'), 3.75);
    expect(parseMedicalFieldValue('abc', 'number'), isNull);
  });
  test('Valores de texto conservan su contenido', () {
    expect(parseMedicalFieldValue('  Hospital  ', 'string'), 'Hospital');
  });
}
