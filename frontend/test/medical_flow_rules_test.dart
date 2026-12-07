import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/features/medico/medical_flow_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _detail(Map<String, String> states,
        {Map<String, dynamic>? professional}) =>
    {
      'secciones': [
        for (final e in states.entries) {'codigo': e.key, 'estado': e.value}
      ],
      'profesional': professional ?? {},
    };

void main() {
  final today = DateTime(2026, 12, 7);

  group('medicalDateError', () {
    test('acepta AAAA, AAAA-MM y AAAA-MM-DD válidas', () {
      for (final v in ['2024', '2024-03', '2024-02-29', '', null]) {
        expect(medicalDateError(v, today: today), isNull, reason: '$v');
      }
    });

    test('rechaza formatos y fechas imposibles como el backend', () {
      for (final v in ['03-2024', '2024-3', '2024-13', '2023-02-29', '1899', 'ayer']) {
        expect(medicalDateError(v, today: today), contains('AAAA'),
            reason: v);
      }
    });

    test('rechaza fechas futuras', () {
      expect(medicalDateError('2027', today: today), contains('posterior'));
      expect(medicalDateError('2026-12-08', today: today), contains('posterior'));
      expect(medicalDateError('2026-12', today: today), isNull);
    });
  });

  test('medicalNumberError', () {
    expect(medicalNumberError('12', type: 'integer', minimum: 0), isNull);
    expect(medicalNumberError('1.5', type: 'integer'), contains('entero'));
    expect(medicalNumberError('3,2', type: 'number'), isNull);
    expect(medicalNumberError('abc', type: 'number'), contains('números'));
    expect(medicalNumberError('-1', type: 'integer', minimum: 0),
        contains('negativo'));
  });

  group('pasos', () {
    test('la ✓ depende del estado, no de haber pasado por el paso', () {
      final detail = _detail({
        'informacion_medica': 'completa',
        'embarazo_nacimiento': 'vacia',
        'antecedentes_medicos': 'incompleta',
        'consentimientos': 'incompleta',
        'profesional_salud': 'incompleta',
      });
      expect(medicalCompletedSteps(detail), {1});
    });

    test('el profesional cuenta como hecho con sus tres datos', () {
      final detail = _detail({}, professional: {
        'nombre': 'Dra Demo',
        'especialidad': 'pediatria',
        'telefono': '99998888',
      });
      expect(professionalDataComplete(detail), isTrue);
      expect(medicalCompletedSteps(detail), {7});
    });

    test('se retoma en el primer paso sin completar', () {
      expect(medicalResumeStep(null), 0);
      expect(
          medicalResumeStep(_detail({
            'informacion_medica': 'completa',
            'embarazo_nacimiento': 'completa',
          })),
          2);
      final all = _detail({
        for (final code in medicalSectionCodes) code: 'completa',
        'consentimientos': 'completa',
      }, professional: {
        'nombre': 'A',
        'especialidad': 'b',
        'telefono': '1'
      });
      expect(medicalResumeStep(all), medicalSummaryStep);
      expect(
          medicalResumeStep(_detail({
            for (final code in medicalSectionCodes) code: 'completa',
          })),
          medicalProfessionalStep);
    });
  });

  test('los mensajes de validación tienen inglés', () {
    ContigoLanguage.current.value = 'en';
    addTearDown(() => ContigoLanguage.current.value = 'es');
    final messages = {
      medicalDateError('x')!,
      medicalDateError('2999')!,
      medicalNumberError('x', type: 'number')!,
      medicalNumberError('1.5', type: 'integer')!,
      medicalNumberError('-1', type: 'integer', minimum: 0)!,
    };
    for (final m in messages) {
      expect(ContigoLanguage.translate(m), isNot(m), reason: m);
    }
  });
}
