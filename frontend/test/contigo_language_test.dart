import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ContigoLanguage.current.value = 'es';
  });

  test('cambiar el idioma persiste la preferencia y traduce el inicio',
      () async {
    await ContigoLanguage.set('en');
    expect(ContigoLanguage.current.value, 'en');
    expect(ContigoLanguage.translate('Iniciar sesión'), 'Sign in');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('idioma'), 'en');
    ContigoLanguage.current.value = 'es';
    await ContigoLanguage.initialize();
    expect(ContigoLanguage.current.value, 'en');
  });

  test('el castellano sigue siendo el idioma predeterminado', () {
    expect(ContigoLanguage.translate('Registrar niño'), 'Registrar niño');
  });
}
