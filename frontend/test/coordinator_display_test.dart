import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_display.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_rules.dart';

void main() {
  test('La ruta sin evaluar se muestra en lenguaje claro', () {
    expect(CoordinatorRules.routeLabel('POR_EVALUAR'), 'Requiere evaluación');
  });
  test('Los campos de historia clínica no presentan camelCase ni JSON crudo', () {
    expect(coordinatorMedicalField('fechaInicio').contains('fechaInicio'), isFalse);
    expect(coordinatorMedicalValue({'etiqueta': 'Pie zambo', 'codigo': 'pie_zambo'}), 'Pie zambo');
    expect(coordinatorMedicalValue(true), 'Sí');
    expect(coordinatorMedicalValue(false), 'No');
    expect(coordinatorMedicalValue(null), 'No disponible');
    final row = coordinatorMedicalValue([{'fecha': '2024-05', 'descripcion': 'Revisión'}]);
    expect(row.contains('{'), isFalse);
    expect(row.contains('['), isFalse);
  });
  test('Los consentimientos y resultados se presentan con etiquetas legibles', () {
    expect(coordinatorConsentName('marketing'), 'Uso de imágenes para marketing');
    expect(coordinatorConsentState('acepta'), 'Acepta');
    expect(coordinatorConsentState('no_acepta'), 'No acepta');
    expect(coordinatorConsentState(null), 'Pendiente');
    expect(coordinatorShipmentMethod('entrega_personal'), 'Entrega personal');
    expect(coordinatorResponseResult('informacion_adicional'), 'Requiere más información');
  });
}
