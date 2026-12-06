/// Reglas del coordinador para asignar voluntarios (F3) y devolver documentos
/// o secciones a la familia (F5). Sin dependencias de Flutter: el backend
/// vuelve a validar permisos, estados y motivos en cada petición.
library;

/// Estados en los que el backend acepta correcciones
/// (`ESTADOS_CON_CORRECCION` en documentos/correcciones.service.js).
const coordinatorCorrectionStates = {
  'CAPTURA',
  'EN_REVISION',
  'INFO_ADICIONAL',
  'PAQUETE_EXTERIOR',
};

/// Estados terminados del caso (`ESTADOS_FINALES` en core/estados).
const coordinatorFinalStates = {'ACEPTADA', 'ATENDIDA_HN'};

/// Etiquetas en lenguaje claro del estado del caso, para el coordinador.
const coordinatorCaseStateLabels = <String, String>{
  'BORRADOR': 'Borrador',
  'CAPTURA': 'Captura',
  'EN_REVISION': 'En revisión',
  'INFO_ADICIONAL': 'Información adicional',
  'EN_EVALUACION': 'En evaluación',
  'PAQUETE_EXTERIOR': 'Paquete al exterior',
  'COMPLETA': 'Completo',
  'ENVIADA': 'Enviado',
  'ACEPTADA': 'Aceptado',
  'DENEGADA': 'Denegado',
  'DERIVADA_HN': 'Derivado a Honduras',
  'ATENDIDA_HN': 'Atendido en Honduras',
};

/// Etiqueta del estado; si el backend agrega uno nuevo, se muestra su código.
String coordinatorCaseStateLabel(String? state) =>
    coordinatorCaseStateLabels[state] ??
    (state == null || state.isEmpty ? 'Sin estado' : state);

/// Texto para el coordinador según el `codigo` del error del backend. Si el
/// código no es de estas acciones, se usa el mensaje recibido.
String coordinatorActionErrorText(
  String? code,
  String fallback,
) => switch (code) {
  'ASIGNACION_DUPLICADA' => 'Ese voluntario ya está asignado a este caso.',
  'ASIGNACION_CASO_OCUPADO' =>
    'El caso ya tiene un voluntario y la configuración no permite asignar otro. Usa «Reasignar».',
  'ASIGNACION_CASO_CERRADO' =>
    'El caso ya terminó: no se le asignan voluntarios.',
  'ASIGNACION_CERRADA' =>
    'Esa asignación ya estaba cerrada. Actualiza la pantalla.',
  'CORRECCION_NO_PERMITIDA' =>
    'En el estado actual del caso no se pueden pedir correcciones.',
  'CORRECCION_YA_ABIERTA' =>
    'Ya hay una corrección abierta para esta sección. La familia todavía no la ha guardado.',
  'DOCUMENTO_ESTADO_INVALIDO' =>
    'El documento cambió de estado. Actualiza la pantalla e inténtalo de nuevo.',
  'DOCUMENTO_NO_VIGENTE' =>
    'Hay una versión más reciente de este documento. Actualiza la pantalla.',
  'SOLICITUD_EDICION_BLOQUEADA' =>
    'El caso ya no se puede modificar en su estado actual.',
  'SIN_PERMISO' => 'Tu cuenta no tiene permiso para esta acción.',
  'NO_ENCONTRADO' =>
    'No se encontró el caso, el documento o la asignación. Actualiza la pantalla.',
  'VALIDACION' =>
    'El servidor no aceptó los datos. Revísalos e inténtalo de nuevo.',
  _ => fallback,
};

// ---------------------------------------------------------------------------
// F5: rechazar, pedir nueva captura y pedir corrección de sección.

enum CoordinatorCorrectionKind { rejectDocument, recaptureDocument, section }

class CoordinatorCorrectionRules {
  CoordinatorCorrectionRules._();

  /// `MOTIVOS_NUEVA_CAPTURA` del backend.
  static const recaptureReasons = [
    'imagen_borrosa',
    'pagina_incompleta',
    'texto_ilegible',
    'documento_incorrecto',
  ];

