import 'dart:convert';
import 'dart:io';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/auth/session.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_honduras_page.dart';
import 'package:contigo_frontend/features/coordinador/honduras_rules.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

const _base = 'http://127.0.0.1:3000/api/v1';
const _caseId = '11111111-1111-4111-8111-111111111111';

typedef _Handler = (int, Object?) Function(Map<String, dynamic>? body);

/// Backend falso: responde por "MÉTODO ruta" y guarda cada petición.
class FakeBackend extends http.BaseClient {
  final routes = <String, _Handler>{};
  final requests = <(String, String, Map<String, dynamic>?)>[];

  void on(String method, String path, Object? body, [int status = 200]) =>
      routes['$method $path'] = (_) => (status, body);

  int count(String method, String path) =>
      requests.where((r) => r.$1 == method && r.$2 == path).length;

  Map<String, dynamic>? lastBody(String method, String path) =>
      requests.lastWhere((r) => r.$1 == method && r.$2 == path).$3;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.toString().substring(_base.length);
    final raw = request is http.Request ? request.body : '';
    final body = raw.isEmpty
        ? null
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    requests.add((request.method, path, body));
    final handler = routes['${request.method} $path'];
    final (status, payload) = handler == null
        ? (404, {'codigo': 'NO_ENCONTRADO', 'mensaje': 'Sin ruta: $path'})
        : handler(body);
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(payload))),
      status,
      headers: {'content-type': 'application/json'},
    );
  }
}

class _FakeSession extends Session {
  _FakeSession(this._api);
  final ApiClient _api;
  @override
  ApiClient get api => _api;
}

Map<String, dynamic> _appointment({
  String id = 'cita-1',
  String state = 'programada',
  bool updatable = false,
  String? hour = '09:00',
  String? notes,
}) => {
  'id': id,
  'solicitudId': _caseId,
  'proveedor': {
    'id': 'prov-1',
    'nombre': 'Clínica Ficticia del Valle',
    'tipo': 'clinica',
    'departamento': {'codigo': '08', 'nombre': 'Francisco Morazán'},
    'municipio': null,
    'especialidades': ['ortopedia_pediatrica'],
    'contacto': {'telefono': '+504 0000-0000'},
    'activo': true,
    'notas': null,
  },
  'especialidad': 'ortopedia_pediatrica',
  'fechaCita': '2099-12-20',
  'horaCita': hour,
  'estado': state,
  'observaciones': notes,
  'reemplazaA': null,
  'actualizable': updatable,
  'creadaEn': '2026-12-03T15:20:00.000Z',
  'actualizadaEn': '2026-12-03T15:20:00.000Z',
};

const _specialties = [
  {'codigo': 'ortopedia_pediatrica', 'etiqueta': 'Ortopedia pediátrica'},
  {'codigo': 'cirugia_plastica', 'etiqueta': 'Cirugía plástica'},
];

late FakeBackend backend;
late Session session;

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pumpAndSettle();
}

Future<void> _pumpSection(
  WidgetTester tester,
  Map<String, dynamic> caseData,
  List<Map<String, dynamic>> appointments,
) async {
  backend.on('GET', '/solicitudes/$_caseId/derivaciones-locales', appointments);
  await _pump(
    tester,
    Scaffold(
      body: ListView(
        children: [
          HondurasCaseSection(
            session: session,
            requestId: _caseId,
            caseData: caseData,
          ),
        ],
      ),
    ),
  );
}

/// Abre una pantalla desde un inicio con botón, para que pueda cerrarse con un resultado.
Future<List<Object?>> _openFromHome(WidgetTester tester, Widget page) async {
  final results = <Object?>[];
  await _pump(
    tester,
    Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => page),
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return results;
}

