import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/admin/admin_helpers.dart';

void main() {
  test('Paginación administrativa respeta el total del backend', () {
    expect(adminPageCount(0, 20), 1);
    expect(adminPageCount(20, 20), 1);
    expect(adminPageCount(21, 20), 2);
    expect(adminPageCount(41, 20), 3);
  });

  test('Sin revisiones OCR se muestra un valor no inventado', () {
    expect(adminOcrPrecision(null), '—');
    expect(adminOcrPrecision(0.925), '92.5%');
    expect(adminOcrPrecision(1), '100.0%');
  });

  test('No acepta plantillas sin mapeo de campos', () {
    expect(adminHasTemplateMap(''), false);
    expect(adminHasTemplateMap('[]'), false);
    expect(
        adminHasTemplateMap('[{"origen":"paciente.nombres","tipo":"texto"}]'),
        false);
    expect(
        adminHasTemplateMap(
            '[{"origen":"paciente.nombres","tipo":"texto","destino":{"campoPdf":"Nombre"}}]'),
        true);
    expect(
        adminHasTemplateMap(
            '[{"origen":"solicitud.codigo","tipo":"texto","destinoCoordenadas":{"pagina":1,"x":10,"y":10}}]'),
        true);
  });
}
