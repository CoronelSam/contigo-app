import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_rules.dart';

void main() {
  test('tablero usa los filtros y la paginación documentados por el backend',
      () {
    expect(
        CoordinatorRules.boardQuery(
            page: 2,
            query: '  Ana  ',
            state: 'EN_REVISION',
            destination: 'MEXICO'),
        {
          'page': '2',
          'limit': '20',
          'q': 'Ana',
          'estado': 'EN_REVISION',
          'destino': 'MEXICO',
        });
    expect(CoordinatorRules.boardQuery(page: 0, query: 'a'), {
      'page': '1',
      'limit': '20',
    });
  });

  test('paginación no inventa más casos después del total', () {
    expect(CoordinatorRules.hasMore(1, 21), isTrue);
    expect(CoordinatorRules.hasMore(2, 21), isFalse);
  });

  test('envío requiere paquete final, listo y revisión confirmada', () {
    final bundle = {
      'tipo': 'final',
      'estado': 'listo',
      'revision': {'revisadoEn': '2026-12-01'},
      'paquete': 'MEXICO'
    };
    expect(CoordinatorRules.canRegisterShipment(bundle), isTrue);
    expect(CoordinatorRules.canRegisterShipment({...bundle, 'revision': null}),
        isFalse);
    expect(
        CoordinatorRules.canRegisterShipment({...bundle, 'tipo': 'borrador'}),
        isFalse);
    expect(
        CoordinatorRules.canRegisterShipment(
            {...bundle, 'paquete': 'HONDURAS'}),
        isFalse);
  });
}
