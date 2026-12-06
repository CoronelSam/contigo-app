import 'package:contigo_frontend/features/coordinador/honduras_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fechas y horas', () {
    test('la fecha de la cita viaja como YYYY-MM-DD', () {
      expect(HondurasRules.isoDate(DateTime(2026, 1, 5)), '2026-01-05');
      expect(
        HondurasRules.isoDate(DateTime(2026, 12, 20, 23, 59)),
        '2026-12-20',
      );
    });

    test('la hora viaja como HH:MM de 24 horas', () {
      expect(HondurasRules.hourMinute(8, 5), '08:05');
      expect(HondurasRules.hourMinute(17, 30), '17:30');
      expect(HondurasRules.parseHour('09:00'), (hour: 9, minute: 0));
      expect(HondurasRules.parseHour('23:59'), (hour: 23, minute: 59));
      expect(HondurasRules.parseHour('8:30'), isNull);
      expect(HondurasRules.parseHour('24:00'), isNull);
      expect(HondurasRules.parseHour(null), isNull);
    });

    test('lee fechas válidas y rechaza las imposibles', () {
      expect(HondurasRules.parseIsoDate('2026-12-20'), DateTime(2026, 12, 20));
      expect(HondurasRules.parseIsoDate('2026-02-30'), isNull);
      expect(HondurasRules.parseIsoDate('20/12/2026'), isNull);
    });

    test('una fecha anterior a hoy es pasada; hoy no', () {
      final today = DateTime(2026, 12, 6, 18);
      expect(HondurasRules.isPastDate(DateTime(2026, 12, 5), today), isTrue);
      expect(HondurasRules.isPastDate(DateTime(2026, 12, 6), today), isFalse);
      expect(HondurasRules.isPastDate(DateTime(2027, 1, 1), today), isFalse);
    });
  });

  group('estado del caso', () {
    test('la primera derivación exige EN_EVALUACION con ruta HONDURAS', () {
      expect(
        HondurasRules.canCreateReferral('EN_EVALUACION', 'HONDURAS'),
        isTrue,
      );
      expect(HondurasRules.canCreateReferral('EN_EVALUACION', null), isFalse);
      expect(
        HondurasRules.canCreateReferral('EN_EVALUACION', 'MEXICO'),
        isFalse,
      );
      expect(
        HondurasRules.canCreateReferral('DERIVADA_HN', 'HONDURAS'),
        isFalse,
      );
    });

    test('una nueva cita (reprogramar) solo en DERIVADA_HN', () {
      expect(HondurasRules.canScheduleNewAppointment('DERIVADA_HN'), isTrue);
      expect(HondurasRules.canScheduleNewAppointment('EN_EVALUACION'), isFalse);
      expect(HondurasRules.canScheduleNewAppointment('ATENDIDA_HN'), isFalse);
    });

    test('se reabre desde PAQUETE_EXTERIOR, DERIVADA_HN o DENEGADA', () {
      for (final state in ['PAQUETE_EXTERIOR', 'DERIVADA_HN', 'DENEGADA']) {
        expect(HondurasRules.canReopen(state), isTrue, reason: state);
      }
      for (final state in [
        'EN_EVALUACION',
        'ATENDIDA_HN',
        'ACEPTADA',
        'ENVIADA',
        'EN_REVISION',
      ]) {
        expect(HondurasRules.canReopen(state), isFalse, reason: state);
      }
    });

    test('la sección aparece solo si tiene algo que mostrar', () {
      expect(
        HondurasRules.showsSection('EN_EVALUACION', 'HONDURAS', 0),
        isTrue,
      );
      expect(HondurasRules.showsSection('DERIVADA_HN', 'HONDURAS', 0), isTrue);
      expect(HondurasRules.showsSection('ATENDIDA_HN', 'HONDURAS', 1), isTrue);
      expect(
        HondurasRules.showsSection('DENEGADA', 'INTERNACIONAL', 0),
        isTrue,
      );
      expect(HondurasRules.showsSection('EN_EVALUACION', null, 2), isTrue);
      expect(HondurasRules.showsSection('EN_EVALUACION', null, 0), isFalse);
      expect(HondurasRules.showsSection('EN_REVISION', null, 0), isFalse);
      expect(HondurasRules.showsSection('ENVIADA', 'MEXICO', 0), isFalse);
    });
  });

  group('acciones de una cita', () {
    test('solo una cita actualizable muestra acciones', () {
      expect(HondurasRules.appointmentActions({'actualizable': true}), [
        'cambiar_cita',
        'atendida',
        'no_asistio',
        'cancelada',
      ]);
      expect(
        HondurasRules.appointmentActions({'actualizable': false}),
        isEmpty,
      );
      expect(
        HondurasRules.appointmentActions({'estado': 'programada'}),
        isEmpty,
      );
    });

    test('elige la cita actualizable aunque no sea la primera', () {
      final citas = [
        {'id': 'a', 'actualizable': false},
        {'id': 'b', 'actualizable': true},
      ];
      expect(HondurasRules.updatableAppointment(citas)?['id'], 'b');
      expect(HondurasRules.updatableAppointment([citas.first]), isNull);
    });

    test('volver a evaluación solo con no_asistio o cancelada', () {
      expect(HondurasRules.allowsBackToEvaluation('no_asistio'), isTrue);
      expect(HondurasRules.allowsBackToEvaluation('cancelada'), isTrue);
      expect(HondurasRules.allowsBackToEvaluation('atendida'), isFalse);
    });
  });

  group('cuerpos de las peticiones', () {
    test('filtros de proveedores con especialidad y departamento', () {
      expect(HondurasRules.providersPath(), '/proveedores-locales');
      expect(
        HondurasRules.providersPath(specialty: 'ortopedia_pediatrica'),
        '/proveedores-locales?especialidad=ortopedia_pediatrica',
      );
      expect(
        HondurasRules.providersPath(
          specialty: 'cirugia_plastica',
          department: '05',
        ),
        '/proveedores-locales?especialidad=cirugia_plastica&departamento=05',
      );
      expect(
        HondurasRules.providersPath(specialty: '', department: ''),
        '/proveedores-locales',
      );
    });

    test('derivación con y sin hora ni observaciones', () {
      expect(
        HondurasRules.referralPayload(
          providerId: 'p1',
          specialty: 'ortopedia_pediatrica',
          date: DateTime(2026, 12, 20),
        ),
        {
          'proveedorId': 'p1',
          'especialidad': 'ortopedia_pediatrica',
          'fechaCita': '2026-12-20',
        },
      );
      expect(
        HondurasRules.referralPayload(
          providerId: 'p1',
          specialty: 'ortopedia_pediatrica',
          date: DateTime(2026, 12, 20),
          hour: '08:30',
          notes: '  Llevar radiografías  ',
        ),
        {
          'proveedorId': 'p1',
          'especialidad': 'ortopedia_pediatrica',
          'fechaCita': '2026-12-20',
          'horaCita': '08:30',
          'observaciones': 'Llevar radiografías',
        },
      );
      expect(
        HondurasRules.referralPayload(
          providerId: 'p1',
          specialty: 'x',
          date: DateTime(2026, 12, 20),
          notes: '   ',
        ).containsKey('observaciones'),
        isFalse,
      );
    });

    test('resultado: volverAEvaluacion solo con no_asistio o cancelada', () {
      expect(HondurasRules.outcomePayload('atendida'), {'estado': 'atendida'});
      expect(HondurasRules.outcomePayload('atendida', backToEvaluation: true), {
        'estado': 'atendida',
      });
      expect(HondurasRules.outcomePayload('no_asistio'), {
        'estado': 'no_asistio',
      });
      expect(
        HondurasRules.outcomePayload('cancelada', backToEvaluation: true),
        {'estado': 'cancelada', 'volverAEvaluacion': true},
      );
      expect(
        () => HondurasRules.outcomePayload('programada'),
        throwsArgumentError,
      );
    });

    test('resultado: las observaciones solo viajan si cambiaron', () {
      expect(
        HondurasRules.outcomePayload(
          'no_asistio',
          notes: 'Cita previa',
          previousNotes: 'Cita previa',
        ),
        {'estado': 'no_asistio'},
      );
      expect(
        HondurasRules.outcomePayload(
          'no_asistio',
          notes: ' La familia avisó ',
          previousNotes: null,
        ),
        {'estado': 'no_asistio', 'observaciones': 'La familia avisó'},
      );
      expect(
        HondurasRules.outcomePayload(
          'cancelada',
          notes: '',
          previousNotes: 'Algo',
        ),
        {'estado': 'cancelada', 'observaciones': null},
      );
    });

    test('cambio de cita: solo lo que cambió y nunca el estado', () {
      final date = DateTime(2026, 12, 20);
      expect(
        HondurasRules.changePayload(
          date: date,
          hour: '09:00',
          notes: 'Igual',
          previousDate: '2026-12-20',
          previousHour: '09:00',
          previousNotes: 'Igual',
        ),
        isEmpty,
      );
      final moved = HondurasRules.changePayload(
        date: DateTime(2026, 12, 22),
        hour: '10:15',
        previousDate: '2026-12-20',
        previousHour: '09:00',
      );
      expect(moved, {'fechaCita': '2026-12-22', 'horaCita': '10:15'});
      expect(moved.containsKey('estado'), isFalse);
      expect(HondurasRules.changesSchedule(moved), isTrue);
    });

    test('cambio de cita: quitar la hora envía null', () {
      expect(
        HondurasRules.changePayload(
          date: DateTime(2026, 12, 20),
          hour: null,
          previousDate: '2026-12-20',
          previousHour: '09:00',
        ),
        {'horaCita': null},
      );
      expect(
        HondurasRules.changePayload(
          date: DateTime(2026, 12, 20),
          hour: null,
          previousDate: '2026-12-20',
          previousHour: null,
        ),
        isEmpty,
      );
    });

    test('cambio solo de observaciones no avisa a la familia', () {
      final payload = HondurasRules.changePayload(
        date: DateTime(2026, 12, 20),
        hour: '09:00',
        notes: 'Nueva nota',
        previousDate: '2026-12-20',
        previousHour: '09:00',
        previousNotes: null,
      );
      expect(payload, {'observaciones': 'Nueva nota'});
      expect(HondurasRules.changesSchedule(payload), isFalse);
    });

    test(
      'el motivo de reapertura exige 10 caracteres sin espacios sobrantes',
      () {
        expect(HondurasRules.isValidReason('corto'), isFalse);
        expect(HondurasRules.isValidReason('   123456789   '), isFalse);
        expect(HondurasRules.isValidReason('1234567890'), isTrue);
        expect(HondurasRules.isValidReason('x' * 2001), isFalse);
        expect(HondurasRules.reopenPayload('  La familia no pudo asistir  '), {
          'motivo': 'La familia no pudo asistir',
        });
        expect(() => HondurasRules.reopenPayload('corto'), throwsArgumentError);
      },
    );
  });

  group('textos', () {
    test('los errores del backend tienen un mensaje claro', () {
      for (final code in [
        'DERIVACION_SIN_RUTA_HONDURAS',
        'DERIVACION_NO_PERMITIDA',
        'DERIVACION_PROVEEDOR_INVALIDO',
        'DERIVACION_FECHA_PASADA',
        'DERIVACION_REQUISITOS_PENDIENTES',
        'DERIVACION_NO_VIGENTE',
        'DERIVACION_ESTADO_INVALIDO',
        'SOLICITUD_TRANSICION_INVALIDA',
        'VALIDACION',
        'NO_ENCONTRADO',
        'SIN_PERMISO',
      ]) {
        expect(
          HondurasRules.errorMessage(code, 'servidor'),
          isNot('servidor'),
          reason: code,
        );
      }
      expect(
        HondurasRules.errorMessage('OTRO', 'Mensaje del servidor'),
        'Mensaje del servidor',
      );
      expect(HondurasRules.errorMessage(null, 'Sin conexión'), 'Sin conexión');
    });

    test('la especialidad se muestra con la etiqueta del catálogo', () {
      final catalog = [
        {'codigo': 'ortopedia_pediatrica', 'etiqueta': 'Ortopedia pediátrica'},
      ];
      expect(
        HondurasRules.specialtyLabel('ortopedia_pediatrica', catalog),
        'Ortopedia pediátrica',
      );
      expect(
        HondurasRules.specialtyLabel('cirugia_columna', catalog),
        'cirugia columna',
      );
    });

    test('ningún texto presenta la ruta como diagnóstico', () {
      final texts = [
        for (final state in [
          'EN_EVALUACION',
          'DERIVADA_HN',
          'ATENDIDA_HN',
          'PAQUETE_EXTERIOR',
          'DENEGADA',
        ]) ...[
          HondurasRules.stageExplanation(state, 'HONDURAS', true),
          HondurasRules.stageExplanation(state, 'HONDURAS', false),
          HondurasRules.reopenWarning(state),
        ],
        for (final outcome in HondurasRules.outcomes) ...[
          HondurasRules.outcomeConfirmation(outcome, true),
          HondurasRules.outcomeConfirmation(outcome, false),
        ],
      ];
      for (final text in texts) {
        expect(text.toLowerCase(), isNot(contains('diagnóstico')));
        expect(text.toLowerCase(), isNot(contains('aceptado por shriners')));
      }
    });
  });
}
