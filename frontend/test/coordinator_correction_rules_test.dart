import 'package:contigo_frontend/features/coordinador/coordinator_action_rules.dart';
import 'package:flutter_test/flutter_test.dart';

const _reject = CoordinatorCorrectionKind.rejectDocument;
const _recapture = CoordinatorCorrectionKind.recaptureDocument;
const _section = CoordinatorCorrectionKind.section;

Map<String, dynamic> _document(List<String> actions, {String? id = 'd1'}) => {
  'tipo': 'documento',
  'codigo': 'fotos_condicion',
  'documentoId': id,
  'acciones': actions,
};

Map<String, dynamic> _formSection(String code) => {
  'tipo': 'seccion',
  'codigo': code,
  'documentoId': null,
  'acciones': ['solicitar_correccion_seccion'],
};

void main() {
  group('motivos válidos por acción (iguales a los del backend)', () {
    test('nueva captura', () {
      expect(CoordinatorCorrectionRules.reasonsFor(_recapture), [
        'imagen_borrosa',
        'pagina_incompleta',
        'texto_ilegible',
        'documento_incorrecto',
      ]);
    });

    test('rechazo: los de nueva captura más no_cumple_requisito y otro', () {
      expect(CoordinatorCorrectionRules.reasonsFor(_reject), [
        'imagen_borrosa',
        'pagina_incompleta',
        'texto_ilegible',
        'documento_incorrecto',
        'no_cumple_requisito',
        'otro',
      ]);
    });

    test('sección', () {
      expect(CoordinatorCorrectionRules.reasonsFor(_section), [
        'dato_incompleto',
        'dato_incorrecto',
        'otro',
      ]);
    });

    test('cada motivo tiene una etiqueta en lenguaje claro', () {
      for (final kind in CoordinatorCorrectionKind.values) {
        for (final reason in CoordinatorCorrectionRules.reasonsFor(kind)) {
          expect(
            CoordinatorCorrectionRules.reasonLabels[reason],
            isNotNull,
            reason: reason,
          );
        }
      }
    });

    test('un motivo de otra acción no se acepta', () {
      expect(
        CoordinatorCorrectionRules.validate(_recapture, 'otro', 'x'),
        isNotNull,
      );
      expect(
        CoordinatorCorrectionRules.validate(
          _section,
          'imagen_borrosa',
          'x',
          section: 'educacion',
        ),
        isNotNull,
      );
      expect(CoordinatorCorrectionRules.validate(_reject, null, ''), isNotNull);
    });
  });

  group('armado de payloads', () {
    test('rechazar y nueva captura: motivo y observaciones recortadas', () {
      expect(
        CoordinatorCorrectionRules.payload(
          _reject,
          'no_cumple_requisito',
          '  Falta el sello  ',
        ),
        {'motivo': 'no_cumple_requisito', 'observaciones': 'Falta el sello'},
      );
      expect(
        CoordinatorCorrectionRules.payload(_recapture, 'imagen_borrosa', ''),
        {'motivo': 'imagen_borrosa'},
      );
    });

    test('observaciones vacías se omiten (el backend no acepta null)', () {
      final body = CoordinatorCorrectionRules.payload(
        _recapture,
        'texto_ilegible',
        '  ',
      );
      expect(body.containsKey('observaciones'), isFalse);
    });

    test('sección: las 6 del formulario y el profesional de salud', () {
      expect(
        CoordinatorCorrectionRules.payload(
          _section,
          'dato_incompleto',
          '',
          section: 'informacion_medica',
        ),
        {'seccion': 'informacion_medica', 'motivo': 'dato_incompleto'},
      );
      expect(
        CoordinatorCorrectionRules.payload(
          _section,
          'dato_incorrecto',
          '',
          section: 'profesional_salud',
        ),
        {'seccion': 'profesional_salud', 'motivo': 'dato_incorrecto'},
      );
      expect(
        () => CoordinatorCorrectionRules.payload(
          _section,
          'dato_incompleto',
          '',
          section: 'consentimientos',
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            CoordinatorCorrectionRules.payload(_section, 'dato_incompleto', ''),
        throwsArgumentError,
      );
    });

    test('con «otro» la app pide observaciones', () {
      expect(CoordinatorCorrectionRules.requiresObservations('otro'), isTrue);
      expect(
        CoordinatorCorrectionRules.requiresObservations('dato_incorrecto'),
        isFalse,
      );
      expect(
        CoordinatorCorrectionRules.validate(_reject, 'otro', '   '),
        'Explica a la familia qué debe corregir.',
      );
      expect(
        () => CoordinatorCorrectionRules.payload(_reject, 'otro', ''),
        throwsArgumentError,
      );
      expect(
        CoordinatorCorrectionRules.payload(_reject, 'otro', 'Es de otro niño'),
        {'motivo': 'otro', 'observaciones': 'Es de otro niño'},
      );
    });

    test('observaciones de más de 1000 caracteres no se envían', () {
      expect(
        CoordinatorCorrectionRules.validate(
          _recapture,
          'imagen_borrosa',
          'x' * 1001,
        ),
        isNotNull,
      );
      expect(
        CoordinatorCorrectionRules.validate(
          _recapture,
          'imagen_borrosa',
          'x' * 1000,
        ),
        isNull,
      );
    });

    test('rutas de cada endpoint', () {
      expect(
        CoordinatorCorrectionRules.path(_reject, 'd1'),
        '/documentos/d1/rechazar',
      );
      expect(
        CoordinatorCorrectionRules.path(_recapture, 'd1'),
        '/documentos/d1/correcciones',
      );
      expect(
        CoordinatorCorrectionRules.path(_section, 's1'),
        '/solicitudes/s1/correcciones',
      );
    });
  });

  group('cuándo se muestra cada acción', () {
    test('documento CAPTURADO: nueva captura y rechazo', () {
      expect(
        CoordinatorCorrectionRules.actionsFor(
          _document([
            'validar_documento',
            'rechazar_documento',
            'pedir_nueva_captura',
          ]),
          'EN_REVISION',
        ),
        [_recapture, _reject],
      );
    });

    test('documento VALIDADO: solo rechazo (caso de Shriners)', () {
      expect(
        CoordinatorCorrectionRules.actionsFor(
          _document(['rechazar_documento']),
          'INFO_ADICIONAL',
        ),
        [_reject],
      );
    });

    test('documento sin acciones o sin id: nada', () {
      expect(
        CoordinatorCorrectionRules.actionsFor(_document([]), 'EN_REVISION'),
        isEmpty,
      );
      expect(
        CoordinatorCorrectionRules.actionsFor(
          _document(['rechazar_documento'], id: null),
          'EN_REVISION',
        ),
        isEmpty,
      );
    });

    test('secciones del formulario y profesional sí; consentimientos no', () {
      expect(
        CoordinatorCorrectionRules.actionsFor(
          _formSection('antecedentes_medicos'),
          'EN_REVISION',
        ),
        [_section],
      );
      expect(
        CoordinatorCorrectionRules.actionsFor({
          'tipo': 'profesional',
          'codigo': 'profesional_salud',
          'documentoId': null,
          'acciones': ['solicitar_correccion_seccion'],
        }, 'EN_REVISION'),
        [_section],
      );
      // Un backend anterior no ofrecía la acción en el bloque del profesional.
      expect(
        CoordinatorCorrectionRules.actionsFor({
          'tipo': 'profesional',
          'codigo': 'profesional_salud',
          'acciones': <String>[],
        }, 'EN_REVISION'),
        isEmpty,
      );
      expect(
        CoordinatorCorrectionRules.actionsFor(
          _formSection('profesional_salud'),
          'EN_REVISION',
        ),
        isEmpty,
      );
      expect(
        CoordinatorCorrectionRules.actionsFor({
          'tipo': 'consentimiento',
          'codigo': 'telesalud',
          'acciones': <String>[],
        }, 'EN_REVISION'),
        isEmpty,
      );
    });

    test('solo en los estados que el backend acepta', () {
      final block = _formSection('educacion');
      for (final state in [
        'CAPTURA',
        'EN_REVISION',
        'INFO_ADICIONAL',
        'PAQUETE_EXTERIOR',
      ]) {
        expect(CoordinatorCorrectionRules.actionsFor(block, state), [
          _section,
        ], reason: state);
      }
      for (final state in [
        'BORRADOR',
        'EN_EVALUACION',
        'COMPLETA',
        'ENVIADA',
        'ACEPTADA',
        'DENEGADA',
        'DERIVADA_HN',
        'ATENDIDA_HN',
        null,
      ]) {
        expect(
          CoordinatorCorrectionRules.actionsFor(block, state),
          isEmpty,
          reason: '$state',
        );
      }
    });
  });

  group('estado del caso tras la corrección', () {
    test('se lee de la respuesta del backend', () {
      expect(
        CoordinatorCorrectionRules.resultingState({
          'correccion': {'id': 'c1'},
          'documento': null,
          'solicitud': {'id': 's1', 'estado': 'INFO_ADICIONAL'},
        }),
        'INFO_ADICIONAL',
      );
      expect(CoordinatorCorrectionRules.resultingState(null), isNull);
      expect(
        CoordinatorCorrectionRules.resultingState({'solicitud': 'x'}),
        isNull,
      );
    });

    test('el mensaje avisa si el caso pasó a Información adicional', () {
      expect(
        CoordinatorCorrectionRules.resultMessage(
          'EN_REVISION',
          'INFO_ADICIONAL',
        ),
        contains('Información adicional'),
      );
      expect(
        CoordinatorCorrectionRules.resultMessage(
          'INFO_ADICIONAL',
          'INFO_ADICIONAL',
        ),
        isNot(contains('pasó')),
      );
    });

    test('etiquetas de estado; un estado nuevo muestra su código', () {
      expect(
        coordinatorCaseStateLabel('INFO_ADICIONAL'),
        'Información adicional',
      );
      expect(coordinatorCaseStateLabel('NUEVO_ESTADO'), 'NUEVO_ESTADO');
      expect(coordinatorCaseStateLabel(null), 'Sin estado');
    });
  });

  test('409 de correcciones con mensajes claros', () {
    expect(
      coordinatorActionErrorText('CORRECCION_YA_ABIERTA', 'x'),
      contains('corrección abierta'),
    );
    expect(
      coordinatorActionErrorText('CORRECCION_NO_PERMITIDA', 'x'),
      contains('no se pueden pedir correcciones'),
    );
    expect(
      coordinatorActionErrorText('DOCUMENTO_ESTADO_INVALIDO', 'x'),
      contains('cambió de estado'),
    );
  });
}
