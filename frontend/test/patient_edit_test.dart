import 'dart:convert';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/auth/session.dart';
import 'package:contigo_frontend/features/pacientes/patient_detail_page.dart';
import 'package:contigo_frontend/features/pacientes/patient_edit_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeSession extends Session {
  _FakeSession(this.api);
  @override
  // ignore: overridden_fields
  final ApiClient api;
}

final _nino = <String, dynamic>{
  'id': 'p1',
  'nombres': 'Ana',
  'apellidoPaterno': 'López',
  'apellidoMaterno': 'Mejía',
  'nombreCompleto': 'Ana López Mejía',
  'fechaNacimiento': '2018-03-05',
  'sexo': 'femenino',
  'direccion': 'Col. Centro',
  'departamento': {'codigo': '08', 'nombre': 'Francisco Morazán'},
  'municipio': {'codigo': '0801', 'nombre': 'Distrito Central'},
  'tutores': [],
};

Map<String, dynamic> _cambios({
  String names = 'Ana',
  String father = 'López',
  String mother = 'Mejía',
  String birth = '2018-03-05',
  String sex = 'femenino',
  String? department = '08',
  String? town = '0801',
  String address = 'Col. Centro',
}) => patientChanges(
  _nino,
  names: names,
  fatherSurname: father,
  motherSurname: mother,
  birthDate: birth,
  sex: sex,
  department: department,
  town: town,
  address: address,
);

/// Sesión falsa: catálogos fijos; PATCH responde con [patch] y guarda el cuerpo.
_FakeSession _sesion(
  List<Map<String, dynamic>> enviados, {
  http.Response Function()? patch,
}) {
  final client = MockClient((request) async {
    final path = request.url.path.replaceFirst('/api/v1', '');
    if (request.method == 'PATCH') {
      enviados.add(jsonDecode(request.body) as Map<String, dynamic>);
      return patch?.call() ?? _json(_nino);
    }
    return _json(switch (path) {
      '/catalogos/departamentos' => [
        {'codigo': '08', 'nombre': 'Francisco Morazán'},
        {'codigo': '05', 'nombre': 'Cortés'},
      ],
      '/catalogos/departamentos/08/municipios' => [
        {'codigo': '0801', 'nombre': 'Distrito Central'},
      ],
      '/pacientes/p1' => _nino,
      _ => [],
    });
  });
  return _FakeSession(ApiClient(
    baseUrl: 'http://127.0.0.1:3000/api/v1',
    client: client,
    allowInsecureDevelopment: true,
  ));
}

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<void> _abrir(WidgetTester tester, Widget page) async {
  await tester.binding.setSurfaceSize(const Size(390, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(home: page));
  await tester.pumpAndSettle();
}

void main() {
  group('patientChanges', () {
    test('sin cambios no envía nada', () => expect(_cambios(), isEmpty));

    test('solo envía lo que cambió, sin espacios de más', () {
      expect(_cambios(names: ' Ana María ', sex: 'masculino'), {
        'nombres': 'Ana María',
        'sexo': 'masculino',
      });
    });

    test('el municipio viaja con su departamento', () {
      expect(_cambios(department: '05', town: '0501'), {
        'departamentoCodigo': '05',
        'municipioCodigo': '0501',
      });
    });

    test('un texto opcional vacío viaja como null', () {
      expect(_cambios(mother: '  '), {'apellidoMaterno': null});
    });
  });

  testWidgets('editar: muestra los datos actuales y guarda solo lo cambiado',
      (tester) async {
    final enviados = <Map<String, dynamic>>[];
    await _abrir(
      tester,
      PatientEditPage(session: _sesion(enviados), patient: _nino),
    );
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Distrito Central'), findsOneWidget);
    expect(find.text('Nacimiento: 5/3/2018'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Ana'), 'Ana María');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(enviados, [
      {'nombres': 'Ana María'},
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editar: sin cambios avisa y no llama al servidor',
      (tester) async {
    final enviados = <Map<String, dynamic>>[];
    await _abrir(
      tester,
      PatientEditPage(session: _sesion(enviados), patient: _nino),
    );
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(enviados, isEmpty);
    expect(find.text('No hay cambios para guardar.'), findsOneWidget);
  });

  testWidgets('editar: si ya está en revisión explica y bloquea el formulario',
      (tester) async {
    final enviados = <Map<String, dynamic>>[];
    await _abrir(
      tester,
      PatientEditPage(
        session: _sesion(
          enviados,
          patch: () => _json({
            'codigo': 'PACIENTE_EDICION_BLOQUEADA',
            'mensaje': 'Los datos del niño ya están en revisión',
          }, 409),
        ),
        patient: _nino,
      ),
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Ana'), 'Anita');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ya están en revisión y no se pueden cambiar'),
        findsOneWidget);
    final guardar = tester.widget<ButtonStyleButton>(find.ancestor(
        of: find.text('Guardar cambios'),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));
    expect(guardar.onPressed, isNull);
  });

  testWidgets('detalle: «Editar datos» abre el formulario y vuelve actualizado',
      (tester) async {
    final enviados = <Map<String, dynamic>>[];
    await _abrir(
      tester,
      PatientDetailPage(
        session: _sesion(enviados),
        patientId: 'p1',
        initialName: 'Ana',
      ),
    );
    await tester.tap(find.byKey(const ValueKey('edit_patient')));
    await tester.pumpAndSettle();
    expect(find.text('Editar datos del niño o niña'), findsWidgets);
    await tester.enterText(find.widgetWithText(TextFormField, 'Col. Centro'),
        'Col. Kennedy');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(enviados, [
      {'direccion': 'Col. Kennedy'},
    ]);
    expect(find.text('Datos del niño o niña actualizados'), findsOneWidget);
  });
}
