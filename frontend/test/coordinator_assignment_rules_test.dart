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
    test('busca la fila del caso por código y con su estado', () {
      expect(
        CoordinatorAssignmentRules.boardQueryForCase('HN-0003', 'ACEPTADA'),
        {'page': '1', 'limit': '5', 'q': 'HN-0003', 'estado': 'ACEPTADA'},
      );
      expect(
        CoordinatorAssignmentRules.boardQueryForCase(' ', 'CAPTURA'),
        isNull,
      );
      final board = {
        'datos': [
          {'id': 'otra', 'voluntarios': []},
          {
            'id': 's1',
            'voluntarios': [
              {'id': 'v1', 'nombre': 'Voluntario Demo'},
            ],
          },
        ],
      };
      expect(CoordinatorAssignmentRules.boardRowFor(board, 's1')?['id'], 's1');
      expect(CoordinatorAssignmentRules.boardRowFor(board, 'nada'), isNull);
      expect(CoordinatorAssignmentRules.boardRowFor(null, 's1'), isNull);
    });

    test('la bitácora da el id de las asignaciones que siguen activas', () {
      final log = [
        {
          'accion': 'asignaciones.asignar',
          'entidad': 'asignaciones',
          'entidadId': 'a3',
          'despues': {'voluntarioId': 'v3', 'estado': 'asignado'},
        },
        {
          'accion': 'asignaciones.reasignar',
          'entidad': 'asignaciones',
          'entidadId': 'a1',
          'despues': {'activa': false, 'voluntarioId': 'v3'},
        },
        {
          'accion': 'asignaciones.actualizar',
          'entidad': 'asignaciones',
          'entidadId': 'a2',
          'despues': {'activa': true, 'notas': 'x'},
        },
        {
          'accion': 'asignaciones.asignar',
          'entidad': 'asignaciones',
          'entidadId': 'a2',
          'despues': {'voluntarioId': 'v2'},
        },
        {
          'accion': 'asignaciones.cerrar',
          'entidad': 'asignaciones',
          'entidadId': 'a0',
          'despues': {'activa': false},
        },
        {
          'accion': 'asignaciones.asignar',
          'entidad': 'asignaciones',
          'entidadId': 'a0',
          'despues': {'voluntarioId': 'v0'},
        },
        {
          'accion': 'asignaciones.asignar',
          'entidad': 'asignaciones',
          'entidadId': 'a1',
          'despues': {'voluntarioId': 'v1'},
        },
        {
          'accion': 'documentos.rechazar',
          'entidad': 'documentos',
          'entidadId': 'd1',
          'despues': {'estado': 'RECHAZADO'},
        },
      ];
      expect(CoordinatorAssignmentRules.activeAssignmentIdsFromLog(log), {
        'v3': 'a3',
        'v2': 'a2',
      });
    });

    test('el tablero manda quién está asignado; la bitácora aporta el id', () {
      final row = {
        'voluntarios': [
          {'id': 'v1', 'nombre': 'Voluntario Demo'},
          {'id': 'v2', 'nombre': 'Otra Persona'},
        ],
      };
      expect(
        CoordinatorAssignmentRules.currentAssignments(
          boardRow: row,
          idsByVolunteer: {'v2': 'a2', 'v9': 'a9'},
        ),
        const [
          CoordinatorCurrentAssignment(
            volunteerId: 'v1',
            name: 'Voluntario Demo',
          ),
          CoordinatorCurrentAssignment(
            volunteerId: 'v2',
            name: 'Otra Persona',
            assignmentId: 'a2',
          ),
        ],
      );
    });

    test('sin la fila del tablero se usa solo la bitácora', () {
      expect(
        CoordinatorAssignmentRules.currentAssignments(
          boardRow: null,
          idsByVolunteer: {'v2': 'a2'},
        ),
        const [
          CoordinatorCurrentAssignment(volunteerId: 'v2', assignmentId: 'a2'),
        ],
      );
    });

    test('la bitácora solo se lee si hace falta', () {
      expect(CoordinatorAssignmentRules.needsLog(null), isTrue);
      expect(CoordinatorAssignmentRules.needsLog({'voluntarios': []}), isFalse);
      expect(
        CoordinatorAssignmentRules.needsLog({
          'voluntarios': [
            {'id': 'v1'},
          ],
        }),
        isTrue,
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
