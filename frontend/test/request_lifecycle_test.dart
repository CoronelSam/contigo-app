import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/solicitudes/request_lifecycle.dart';

void main() {
  test('clasifica las solicitudes cerradas según el contrato del backend', () {
    expect(isOpenRequest('BORRADOR'), isTrue);
    expect(isOpenRequest('DENEGADA'), isFalse);
    expect(isOpenRequest('ATENDIDA_HN'), isFalse);
    expect(isOpenRequest(null), isFalse);
  });

  test('solo permite cambiar modalidad durante captura', () {
    expect(canChangeRequestMode('BORRADOR'), isTrue);
    expect(canChangeRequestMode('CAPTURA'), isTrue);
    expect(canChangeRequestMode('EN_REVISION'), isFalse);
    expect(canChangeRequestMode(null), isFalse);
  });
}
