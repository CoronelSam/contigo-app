import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/voluntario/volunteer_rules.dart';

void main() {
  test('casos se filtran con estados permitidos por el backend', () {
    expect(
        volunteerCaseStates.keys,
        containsAll([
          'asignado',
          'pendiente_captura',
          'captura_en_proceso',
          'en_revision',
          'revisado',
        ]));
  });

  test('captura disponible para faltantes y rechazados, no validados', () {
    final base = <String, dynamic>{
      'tipoDocumento': {'id': 'uuid-del-tipo'},
      'cubiertoPorFormulario': false,
    };
    expect(volunteerMayCaptureRequirement({...base, 'estado': 'FALTA'}), true);
    expect(
        volunteerMayCaptureRequirement({...base, 'estado': 'RECHAZADO'}), true);
    expect(volunteerMayCaptureRequirement({...base, 'estado': 'CAPTURADO'}),
        false);
    expect(
        volunteerMayCaptureRequirement({...base, 'estado': 'VALIDADO'}), false);
    expect(
        volunteerMayCaptureRequirement(
            {...base, 'estado': 'FALTA', 'cubiertoPorFormulario': true}),
        false);
  });

  test('no confirma revisión de OCR con campos sin revisar', () {
    expect(ocrReviewComplete([]), false);
    expect(
        ocrReviewComplete([
          {'estado': 'confirmado'},
          {'estado': 'propuesto'}
        ]),
        false);
    expect(
        ocrReviewComplete([
          {'estado': 'confirmado'},
          {'estado': 'corregido'}
        ]),
        true);
  });

  test('explica por qué un campo del OCR es dudoso', () {
    expect(ocrDoubtReason(null), isNull);
    expect(ocrDoubtReason(''), isNull);
    expect(ocrDoubtReason('CONFIANZA_BAJA'), contains('foto'));
    expect(ocrDoubtReason('MUY_GRANDE'), contains('punto decimal'));
    expect(ocrDoubtReason('FECHA_INVALIDA'), contains('fecha'));
    expect(ocrDoubtReason('VALOR_NO_PERMITIDO'), contains('opciones'));
    expect(ocrDoubtReason('CODIGO_NUEVO'), contains('no aceptaría'));
  });
}
