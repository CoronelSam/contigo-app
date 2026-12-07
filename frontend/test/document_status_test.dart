import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/documentos/document_status.dart';

void main() {
  test('un documento validado no se reemplaza desde familia', () {
    expect(mayCaptureDocument('VALIDADO'), isFalse);
    expect(mayCaptureDocument('CAPTURADO'), isTrue);
    expect(mayCaptureDocument('RECHAZADO'), isTrue);
  });
  test('solo estados permitidos pueden enviarse', () {
    expect(canSubmitRequest('CAPTURA'), isTrue);
    expect(canSubmitRequest('INFO_ADICIONAL'), isTrue);
    expect(canSubmitRequest('PAQUETE_EXTERIOR'), isTrue);
    expect(canSubmitRequest('EN_REVISION'), isFalse);
  });
  test('no se muestra un avance OCR ficticio', () {
    expect(ocrStatusText('PROCESANDO'), contains('procesamiento'));
    expect(ocrStatusText(null), contains('no registrado'));
    // Estados reales de `extracciones.estado` en el backend.
    expect(ocrStatusText('en_cola'), 'OCR pendiente');
    expect(ocrStatusText('por_confirmar'), contains('revisión humana'));
    expect(ocrStatusText('confirmada'), 'OCR revisado');
    expect(ocrStatusText('fallida'), contains('atención'));
    expect(ocrStatusText('cancelada'), 'OCR cancelado');
  });
}
