import 'dart:convert';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/auth/session.dart';
import 'package:contigo_frontend/core/widgets/ui.dart';
import 'package:contigo_frontend/features/admin/admin_config_values.dart';
import 'package:contigo_frontend/features/admin/admin_flow.dart';
import 'package:contigo_frontend/features/admin/admin_real_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Pruebas de los hallazgos de REPORTE_PRUEBAS_ADMIN_MOVIL.md, en el ancho de un
/// iPhone 13 Pro (390 pt).

class _FakeSession extends Session {
  _FakeSession(this.api);
  @override
  // ignore: overridden_fields
  final ApiClient api;
}

_FakeSession _sesion(Object? Function(String ruta) responder) {
  final client = MockClient((request) async => http.Response(
        jsonEncode(responder(request.url.path.replaceFirst('/api/v1', ''))),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ));
  return _FakeSession(ApiClient(
    baseUrl: 'http://127.0.0.1:3000/api/v1',
    client: client,
    allowInsecureDevelopment: true,
  ));
}

Object? _respuestas(String ruta) => switch (ruta) {
      '/admin/resumen' => {
          'usuarios': {'total': 6},
          'solicitudes': {'total': 6},
          'documentosProcesados': 0,
          'sistema': {'estado': 'Operativo'},
          'actividad': [],
        },
      '/admin/usuarios' => {
          'datos': [],
          'paginacion': {'total': 0}
        },
      '/admin/reportes' => {
          'desde': '2026-01-01',
          'hasta': '2026-12-06',
          'casosPorMes': [
            for (var m = 1; m <= 12; m++)
              {
                'mes': '2026-${'$m'.padLeft(2, '0')}',
                'creados': m == 12 ? 6 : 0,
                'cerrados': 0,
              }
          ],
          'precisionOcr': {},
          'tiempoHastaDecision': {'promedioDias': 3.5},
          'rutas': {'honduras': 1, 'mexico': 0, 'internacional': 1},
        },
      _ => [],
    };

Future<void> _abrirMovil(WidgetTester tester, Widget page,
    {double textScale = 1}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
          data: MediaQueryData(
              size: const Size(390, 844),
              textScaler: TextScaler.linear(textScale)),
          child: page)));
  await tester.pumpAndSettle();
}

void main() {
  for (final escala in [1.0, 1.3]) {
    testWidgets('panel: las tarjetas no desbordan a 390 pt (texto ×$escala)',
        (tester) async {
      await _abrirMovil(
          tester, AdminHomePage(session: _sesion(_respuestas)),
          textScale: escala);
      expect(tester.takeException(), isNull);
      expect(find.text('Usuarios registrados'), findsOneWidget);
    });
  }

  testWidgets('panel: la barra inferior cambia de pestaña sin abrir página',
      (tester) async {
    await _abrirMovil(tester, AdminHomePage(session: _sesion(_respuestas)));
    await tester.tap(find.text('Usuarios').last);
    await tester.pumpAndSettle();
    expect(find.text('Administración de usuarios'), findsOneWidget);
    // Sigue la barra y no hay flecha de regreso.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);

    await tester.tap(find.text('Inicio').last);
    await tester.pumpAndSettle();
    expect(find.text('Usuarios registrados'), findsOneWidget);
  });

  testWidgets('ContigoScaffold muestra su título', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: ContigoScaffold(title: 'Roles y permisos', child: SizedBox())));
    expect(find.text('Roles y permisos'), findsOneWidget);
  });

  testWidgets('reportes: los 12 meses caben sin deslizar y diciembre se ve',
      (tester) async {
    await _abrirMovil(
        tester, RealAdminReportsPage(session: _sesion(_respuestas)));
    expect(tester.takeException(), isNull);
    final chart = find.byType(AdminMonthlyCasesChart);
    expect(chart, findsOneWidget);
    expect(
        find.descendant(
            of: chart, matching: find.byType(SingleChildScrollView)),
        findsNothing);
    final dic = tester.getRect(
        find.descendant(of: chart, matching: find.text('12')).last);
    expect(dic.right, lessThanOrEqualTo(390));
  });

  testWidgets('reportes: con más meses de los que caben, arranca al final',
      (tester) async {
    final meses = [
      for (var i = 0; i < 24; i++)
        {
          'mes': '${2025 + i ~/ 12}-${'${i % 12 + 1}'.padLeft(2, '0')}',
          'creados': i
        }
    ];
    await _abrirMovil(
        tester,
        Scaffold(
            body: SizedBox(
                width: 300, child: AdminMonthlyCasesChart(months: meses))));
    final scroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView));
    final position = scroll.controller!.position;
    expect(position.pixels, position.maxScrollExtent);
    expect(find.text('12/26'), findsOneWidget);
  });

  test('configuración: artículos y contactos se resumen sin JSON crudo', () {
    final articulos = adminConfigPreview(adminConfigSpecs['ayuda.articulos']!, {
      'es': [{}, {}, {}],
      'en': [{}],
    });
    expect(articulos, '3 artículos en español, 1 artículo en inglés');
    final contactos =
        adminConfigPreview(adminConfigSpecs['contactos.oficiales']!, {
      'organizacion': 'Org',
      'telefono': '+504 1',
      'correo': 'a@b.test',
      'horario': {'es': 'x', 'en': 'y'},
    });
    expect(contactos, 'Org · +504 1 · a@b.test');
  });

  testWidgets('usuarios: cancelar Invitar tras escribir no truena',
      (tester) async {
    await _abrirMovil(
        tester, RealAdminUsersPage(session: _sesion(_respuestas)));
    await tester.tap(find.text('Invitar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'a@b.test');
    await tester.pump();
    await tester.tap(find.text('Cancelar').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Invitar personal'), findsNothing);
  });

  testWidgets('reportes: con texto ×1.3 las tarjetas no desbordan',
      (tester) async {
    await _abrirMovil(
        tester, RealAdminReportsPage(session: _sesion(_respuestas)),
        textScale: 1.3);
    expect(tester.takeException(), isNull);
    // Las dos tarjetas de cada fila miden lo mismo.
    final tiempo = tester.getSize(find.ancestor(
        of: find.text('Tiempo hasta decisión'), matching: find.byType(Card)));
    final ocr = tester.getSize(find.ancestor(
        of: find.text('Precisión del OCR'), matching: find.byType(Card)));
    expect(tiempo.height, ocr.height);
  });
}
