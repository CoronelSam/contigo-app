import 'dart:convert';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/auth/session.dart';
import 'package:contigo_frontend/features/admin/admin_configuration_page.dart';
import 'package:contigo_frontend/features/admin/admin_document_type_template.dart';
import 'package:contigo_frontend/features/admin/admin_route_rules_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Sesión de prueba con un cliente HTTP simulado (sin red ni almacenamiento).
class _FakeSession extends Session {
  _FakeSession(this.api);
  @override
  // ignore: overridden_fields
  final ApiClient api;
}

class _Llamada {
  final String metodo, ruta;
  final dynamic cuerpo;
  _Llamada(this.metodo, this.ruta, this.cuerpo);
}

({_FakeSession session, List<_Llamada> llamadas}) _sesion(
  Object? Function(http.Request request) responder,
) {
  final llamadas = <_Llamada>[];
  final client = MockClient((request) async {
    llamadas.add(
      _Llamada(
        request.method,
        request.url.path.replaceFirst('/api/v1', '') +
            (request.url.hasQuery ? '?${request.url.query}' : ''),
        request.body.isEmpty ? null : jsonDecode(request.body),
      ),
    );
    return http.Response(
      jsonEncode(responder(request)),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
  final api = ApiClient(
    baseUrl: 'http://127.0.0.1:3000/api/v1',
    client: client,
    allowInsecureDevelopment: true,
  );
  return (session: _FakeSession(api), llamadas: llamadas);
}

Future<void> _abrir(WidgetTester tester, Widget page) async {
  await tester.binding.setSurfaceSize(const Size(900, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(home: page));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'reglas de ruta: activar una versión pide confirmación',
    (tester) async {
      final regla = {
        'id': '11111111-1111-4111-8111-111111111111',
        'version': 2,
        'nombre': 'regla_ficticia',
        'prioridad': 10,
        'condicion': {
          '>': [
            {'var': 'proveedoresLocalesEnDepartamento'},
            0,
          ],
        },
        'rutaSugerida': 'HONDURAS',
        'motivoEs': 'Motivo ficticio',
        'motivoEn': 'Fictitious reason',
        'activa': false,
      };
      Map<String, dynamic> lista(int activa) => {
        'versiones': [
          {'version': 1, 'activa': activa == 1, 'reglas': 2, 'usada': true},
          {'version': 2, 'activa': activa == 2, 'reglas': 1, 'usada': false},
        ],
        'version': 2,
        'hechosDisponibles': ['proveedoresLocalesEnDepartamento'],
        'reglas': [regla],
      };
      final s = _sesion((r) => r.method == 'POST' ? lista(2) : lista(1));
      await _abrir(tester, AdminRouteRulesPage(session: s.session));

      expect(find.text('regla_ficticia'), findsOneWidget);
      expect(
        find.text(
          'Esta versión no está activa: sus reglas no se usan hasta activarla.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Activar esta versión'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Activar'),
        ),
      );
      await tester.pumpAndSettle();

      final activar = s.llamadas.where((l) => l.metodo == 'POST').single;
      expect(activar.ruta, '/admin/reglas-ruta/versiones/2/activar');
      expect(find.text('Activar esta versión'), findsNothing);
    },
  );

  testWidgets('configuración: valida el número antes de enviar el PATCH', (
    tester,
  ) async {
    final s = _sesion((r) => {'clave': 'ocr.umbral_confianza', 'valor': 0.7});
    await _abrir(
      tester,
      AdminConfigEditorPage(
        session: s.session,
        item: const {
          'clave': 'ocr.umbral_confianza',
          'valor': 0.8,
          'descripcion': null,
          'actualizadoPor': null,
          'actualizadoEn': null,
        },
      ),
    );

    await tester.enterText(find.byType(TextField), '1.5');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('El número está fuera del rango permitido'),
      findsOneWidget,
    );
    expect(s.llamadas, isEmpty);

    await tester.enterText(find.byType(TextField), '0,7');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Guardar'),
      ),
    );
    await tester.pumpAndSettle();

    final patch = s.llamadas.single;
    expect(patch.metodo, 'PATCH');
    expect(patch.ruta, '/admin/configuracion/ocr.umbral_confianza');
    expect(patch.cuerpo, {'valor': 0.7});
  });

  testWidgets('tipo de documento: vincula una plantilla con plantillaId', (
    tester,
  ) async {
    const plantillaId = '22222222-2222-4222-8222-222222222222';
    final s = _sesion(
      (r) => r.method == 'GET'
          ? [
              {
                'id': plantillaId,
                'codigo': 'plantilla_ficticia',
                'nombre': 'Plantilla ficticia',
                'version': 1,
                'paquete': 'INTERNACIONAL',
                'activa': true,
                'zonasOcr': [
                  {'campo': 'x'},
                ],
              },
            ]
          : {'id': 't1', 'plantillaId': plantillaId},
    );
    bool? guardado;
    await _abrir(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                guardado = await showAdminDocumentTypeTemplateDialog(
                  context,
                  s.session,
                  const {
                    'id': '33333333-3333-4333-8333-333333333333',
                    'codigo': 'tipo_ficticio',
                    'nombreEs': 'Tipo ficticio',
                    'plantillaId': null,
                  },
                ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Plantilla ficticia'), findsOneWidget);
    await tester.tap(find.text('Plantilla ficticia'));
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final patch = s.llamadas.last;
    expect(patch.metodo, 'PATCH');
    expect(
      patch.ruta,
      '/admin/tipos-documento/33333333-3333-4333-8333-333333333333',
    );
    expect(patch.cuerpo, {'plantillaId': plantillaId});
    expect(guardado, isTrue);
  });
}