  /// `MOTIVOS_RECHAZO`: los de nueva captura más dos propios.
  static const rejectionReasons = [
    ...recaptureReasons,
    'no_cumple_requisito',
    'otro',
  ];

  /// `MOTIVOS_SECCION`.
  static const sectionReasons = ['dato_incompleto', 'dato_incorrecto', 'otro'];

  /// Las 6 secciones JSON (`CODIGOS_SECCIONES_JSON`). Profesional de salud y
  /// consentimientos no admiten esta corrección.
  static const formSections = [
    'informacion_medica',
    'embarazo_nacimiento',
    'antecedentes_medicos',
    'medicamentos_alergias',
    'crecimiento_movilidad',
    'educacion',
  ];

  static const reasonLabels = <String, String>{
    'imagen_borrosa': 'La imagen está borrosa',
    'pagina_incompleta': 'La página está cortada o incompleta',
    'texto_ilegible': 'El texto no se puede leer',
    'documento_incorrecto': 'No es el documento que se pidió',
    'no_cumple_requisito': 'No cumple con lo que se pide',
    'dato_incompleto': 'Falta información',
    'dato_incorrecto': 'Hay información incorrecta',
    'otro': 'Otro motivo',
  };

  static const maxObservations = 1000;

  static String reasonLabel(String? reason) =>
      reasonLabels[reason] ?? (reason ?? '');

  static List<String> reasonsFor(CoordinatorCorrectionKind kind) =>
      switch (kind) {
        CoordinatorCorrectionKind.rejectDocument => rejectionReasons,
        CoordinatorCorrectionKind.recaptureDocument => recaptureReasons,
        CoordinatorCorrectionKind.section => sectionReasons,
      };

  /// El backend no exige observaciones con «otro», pero sin ellas la familia
  /// no sabría qué corregir: la app las pide.
  static bool requiresObservations(String reason) => reason == 'otro';

  static bool caseAcceptsCorrections(String? state) =>
      coordinatorCorrectionStates.contains(state);

  /// Acciones que se ofrecen en un bloque de `GET /solicitudes/:id/validacion`.
  /// Se combinan las `acciones` del bloque (dependen del estado del documento)
  /// con el estado del caso, que el bloque no considera.
  static List<CoordinatorCorrectionKind> actionsFor(
    Map<String, dynamic> block,
    String? caseState,
  ) {
    if (!caseAcceptsCorrections(caseState)) return const [];
    final actions = block['acciones'] is List
        ? (block['acciones'] as List).map((a) => a.toString()).toSet()
        : const <String>{};
    final documentId = block['documentoId']?.toString() ?? '';
    final result = <CoordinatorCorrectionKind>[];
    if (block['tipo'] == 'documento' && documentId.isNotEmpty) {
      if (actions.contains('pedir_nueva_captura')) {
        result.add(CoordinatorCorrectionKind.recaptureDocument);
      }
      if (actions.contains('rechazar_documento')) {
        result.add(CoordinatorCorrectionKind.rejectDocument);
      }
    }
    if (block['tipo'] == 'seccion' &&
        actions.contains('solicitar_correccion_seccion') &&
        formSections.contains(block['codigo'])) {
      result.add(CoordinatorCorrectionKind.section);
    }
    return result;
  }

  /// Ruta del endpoint. `targetId` es el id del documento, o el de la
  /// solicitud en las correcciones de sección.
  static String path(CoordinatorCorrectionKind kind, String targetId) =>
      switch (kind) {
        CoordinatorCorrectionKind.rejectDocument =>
          '/documentos/$targetId/rechazar',
        CoordinatorCorrectionKind.recaptureDocument =>
          '/documentos/$targetId/correcciones',
        CoordinatorCorrectionKind.section =>
          '/solicitudes/$targetId/correcciones',
      };

  /// Texto del problema, o `null` si se puede enviar.
  static String? validate(
    CoordinatorCorrectionKind kind,
    String? reason,
    String observations, {
    String? section,
  }) {
    if (reason == null || !reasonsFor(kind).contains(reason)) {
      return 'Elige un motivo.';
    }
    if (kind == CoordinatorCorrectionKind.section &&
        !formSections.contains(section)) {
      return 'Esta sección no admite correcciones desde la app.';
    }
    final notes = observations.trim();
    if (requiresObservations(reason) && notes.isEmpty) {
      return 'Explica a la familia qué debe corregir.';
    }
    if (notes.length > maxObservations) {
      return 'Las indicaciones admiten hasta 1000 caracteres.';
    }
    return null;
  }