/// Literales sin interpolación de un archivo Dart (incluye los que están dentro de `${...}`).
List<String> _literals(String source) {
  final found = <String>[];
  var i = 0;
  void readString() {
    i++;
    final buffer = StringBuffer();
    var plain = true;
    while (i < source.length && source[i] != "'") {
      final char = source[i];
      if (char == r'\') {
        buffer.write(source[i + 1]);
        i += 2;
      } else if (char == r'$' && source[i + 1] == '{') {
        plain = false;
        i += 2;
        var depth = 1;
        while (depth > 0) {
          if (source[i] == "'") {
            readString();
            continue;
          }
          if (source[i] == '{') depth++;
          if (source[i] == '}') depth--;
          i++;
        }
      } else {
        if (char == r'$') plain = false;
        buffer.write(char);
        i++;
      }
    }
    i++;
    if (plain) found.add(buffer.toString());
  }

  while (i < source.length) {
    if (source.startsWith('//', i)) {
      final end = source.indexOf('\n', i);
      if (end < 0) break;
      i = end;
    } else if (source[i] == "'") {
      readString();
    } else {
      i++;
    }
  }
  return found;
}

void main() {
  setUp(() {
    ContigoLanguage.current.value = 'es';
    backend = FakeBackend();
    session = _FakeSession(ApiClient(baseUrl: _base, client: backend));
    backend.on('GET', '/catalogos/especialidad_medica?idioma=es', _specialties);
  });

  group('sección de ruta en el detalle del caso', () {
    testWidgets('DERIVADA_HN: solo la cita actualizable se gestiona', (
      tester,
    ) async {
      await _pumpSection(
        tester,
        {'estado': 'DERIVADA_HN', 'rutaDecidida': 'HONDURAS'},
        [
          _appointment(updatable: true),
          _appointment(id: 'cita-0', state: 'cancelada'),
        ],
      );

      expect(find.text('Ruta de atención'), findsOneWidget);
      expect(find.text('Gestionar cita'), findsOneWidget);
      expect(find.text('Reprogramar con otro proveedor'), findsOneWidget);
      expect(find.text('Reabrir la evaluación de ruta'), findsOneWidget);
      expect(find.text('Derivar a un proveedor local'), findsNothing);
      expect(find.text('Especialidad: Ortopedia pediátrica'), findsNWidgets(2));
      expect(find.text('Cancelada'), findsOneWidget);
      // El detalle ya trajo el caso: no se vuelve a pedir al abrir.
      expect(backend.count('GET', '/solicitudes/$_caseId'), 0);

      // Reprogramar avisa que la cita vigente se cancela.
      backend.on('GET', '/catalogos/departamentos', []);
      await tester.tap(find.text('Reprogramar con otro proveedor'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('la cita programada actual se cancela'),
        findsOneWidget,
      );
      expect(find.text('Ortopedia pediátrica'), findsOneWidget);
    });

    testWidgets('EN_EVALUACION con ruta Honduras: invita a derivar', (
      tester,
    ) async {
      await _pumpSection(tester, {
        'estado': 'EN_EVALUACION',
        'rutaDecidida': 'HONDURAS',
      }, []);

      expect(find.text('Derivar a un proveedor local'), findsOneWidget);
      expect(find.text('Reabrir la evaluación de ruta'), findsNothing);
      expect(find.text('Gestionar cita'), findsNothing);
      expect(find.text('Ruta decidida: Atención en Honduras'), findsOneWidget);
    });

    testWidgets('DERIVADA_HN sin cita vigente: programar nueva cita', (
      tester,
    ) async {
      await _pumpSection(
        tester,
        {'estado': 'DERIVADA_HN', 'rutaDecidida': 'HONDURAS'},
        [_appointment(state: 'no_asistio')],
      );

      expect(find.text('Programar nueva cita'), findsOneWidget);
      expect(find.text('Gestionar cita'), findsNothing);

      // Sin cita vigente no hay nada que cancelar.
      backend.on('GET', '/catalogos/departamentos', []);
      await tester.tap(find.text('Programar nueva cita'));
      await tester.pumpAndSettle();
      expect(
        find.text('Elige un proveedor local y la fecha de la cita.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('la cita programada actual se cancela'),
        findsNothing,
      );
    });

    testWidgets('ATENDIDA_HN: solo historial, sin acciones', (tester) async {
      await _pumpSection(
        tester,
        {'estado': 'ATENDIDA_HN', 'rutaDecidida': 'HONDURAS'},
        [_appointment(state: 'atendida')],
      );

      expect(find.text('Atendida'), findsOneWidget);
      expect(find.text('Gestionar cita'), findsNothing);
      expect(find.text('Reabrir la evaluación de ruta'), findsNothing);
      expect(find.text('Programar nueva cita'), findsNothing);
    });

    testWidgets('caso sin nada de la ruta: la sección no aparece', (
      tester,
    ) async {
      await _pumpSection(tester, {'estado': 'EN_REVISION'}, []);
      expect(find.text('Ruta de atención'), findsNothing);
    });

    testWidgets('al volver de otra pantalla se lee de nuevo el caso', (
      tester,
    ) async {
      await _pumpSection(tester, {'estado': 'EN_EVALUACION'}, []);
      expect(find.text('Ruta de atención'), findsNothing);

      // Mientras tanto se decidió la ruta Honduras en "Confirmar destino".
      backend.on('GET', '/solicitudes/$_caseId', {
        'estado': 'EN_EVALUACION',
        'rutaDecidida': 'HONDURAS',
      });
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Confirmar destino')),
        ),
      );
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pumpAndSettle();

      expect(find.text('Derivar a un proveedor local'), findsOneWidget);
      expect(backend.count('GET', '/solicitudes/$_caseId'), 1);
    });
  });

  group('reabrir la evaluación', () {
    testWidgets('exige 10 caracteres, confirma y envía el motivo limpio', (
      tester,
    ) async {
      await _pumpSection(
        tester,
        {'estado': 'DERIVADA_HN', 'rutaDecidida': 'HONDURAS'},
        [_appointment(updatable: true)],
      );

      await tester.tap(find.text('Reabrir la evaluación de ruta'));
      await tester.pumpAndSettle();
      FilledButton reopenButton() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Reabrir evaluación'),
      );
      expect(reopenButton().onPressed, isNull);
      expect(
        find.textContaining('la cita programada se cancelará'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'corto');
      await tester.pump();
      expect(reopenButton().onPressed, isNull);
      expect(find.text('Escribe al menos 10 caracteres.'), findsOneWidget);

      // Cerrar el diálogo propio no vuelve a pedir el caso.
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(backend.count('GET', '/solicitudes/$_caseId'), 0);

      backend.on('POST', '/solicitudes/$_caseId/reabrir-evaluacion', {
        'id': _caseId,
        'estado': 'EN_EVALUACION',
        'etapa': 'evaluacion',
        'rutaDecidida': null,
        'paquete': null,
      });
      backend.on('GET', '/solicitudes/$_caseId', {
        'estado': 'EN_EVALUACION',
        'rutaDecidida': null,
      });
      backend.on('GET', '/solicitudes/$_caseId/derivaciones-locales', [
        _appointment(state: 'cancelada'),
      ]);

      await tester.tap(find.text('Reabrir la evaluación de ruta'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        '  La familia pidió otra ruta  ',
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Reabrir evaluación'));
      await tester.pumpAndSettle();

      expect(
        backend.lastBody('POST', '/solicitudes/$_caseId/reabrir-evaluacion'),
        {'motivo': 'La familia pidió otra ruta'},
      );
      expect(
        find.text('Estado actualizado del caso: En evaluación'),
        findsOneWidget,
      );
      expect(find.text('Reabrir la evaluación de ruta'), findsNothing);
      expect(find.text('Gestionar cita'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('gestionar una cita', () {
    testWidgets('cancelar y volver a evaluación pide confirmación', (
      tester,
    ) async {
      backend.on('PATCH', '/derivaciones-locales/cita-1', {
        'derivacion': _appointment(state: 'cancelada'),
        'solicitud': {'id': _caseId, 'estado': 'EN_EVALUACION'},
      });
      final results = await _openFromHome(
        tester,
        CoordinatorHondurasAppointmentPage(
          session: session,
          appointment: _appointment(updatable: true),
          specialties: _specialties,
        ),
      );

      final backToEvaluation = find.widgetWithText(
        CheckboxListTile,
        'Volver a evaluar la ruta',
      );
      expect(
        tester.widget<CheckboxListTile>(backToEvaluation).onChanged,
        isNull,
      );
      await tester.tap(find.text('Cancelada'));
      await tester.pump();
      await tester.tap(backToEvaluation);
      await tester.pump();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Registrar resultado'),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('¿Cancelar esta cita y volver a evaluar'),
        findsOneWidget,
      );
      expect(backend.count('PATCH', '/derivaciones-locales/cita-1'), 0);
      await tester.tap(find.widgetWithText(FilledButton, 'Cancelar la cita'));
      await tester.pumpAndSettle();

      expect(backend.lastBody('PATCH', '/derivaciones-locales/cita-1'), {
        'estado': 'cancelada',
        'volverAEvaluacion': true,
      });
      expect(results, [true]);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('quitar la hora envía null y no envía el estado', (
      tester,
    ) async {
      backend.on('PATCH', '/derivaciones-locales/cita-1', {
        'derivacion': _appointment(hour: null),
        'solicitud': {'id': _caseId, 'estado': 'DERIVADA_HN'},
      });
      await _openFromHome(
        tester,
        CoordinatorHondurasAppointmentPage(
          session: session,
          appointment: _appointment(updatable: true),
        ),
      );

      await tester.tap(find.byTooltip('Quitar la hora'));
      await tester.pump();
      await tester.tap(find.text('Guardar cambios de la cita'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('La familia recibirá un aviso'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar cambios'));
      await tester.pumpAndSettle();

      expect(backend.lastBody('PATCH', '/derivaciones-locales/cita-1'), {
        'horaCita': null,
      });
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('un 409 del backend se muestra en lenguaje claro', (
      tester,
    ) async {
      backend.on('PATCH', '/derivaciones-locales/cita-1', {
        'codigo': 'DERIVACION_NO_VIGENTE',
        'mensaje': 'Esa cita fue reemplazada',
      }, 409);
      final results = await _openFromHome(
        tester,
        CoordinatorHondurasAppointmentPage(
          session: session,
          appointment: _appointment(updatable: true),
        ),
      );

      await tester.tap(
        find.widgetWithText(FilledButton, 'Registrar resultado'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Registrar resultado').last,
      );
      await tester.pumpAndSettle();

      expect(backend.lastBody('PATCH', '/derivaciones-locales/cita-1'), {
        'estado': 'atendida',
      });
      expect(
        find.text(
          'Esta cita ya fue reemplazada o el caso ya no está derivado. Actualiza la información.',
        ),
        findsOneWidget,
      );
      expect(results, isEmpty);
    });
  });

  group('derivar a un proveedor local', () {
    testWidgets('arma el cuerpo con especialidad, proveedor, fecha y hora', (
      tester,
    ) async {
      backend.on('GET', '/catalogos/departamentos', [
        {'codigo': '08', 'nombre': 'Francisco Morazán'},
        {'codigo': '05', 'nombre': 'Cortés'},
      ]);
      final provider = _appointment()['proveedor'];
      backend.on(
        'GET',
        '/proveedores-locales?especialidad=ortopedia_pediatrica',
        [provider],
      );
      backend.on(
        'GET',
        '/proveedores-locales?especialidad=ortopedia_pediatrica&departamento=08',
        [provider],
      );
      backend.on('POST', '/solicitudes/$_caseId/derivaciones-locales', {
        'derivacion': _appointment(),
        'solicitud': {'id': _caseId, 'estado': 'DERIVADA_HN'},
      }, 201);
      final results = await _openFromHome(
        tester,
        CoordinatorHondurasReferralPage(session: session, requestId: _caseId),
      );

      expect(find.textContaining('No es un diagnóstico'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ortopedia pediátrica').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Francisco Morazán').last);
      await tester.pumpAndSettle();
      expect(
        backend.count(
          'GET',
          '/proveedores-locales?especialidad=ortopedia_pediatrica&departamento=08',
        ),
        1,
      );

      // Sin proveedor ni fecha no se envía nada.
      await tester.tap(find.text('Derivar y programar la cita'));
      await tester.pumpAndSettle();
      expect(
        backend.count('POST', '/solicitudes/$_caseId/derivaciones-locales'),
        0,
      );

      await tester.tap(find.text('Clínica Ficticia del Valle'));
      await tester.pump();
      await tester.tap(find.text('Elegir la fecha de la cita'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agregar hora (opcional)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Observaciones para la cita (opcional)'),
        ' Llevar estudios previos ',
      );
      await tester.tap(find.text('Derivar y programar la cita'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('la familia recibirá un aviso'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Derivar'));
      await tester.pumpAndSettle();

      final today = HondurasRules.isoDate(DateTime.now());
      expect(
        backend.lastBody('POST', '/solicitudes/$_caseId/derivaciones-locales'),
        {
          'proveedorId': 'prov-1',
          'especialidad': 'ortopedia_pediatrica',
          'fechaCita': today,
          'horaCita': '08:00',
          'observaciones': 'Llevar estudios previos',
        },
      );
      expect(results, [true]);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('el siguiente paso de "Confirmar destino" abre la derivación', (
      tester,
    ) async {
      backend.on('GET', '/catalogos/departamentos', []);
      await _pump(
        tester,
        Scaffold(
          body: HondurasDecisionNextStep(session: session, requestId: _caseId),
        ),
      );
      await tester.tap(find.text('Programar cita con un proveedor local'));
      await tester.pumpAndSettle();
      expect(find.text('Derivar a atención en Honduras'), findsOneWidget);
    });
  });

  group('traducciones', () {
    tearDown(() => ContigoLanguage.current.value = 'es');

    test('todos los textos visibles de la ruta Honduras tienen inglés', () {
      final source = File(
        'lib/features/coordinador/coordinator_honduras_page.dart',
      ).readAsStringSync();
      final visible = _literals(source)
          .where(
            (text) =>
                RegExp(r'^[A-ZÁÉÍÓÚÑ¿]').hasMatch(text) &&
                !RegExp(r'^[A-Z_]+$').hasMatch(text),
          )
          .toSet();
      final fromRules = {
        for (final route in ['HONDURAS', 'MEXICO', 'INTERNACIONAL', null])
          HondurasRules.routeLabel(route),
        for (final state in [
          'EN_EVALUACION',
          'DERIVADA_HN',
          'ATENDIDA_HN',
          'PAQUETE_EXTERIOR',
          'DENEGADA',
        ]) ...[
          HondurasRules.caseStateLabel(state),
          HondurasRules.reopenWarning(state),
          HondurasRules.stageExplanation(state, 'HONDURAS', true),
          HondurasRules.stageExplanation(state, 'HONDURAS', false),
          HondurasRules.stageExplanation(state, null, false),
        ],
        for (final status in [
          'programada',
          'atendida',
          'no_asistio',
          'cancelada',
        ])
          HondurasRules.appointmentStatusLabel(status),
        for (final type in [
          'hospital_publico',
          'hospital_privado',
          'clinica',
          'jornada_medica',
        ])
          HondurasRules.providerTypeLabel(type),
        for (final outcome in HondurasRules.outcomes) ...[
          HondurasRules.outcomeConfirmation(outcome, true),
          HondurasRules.outcomeConfirmation(outcome, false),
        ],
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
        ])
          HondurasRules.errorMessage(code, ''),
      };
      expect(visible.length, greaterThan(60));
      ContigoLanguage.current.value = 'en';
      final missing = [
        for (final text in {...visible, ...fromRules})
          if (ContigoLanguage.translate(text) == text) text,
      ];
      expect(missing, isEmpty);
    });

    test('la ruta y la cita se traducen sin presentarse como diagnóstico', () {
      ContigoLanguage.current.value = 'en';
      expect(
        ContigoLanguage.translate('Derivar a un proveedor local'),
        'Refer to a local provider',
      );
      expect(ContigoLanguage.translate('No asistió'), 'Did not attend');
      final notice = ContigoLanguage.translate(
        'La derivación coordina una cita con un proveedor local. No es un diagnóstico ni una promesa de tratamiento.',
      );
      expect(notice, contains('not a diagnosis'));
    });
  });
}
