import 'dart:convert';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/auth/session.dart';
import 'package:contigo_frontend/features/perfil/profile_page.dart';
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

void main() {
  testWidgets('perfil: cancelar un diálogo después de escribir no truena',
      (tester) async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'nombres': 'Familia',
            'apellidos': 'Demo',
            'correo': 'familia@b.test',
            'telefono': '+504 1',
            'correoVerificado': false,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ));
    final session = _FakeSession(ApiClient(
      baseUrl: 'http://127.0.0.1:3000/api/v1',
      client: client,
      allowInsecureDevelopment: true,
    ));
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: ProfilePage(session: session))));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cambiar contraseña'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'secreto');
    await tester.pump();
    await tester.tap(find.text('Cancelar').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Guardar'), findsNothing);
  });
}
