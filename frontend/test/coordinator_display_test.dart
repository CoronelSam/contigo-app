import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_display.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_rules.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_document_preview_page.dart' show coordinatorMimeLabel;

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
    expect(
      coordinatorConsentName('marketing'),
      'Uso de fotografías e historias con fines de difusión',
    );
    expect(coordinatorConsentState('acepta'), 'Acepta');
    expect(coordinatorConsentState('no_acepta'), 'No acepta');
    expect(coordinatorConsentState(null), 'Pendiente');
    expect(coordinatorShipmentMethod('entrega_personal'), 'Entrega personal');
    expect(coordinatorResponseResult('informacion_adicional'), 'Requiere más información');
  });
  test('Fechas sin hora en formato de la app, no ISO', () {
    expect(coordinatorDay('2026-12-02'), '02/12/2026');
    expect(coordinatorDay(null), '');
    expect(coordinatorPickedDay(DateTime(2026, 1, 5)), '05/01/2026');
  });
  test('La etiqueta de lectura no incluye la ayuda de formato', () {
    expect(coordinatorMedicalField('fechaInicio'), '¿Cuándo comenzó?');
  });
  test('Acciones según el estado del caso (C3, C8)', () {
    expect(CoordinatorRules.canDecideRoute('EN_EVALUACION'), isTrue);
    expect(CoordinatorRules.canDecideRoute('EN_REVISION'), isFalse);
    expect(CoordinatorRules.canDecideRoute('ENVIADA'), isFalse);
    expect(CoordinatorRules.canGeneratePackage('COMPLETA', 'paquete'), isTrue);
    expect(CoordinatorRules.canGeneratePackage('EN_REVISION', 'paquete'), isTrue);
    expect(CoordinatorRules.canGeneratePackage('EN_REVISION', 'evaluacion'), isFalse);
    expect(CoordinatorRules.canGeneratePackage('ENVIADA', 'paquete'), isFalse);
    expect(CoordinatorRules.canRegisterResponse('ENVIADA'), isTrue);
    expect(CoordinatorRules.canRegisterResponse('COMPLETA'), isFalse);
  });
  test('El tipo de archivo se muestra sin el MIME crudo', () {
    expect(coordinatorMimeLabel('image/png'), 'Imagen');
    expect(coordinatorMimeLabel('application/pdf'), 'Documento PDF');
  });
}