  /// Cuerpo de la petición. `observaciones` se omite si está vacía: el
  /// backend rechaza `null` y cadenas vacías.
  static Map<String, dynamic> payload(
    CoordinatorCorrectionKind kind,
    String reason,
    String observations, {
    String? section,
  }) {
    final problem = validate(kind, reason, observations, section: section);
    if (problem != null) throw ArgumentError(problem);
    final notes = observations.trim();
    return {
      if (kind == CoordinatorCorrectionKind.section) 'seccion': section,
      'motivo': reason,
      if (notes.isNotEmpty) 'observaciones': notes,
    };
  }

  /// Estado del caso que devuelve el backend tras la corrección.
  static String? resultingState(dynamic response) {
    if (response is! Map) return null;
    final request = response['solicitud'];
    return request is Map ? request['estado']?.toString() : null;
  }

  static String resultMessage(String? before, String? after) {
    if (after == 'INFO_ADICIONAL' && before != 'INFO_ADICIONAL') {
      return 'Corrección enviada. El caso pasó a Información adicional y la familia recibió un aviso.';
    }
    return 'Corrección enviada. La familia recibió un aviso para corregirla.';
  }
}

// ---------------------------------------------------------------------------
// F3: asignar, reasignar o cerrar la asignación de un voluntario.

/// Una asignación activa del caso. `assignmentId` es `null` cuando la app no
/// puede saberlo (el backend no lo expone fuera de la bitácora).
class CoordinatorCurrentAssignment {
  final String volunteerId;
  final String? name;
  final String? assignmentId;
  const CoordinatorCurrentAssignment({
    required this.volunteerId,
    this.name,
    this.assignmentId,
  });

  @override
  bool operator ==(Object other) =>
      other is CoordinatorCurrentAssignment &&
      other.volunteerId == volunteerId &&
      other.name == name &&
      other.assignmentId == assignmentId;

  @override
  int get hashCode => Object.hash(volunteerId, name, assignmentId);

  @override
  String toString() =>
      'CoordinatorCurrentAssignment($volunteerId, $name, $assignmentId)';
}

class CoordinatorAssignmentRules {
  CoordinatorAssignmentRules._();

  static const pageSize = 20;
  static const maxNotes = 1000;
  static const logPageSize = 100;
  static const maxLogPages = 10;

  /// Query de `GET /voluntarios`. `q` vacío responde 400: se omite.
  static Map<String, String> volunteerQuery({
    required int page,
    String search = '',
  }) {
    final text = search.trim();
    return {
      'page': '${page < 1 ? 1 : page}',
      'limit': '$pageSize',
      if (text.isNotEmpty)
        'q': text.length > 100 ? text.substring(0, 100) : text,
    };
  }

  static bool hasMore(int page, int total) => page * pageSize < total;

  /// Query del tablero para encontrar la fila del caso por su código. Se pasa
  /// el estado para que no lo oculte `tablero.estados_ocultos`.
  static Map<String, String>? boardQueryForCase(String code, String? state) {
    final text = code.trim();
    if (text.length < 2) return null;
    return {
      'page': '1',
      'limit': '5',
      'q': text,
      if (state != null && state.isNotEmpty) 'estado': state,
    };
  }

  /// Fila del caso en la respuesta del tablero, o `null` si no aparece.
  static Map<String, dynamic>? boardRowFor(dynamic board, String requestId) {
    final rows = board is Map ? board['datos'] : null;
    if (rows is! List) return null;
    for (final row in rows) {
      if (row is Map && row['id']?.toString() == requestId) {
        return Map<String, dynamic>.from(row);
      }
    }
    return null;
  }

  static bool canAssign(String? caseState) =>
      caseState != null &&
      caseState.isNotEmpty &&
      !coordinatorFinalStates.contains(caseState);

  static bool canReassign(String? caseState, String? assignmentId) =>
      canAssign(caseState) && assignmentId != null && assignmentId.isNotEmpty;

