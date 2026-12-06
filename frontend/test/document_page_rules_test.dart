import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/i18n/traducciones/familia_en.dart';
import 'package:contigo_frontend/features/documentos/document_page_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('reordenar páginas (PUT /documentos/:id/paginas/orden)', () {
    test('solo con el documento vigente en FALTA y dos páginas o más', () {
      expect(canReorderPages('FALTA', 2), isTrue);
      expect(canReorderPages('FALTA', 1), isFalse);
      expect(canReorderPages('CAPTURADO', 3), isFalse);
      expect(canReorderPages('VALIDADO', 3), isFalse);
      expect(canReorderPages('FALTA', 3, current: false), isFalse);
      expect(canReorderPages(null, 3), isFalse);
    });

    test('envía todas las páginas, ordenadas por servidor y movidas', () {
      final pages = [
        {'id': 'c', 'orden': 3},
        {'id': 'a', 'orden': 1},
        {'id': 'b', 'orden': 2},
      ];
      expect(pageOrderPayload(pages, 2, 0), {
        'paginas': ['c', 'a', 'b'],
      });
      expect(pageOrderPayload(pages, 0, 1), {
        'paginas': ['b', 'a', 'c'],
      });
      // Fuera de rango no inventa ni pierde páginas.
      expect(pageOrderPayload(pages, 0, 5), {
        'paginas': ['a', 'b', 'c'],
      });
    });

    test('mover conserva todos los elementos', () {
      expect(movedItem([1, 2, 3, 4], 3, 1), [1, 4, 2, 3]);
      expect(movedItem([1, 2, 3], 1, 1), [1, 2, 3]);
      expect(movedItem(<int>[], 0, 0), isEmpty);
    });
  });

  group('corregir captura (POST /documentos/:id/cancelar)', () {
    test('solo CAPTURADO y sin OCR terminado', () {
      expect(canCancelCapture('CAPTURADO', null), isTrue);
      expect(canCancelCapture('CAPTURADO', 'en_cola'), isTrue);
      expect(canCancelCapture('CAPTURADO', 'procesando'), isTrue);
      expect(canCancelCapture('CAPTURADO', 'cancelada'), isTrue);
      for (final finished in ['por_confirmar', 'confirmada', 'fallida']) {
        expect(
          canCancelCapture('CAPTURADO', finished),
          isFalse,
          reason: finished,
        );
      }
      expect(canCancelCapture('FALTA', null), isFalse);
      expect(canCancelCapture('VALIDADO', null), isFalse);
      expect(canCancelCapture('RECHAZADO', null), isFalse);
      expect(canCancelCapture('CAPTURADO', null, current: false), isFalse);
    });

    test('lee el estado de la extracción del documento o del requisito', () {
      expect(
        ocrStateOf({
          'extraccion': {'estado': 'en_cola'},
        }),
        'en_cola',
      );
      expect(ocrStateOf({'extraccion': null}), isNull);
      expect(ocrStateOf(null), isNull);
    });
  });

  test('errores del backend en palabras para la familia, con su inglés', () {
    for (final code in [
      'DOCUMENTO_NO_EDITABLE',
      'DOCUMENTO_OCR_EN_REVISION',
      'DOCUMENTO_ESTADO_INVALIDO',
      'DOCUMENTO_NO_VIGENTE',
      'SOLICITUD_EDICION_BLOQUEADA',
      'VALIDACION',
      'NO_ENCONTRADO',
      'UPLOAD_NETWORK_ERROR',
    ]) {
      final text = documentPageErrorText(ApiException('x', 409, code));
      expect(text, isNot('x'), reason: code);
      expect(familiaEnglish.containsKey(text), isTrue, reason: code);
    }
  });
}
