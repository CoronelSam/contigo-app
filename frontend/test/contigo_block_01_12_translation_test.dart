import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';

void main() {
  test('las pantallas 01–12 traducen errores de red y catálogos', () {
    ContigoLanguage.current.value = 'en';
    expect(
        ContigoLanguage.translate('No se pudieron cargar los departamentos.'),
        'Could not load departments.');
    expect(ContigoLanguage.translate('No se pudieron cargar los municipios.'),
        'Could not load municipalities.');
    expect(ContigoLanguage.translate('No se pudieron cargar los parentescos.'),
        'Could not load relationships.');
    expect(ContigoLanguage.translate('Nacimiento: 2/12/2018'),
        'Date of birth: 2/12/2018');
    expect(ContigoLanguage.translate('Niño seleccionado: Ana'),
        'Selected child: Ana');
    ContigoLanguage.current.value = 'es';
  });

  test('las pantallas 01–12 mantienen CONTIGO como marca', () {
    ContigoLanguage.current.value = 'en';
    expect(ContigoLanguage.translate('CONTIGO'), 'CONTIGO');
    ContigoLanguage.current.value = 'es';
    expect(ContigoLanguage.translate('CONTIGO'), 'CONTIGO');
  });
}