  /// Cerrar quita el acceso del voluntario; se permite aun en casos terminados.
  static bool canClose(String? assignmentId) =>
      assignmentId != null && assignmentId.isNotEmpty;

  static String volunteerName(Map<String, dynamic> volunteer) {
    final name = '${volunteer['nombres'] ?? ''} ${volunteer['apellidos'] ?? ''}'
        .trim();
    return name.isEmpty ? 'Voluntario' : name;
  }

  static int activeCases(Map<String, dynamic> volunteer) =>
      int.tryParse(volunteer['casosActivos']?.toString() ?? '') ?? 0;

  static Map<String, dynamic> _withNotes(
    Map<String, dynamic> body,
    String notes,
  ) {
    final text = notes.trim();
    if (text.length > maxNotes) {
      throw ArgumentError('Las notas admiten hasta 1000 caracteres.');
    }
    return {...body, if (text.isNotEmpty) 'notas': text};
  }

  /// `POST /solicitudes/:id/asignaciones`.
  static Map<String, dynamic> createPayload(
    String volunteerId, [
    String notes = '',
  ]) => _withNotes({'voluntarioId': volunteerId}, notes);

  /// `PATCH /asignaciones/:id`: reasignar exige `activa: false`.
  static Map<String, dynamic> reassignPayload(
    String volunteerId, [
    String notes = '',
  ]) => _withNotes({'activa': false, 'voluntarioId': volunteerId}, notes);

  /// `PATCH /asignaciones/:id`: cerrar sin reemplazo.
  static Map<String, dynamic> closePayload() => {'activa': false};

  /// Asignaciones activas por voluntario (id del voluntario → id de la
  /// asignación), reconstruidas desde `GET /solicitudes/:id/bitacora`. Una
  /// asignación cerrada no se reabre, así que el orden no importa.
  static Map<String, String> activeAssignmentIdsFromLog(
    Iterable<Map<String, dynamic>> entries,
  ) {
    final created = <String, String>{};
    final closed = <String>{};
    for (final entry in entries) {
      if (entry['entidad'] != 'asignaciones') continue;
      final id = entry['entidadId']?.toString() ?? '';
      if (id.isEmpty) continue;
      final after = entry['despues'] is Map
          ? Map<String, dynamic>.from(entry['despues'] as Map)
          : const <String, dynamic>{};
      switch (entry['accion']) {
        case 'asignaciones.asignar':
          final volunteer = after['voluntarioId']?.toString() ?? '';
          if (volunteer.isNotEmpty) created[id] = volunteer;
        case 'asignaciones.cerrar' || 'asignaciones.reasignar':
          closed.add(id);
        default:
          if (after['activa'] == false) closed.add(id);
      }
    }
    return {
      for (final entry in created.entries)
        if (!closed.contains(entry.key)) entry.value: entry.key,
    };
  }

  /// Asignaciones vigentes. Si se encontró la fila del tablero, manda su
  /// lista de voluntarios; la bitácora solo aporta el id de cada asignación.
  static List<CoordinatorCurrentAssignment> currentAssignments({
    required Map<String, dynamic>? boardRow,
    required Map<String, String> idsByVolunteer,
  }) {
    final volunteers = boardRow?['voluntarios'];
    if (volunteers is List) {
      return [
        for (final v in volunteers.whereType<Map>())
          if ((v['id']?.toString() ?? '').isNotEmpty)
            CoordinatorCurrentAssignment(
              volunteerId: v['id'].toString(),
              name: v['nombre']?.toString(),
              assignmentId: idsByVolunteer[v['id'].toString()],
            ),
      ];
    }
    return [
      for (final entry in idsByVolunteer.entries)
        CoordinatorCurrentAssignment(
          volunteerId: entry.key,
          assignmentId: entry.value,
        ),
    ];
  }

  /// Hace falta leer la bitácora si hay voluntarios en el tablero o si no se
  /// encontró la fila del caso.
  static bool needsLog(Map<String, dynamic>? boardRow) {
    if (boardRow == null) return true;
    final volunteers = boardRow['voluntarios'];
    return volunteers is List && volunteers.isNotEmpty;
  }
}
