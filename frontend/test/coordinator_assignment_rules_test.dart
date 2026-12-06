import 'package:contigo_frontend/features/coordinador/coordinator_action_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GET /voluntarios', () {
    test('omite q si el buscador está vacío (el backend responde 400)', () {
      expect(CoordinatorAssignmentRules.volunteerQuery(page: 1, search: '  '), {
        'page': '1',
        'limit': '20',
      });
      expect(CoordinatorAssignmentRules.volunteerQuery(page: 0), {
        'page': '1',
        'limit': '20',
      });
    });

    test('envía q recortado y como máximo de 100 caracteres', () {
      expect(
        CoordinatorAssignmentRules.volunteerQuery(page: 3, search: '  Ana '),
        {'page': '3', 'limit': '20', 'q': 'Ana'},
      );
      final long = 'a' * 150;
      expect(
        CoordinatorAssignmentRules.volunteerQuery(page: 1, search: long)['q'],
        hasLength(100),
      );
    });

    test('la paginación no inventa más voluntarios después del total', () {
      expect(CoordinatorAssignmentRules.hasMore(1, 21), isTrue);
      expect(CoordinatorAssignmentRules.hasMore(2, 21), isFalse);
    });

    test('nombre y carga del voluntario', () {
      final v = {
        'id': 'v1',
        'nombres': 'Ángela',
        'apellidos': 'Ficticia',
        'casosActivos': 2,
      };
      expect(CoordinatorAssignmentRules.volunteerName(v), 'Ángela Ficticia');
      expect(CoordinatorAssignmentRules.activeCases(v), 2);
      expect(CoordinatorAssignmentRules.volunteerName({}), 'Voluntario');
      expect(CoordinatorAssignmentRules.activeCases({}), 0);
    });
  });

  group('payloads de asignación', () {
    test('asignar: voluntarioId y notas solo si hay texto', () {
      expect(CoordinatorAssignmentRules.createPayload('v1'), {
        'voluntarioId': 'v1',
      });
      expect(CoordinatorAssignmentRules.createPayload('v1', '   '), {
        'voluntarioId': 'v1',
      });
      expect(CoordinatorAssignmentRules.createPayload('v1', ' jornada '), {
        'voluntarioId': 'v1',
        'notas': 'jornada',
      });
    });

    test('reasignar exige activa: false junto con voluntarioId', () {
      expect(CoordinatorAssignmentRules.reassignPayload('v2'), {
        'activa': false,
        'voluntarioId': 'v2',
      });
      expect(CoordinatorAssignmentRules.reassignPayload('v2', 'cambio'), {
        'activa': false,
        'voluntarioId': 'v2',
        'notas': 'cambio',
      });
    });

    test('cerrar solo envía activa: false', () {
      expect(CoordinatorAssignmentRules.closePayload(), {'activa': false});
    });

    test('notas de más de 1000 caracteres no se envían', () {
      expect(
        () => CoordinatorAssignmentRules.createPayload('v1', 'x' * 1001),
        throwsArgumentError,
      );
    });
  });

  group('cuándo se ofrece cada acción', () {
    test('no se asigna ni reasigna en casos terminados', () {
      expect(CoordinatorAssignmentRules.canAssign('EN_REVISION'), isTrue);
      expect(CoordinatorAssignmentRules.canAssign('DENEGADA'), isTrue);
      expect(CoordinatorAssignmentRules.canAssign('ACEPTADA'), isFalse);
      expect(CoordinatorAssignmentRules.canAssign('ATENDIDA_HN'), isFalse);
      expect(CoordinatorAssignmentRules.canAssign(null), isFalse);
      expect(CoordinatorAssignmentRules.canReassign('CAPTURA', 'a1'), isTrue);
      expect(CoordinatorAssignmentRules.canReassign('ACEPTADA', 'a1'), isFalse);
    });

    test('reasignar o cerrar requiere conocer el id de la asignación', () {
      expect(CoordinatorAssignmentRules.canReassign('CAPTURA', null), isFalse);
      expect(CoordinatorAssignmentRules.canClose(null), isFalse);
      expect(CoordinatorAssignmentRules.canClose(''), isFalse);
      expect(CoordinatorAssignmentRules.canClose('a1'), isTrue);
    });
  });

  group('asignación vigente', () {
    test('solo las activas, con el id que usa PATCH /asignaciones/:id', () {
      final respuesta = [
        {
          'id': 'a2',
          'activa': true,
          'voluntario': {'id': 'v2', 'nombres': 'Otra', 'apellidos': 'Persona'},
        },
        {
          'id': 'a3',
          'activa': true,
          'voluntario': {'id': 'v3', 'nombres': '', 'apellidos': ''},
        },
        {
          'id': 'a1',
          'activa': false,
          'voluntario': {
            'id': 'v1',
            'nombres': 'Voluntario',
            'apellidos': 'Demo',
          },
        },
        {
          'id': '',
          'activa': true,
          'voluntario': {'id': 'v4'},
        },
        {'id': 'a5', 'activa': true, 'voluntario': null},
      ];
      expect(CoordinatorAssignmentRules.activeAssignments(respuesta), const [
        CoordinatorCurrentAssignment(
          volunteerId: 'v2',
          assignmentId: 'a2',
          name: 'Otra Persona',
        ),
        CoordinatorCurrentAssignment(
          volunteerId: 'v3',
          assignmentId: 'a3',
          name: 'Voluntario',
        ),
      ]);
    });

    test('sin asignaciones o con una respuesta inesperada, lista vacía', () {
      expect(CoordinatorAssignmentRules.activeAssignments([]), isEmpty);
      expect(CoordinatorAssignmentRules.activeAssignments(null), isEmpty);
      expect(
        CoordinatorAssignmentRules.activeAssignments({'datos': []}),
        isEmpty,
      );
    });
  });

  test('errores 409 del backend con mensajes claros', () {
    expect(
      coordinatorActionErrorText('ASIGNACION_DUPLICADA', 'x'),
      'Ese voluntario ya está asignado a este caso.',
    );
    expect(
      coordinatorActionErrorText('ASIGNACION_CASO_OCUPADO', 'x'),
      contains('Reasignar'),
    );
    expect(
      coordinatorActionErrorText('ASIGNACION_CASO_CERRADO', 'x'),
      contains('terminó'),
    );
    expect(coordinatorActionErrorText('OTRO_CODIGO', 'mensaje'), 'mensaje');
    expect(coordinatorActionErrorText(null, 'sin red'), 'sin red');
  });
}
