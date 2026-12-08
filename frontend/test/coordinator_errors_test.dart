import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_errors.dart';

void main() {
  test('Errores HTTP del coordinador no exponen textos del servidor', () {
    const error = ApiException('STACKTRACE: detalle interno', 409, 'CODIGO_DESCONOCIDO');
    final message = mensajeDeError(error);
    expect(message, contains('estado actual'));
    expect(message, isNot(contains('STACKTRACE')));
  });
  test('Los errores de permisos tienen un texto claro', () {
    expect(mensajeDeError(const ApiException('detalles internos', 403)), contains('permiso'));
  });
}
