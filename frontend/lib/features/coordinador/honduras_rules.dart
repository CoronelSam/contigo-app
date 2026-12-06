/// Reglas de la ruta Honduras en el módulo coordinador (F4). Sin dependencias de Flutter.
///
/// Siguen el contrato de `backend/src/modules/ruta`: en qué estado del caso se permite cada
/// acción, cómo se arma cada cuerpo y qué mensaje claro corresponde a cada error.
class HondurasRules {
  HondurasRules._();

  static const honduras = 'HONDURAS';
  static const inEvaluation = 'EN_EVALUACION';
  static const referredHn = 'DERIVADA_HN';
  static const attendedHn = 'ATENDIDA_HN';

  /// Estados desde los que el backend reabre la evaluación.
  static const reopenableStates = {
    'PAQUETE_EXTERIOR',
    'DERIVADA_HN',
    'DENEGADA',
  };

  /// Resultados que se registran sobre una cita programada.
  static const outcomes = ['atendida', 'no_asistio', 'cancelada'];

  static const minReasonLength = 10;
  static const maxTextLength = 2000;

  static final _hourPattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');
  static final _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  // --- Fechas y horas

  /// Fecha sin hora, `YYYY-MM-DD`.
  static String isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// Hora de 24 horas, `HH:MM`.
  static String hourMinute(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// `HH:MM` → hora y minuto; `null` si no tiene ese formato.
  static ({int hour, int minute})? parseHour(String? value) {
    final match = _hourPattern.firstMatch(value?.trim() ?? '');
    if (match == null) return null;
    return (hour: int.parse(match[1]!), minute: int.parse(match[2]!));
  }

  /// `YYYY-MM-DD` → fecha local; `null` si no es una fecha válida.
  static DateTime? parseIsoDate(String? value) {
    final match = _datePattern.firstMatch(value?.trim() ?? '');
    if (match == null) return null;
    final date = DateTime(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    return isoDate(date) == value!.trim() ? date : null;
  }

  // --- Qué se puede hacer según el estado del caso

  /// Primera derivación: caso en evaluación con la ruta Honduras decidida.
  static bool canCreateReferral(String state, String? route) =>
      state == inEvaluation && route == honduras;

  /// En DERIVADA_HN, un nuevo POST reprograma: cancela la cita vigente y crea otra.
  static bool canScheduleNewAppointment(String state) => state == referredHn;

  static bool canReopen(String state) => reopenableStates.contains(state);

  /// La sección de ruta aparece en el detalle del caso solo cuando tiene algo que mostrar.
  static bool showsSection(String state, String? route, int appointments) =>
      canCreateReferral(state, route) ||
      state == referredHn ||
      state == attendedHn ||
      appointments > 0 ||
      canReopen(state);

  /// Solo las citas con `actualizable: true` aceptan `PATCH /derivaciones-locales/:id`.
  static bool isUpdatable(Map<String, dynamic> appointment) =>
      appointment['actualizable'] == true;

  /// Acciones disponibles sobre una cita, en el orden en que se muestran.
  static List<String> appointmentActions(Map<String, dynamic> appointment) =>
      isUpdatable(appointment)
      ? const ['cambiar_cita', 'atendida', 'no_asistio', 'cancelada']
      : const [];

  /// Volver a evaluación solo se combina con `no_asistio` o `cancelada`.
  static bool allowsBackToEvaluation(String outcome) =>
      outcome == 'no_asistio' || outcome == 'cancelada';

  /// La cita que se puede cambiar o cerrar, si la hay.
  static Map<String, dynamic>? updatableAppointment(
    List<Map<String, dynamic>> appointments,
  ) {
    for (final appointment in appointments) {
      if (isUpdatable(appointment)) return appointment;
    }
    return null;
  }

  // --- Validación

  /// Motivo de la reapertura: de 10 a 2000 caracteres sin contar espacios al inicio o al final.
  static bool isValidReason(String reason) {
    final length = reason.trim().length;
    return length >= minReasonLength && length <= maxTextLength;
  }

  static bool isPastDate(DateTime date, DateTime today) =>
      isoDate(date).compareTo(isoDate(today)) < 0;

  // --- Cuerpos de las peticiones

  /// `GET /proveedores-locales` con los filtros que acepta el backend.
  static String providersPath({String? specialty, String? department}) {
    final query = <String, String>{
      if (specialty != null && specialty.isNotEmpty) 'especialidad': specialty,
      if (department != null && department.isNotEmpty)
        'departamento': department,
    };
    return query.isEmpty
        ? '/proveedores-locales'
        : '/proveedores-locales?${Uri(queryParameters: query).query}';
  }

  /// `POST /solicitudes/:id/derivaciones-locales`.
  static Map<String, dynamic> referralPayload({
    required String providerId,
    required String specialty,
    required DateTime date,
    String? hour,
    String? notes,
  }) {
    final cleanNotes = notes?.trim() ?? '';
    return {
      'proveedorId': providerId,
      'especialidad': specialty,
      'fechaCita': isoDate(date),
      if (hour != null) 'horaCita': hour,
      if (cleanNotes.isNotEmpty) 'observaciones': cleanNotes,
    };
  }

  /// `PATCH /derivaciones-locales/:id` con el resultado de la cita. No lleva fecha ni hora:
  /// el backend no las combina con `estado`.
  static Map<String, dynamic> outcomePayload(
    String outcome, {
    bool backToEvaluation = false,
    String? notes,
    String? previousNotes,
  }) {
    if (!outcomes.contains(outcome)) {
      throw ArgumentError.value(outcome, 'outcome', 'Resultado no permitido');
    }
    return {
      'estado': outcome,
      if (backToEvaluation && allowsBackToEvaluation(outcome))
        'volverAEvaluacion': true,
      ..._notesChange(notes, previousNotes),
    };
  }

  /// `PATCH /derivaciones-locales/:id` con lo que cambió de la cita. Vacío si nada cambió.
  /// Una hora `null` quita la hora; unas observaciones vacías las quitan.
  static Map<String, dynamic> changePayload({
    required DateTime date,
    String? hour,
    String? notes,
    String? previousDate,
    String? previousHour,
    String? previousNotes,
  }) {
    final newDate = isoDate(date);
    return {
      if (newDate != previousDate) 'fechaCita': newDate,
      if (hour != _clean(previousHour)) 'horaCita': hour,
      ..._notesChange(notes, previousNotes),
    };
  }

  /// Cambiar la fecha o la hora avisa a la familia; las observaciones solas, no.
  static bool changesSchedule(Map<String, dynamic> payload) =>
      payload.containsKey('fechaCita') || payload.containsKey('horaCita');

  /// `POST /solicitudes/:id/reabrir-evaluacion`.
  static Map<String, dynamic> reopenPayload(String reason) {
    if (!isValidReason(reason)) {
      throw ArgumentError.value(reason, 'reason', 'Motivo demasiado corto');
    }
    return {'motivo': reason.trim()};
  }

  static String? _clean(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static Map<String, dynamic> _notesChange(String? notes, String? previous) {
    if (notes == null) return const {};
    final now = _clean(notes);
    return now == _clean(previous) ? const {} : {'observaciones': now};
  }

  // --- Textos en lenguaje claro (en español; la UI los traduce)

  static String routeLabel(String? route) => switch (route) {
    'HONDURAS' => 'Atención en Honduras',
    'MEXICO' => 'Hospital Shriners México',
    'INTERNACIONAL' => 'Programa internacional',
    _ => 'Sin decidir',
  };

  static String caseStateLabel(String state) => switch (state) {
    'EN_EVALUACION' => 'En evaluación',
    'DERIVADA_HN' => 'Derivado a atención en Honduras',
    'ATENDIDA_HN' => 'Atendido en Honduras',
    'PAQUETE_EXTERIOR' => 'Preparando el paquete para el exterior',
    'DENEGADA' => 'Denegada',
    _ => state.replaceAll('_', ' '),
  };

  static String appointmentStatusLabel(String status) => switch (status) {
    'programada' => 'Programada',
    'atendida' => 'Atendida',
    'no_asistio' => 'No asistió',
    'cancelada' => 'Cancelada',
    _ => status.replaceAll('_', ' '),
  };

  static String providerTypeLabel(String type) => switch (type) {
    'hospital_publico' => 'Hospital público',
    'hospital_privado' => 'Hospital privado',
    'clinica' => 'Clínica',
    'jornada_medica' => 'Jornada médica',
    _ => type.replaceAll('_', ' '),
  };

  /// Etiqueta de una especialidad del catálogo `especialidad_medica`; si no está, el código.
  static String specialtyLabel(
    String code,
    List<Map<String, dynamic>> catalog,
  ) => catalog
      .where((item) => item['codigo'] == code)
      .map((item) => item['etiqueta']?.toString() ?? '')
      .firstWhere(
        (label) => label.isNotEmpty,
        orElse: () => code.replaceAll('_', ' '),
      );

  /// Qué pasa en el caso según el estado (lenguaje claro, nunca un diagnóstico).
  static String stageExplanation(
    String state,
    String? route,
    bool hasUpdatableAppointment,
  ) {
    if (canCreateReferral(state, route)) {
      return 'Ruta Honduras decidida. Falta programar la cita con un proveedor local; el caso sigue en evaluación hasta entonces.';
    }
    switch (state) {
      case referredHn:
        return hasUpdatableAppointment
            ? 'El caso está derivado a un proveedor local. Registra el resultado cuando ocurra la cita.'
            : 'No hay una cita vigente. Programa una nueva cita o reabre la evaluación de ruta.';
      case attendedHn:
        return 'El niño fue atendido en Honduras. El seguimiento del caso terminó.';
      case 'PAQUETE_EXTERIOR':
        return 'El caso prepara el paquete para el exterior. Si hace falta, puedes reabrir la evaluación de ruta.';
      case 'DENEGADA':
        return 'Shriners no aceptó el caso. Puedes reabrir la evaluación para buscar atención en Honduras.';
      default:
        return 'Historial de citas en Honduras del caso.';
    }
  }

  /// Advertencia antes de reabrir, según desde dónde se reabre.
  static String reopenWarning(String state) => switch (state) {
    'DERIVADA_HN' =>
      'El caso volverá a "En evaluación", sin ruta decidida, y la cita programada se cancelará. Después podrás registrar una nueva decisión de ruta.',
    'PAQUETE_EXTERIOR' =>
      'El caso volverá a "En evaluación", sin ruta ni paquete decididos. Después podrás registrar una nueva decisión de ruta.',
    _ =>
      'El caso volverá a "En evaluación" para buscar atención en Honduras u otra ruta.',
  };

  /// Confirmación antes de registrar el resultado de una cita.
  static String outcomeConfirmation(String outcome, bool backToEvaluation) {
    if (outcome == 'atendida') {
      return '¿Registrar que el niño fue atendido en esta cita? El caso pasará a "Atendido en Honduras" y el seguimiento terminará.';
    }
    final back = backToEvaluation && allowsBackToEvaluation(outcome);
    if (outcome == 'no_asistio') {
      return back
          ? '¿Registrar que no asistió a la cita y volver a evaluar la ruta? Se quitará la ruta decidida y el caso volverá a evaluación.'
          : '¿Registrar que no asistió a la cita? El caso seguirá derivado a Honduras para programar una nueva cita. Este cambio no envía un aviso a la familia.';
    }
    return back
        ? '¿Cancelar esta cita y volver a evaluar la ruta? Se quitará la ruta decidida y el caso volverá a evaluación.'
        : '¿Cancelar esta cita? El caso seguirá derivado a Honduras para programar una nueva cita. Este cambio no envía un aviso a la familia.';
  }

  /// Mensaje claro para cada código de error del backend; si no se conoce, el del servidor.
  static String errorMessage(String? code, String fallback) => switch (code) {
    'DERIVACION_SIN_RUTA_HONDURAS' =>
      'Primero registra la decisión de ruta Honduras para este caso.',
    'DERIVACION_NO_PERMITIDA' =>
      'El estado actual del caso no permite programar una cita. Actualiza la información.',
    'DERIVACION_PROVEEDOR_INVALIDO' =>
      'El proveedor ya no está activo o no atiende esa especialidad. Elige otro proveedor.',
    'DERIVACION_FECHA_PASADA' =>
      'La fecha de la cita no puede ser anterior a hoy.',
    'DERIVACION_REQUISITOS_PENDIENTES' =>
      'Faltan documentos obligatorios para la atención en Honduras. Revísalos en "Documentos y validación" antes de derivar.',
    'DERIVACION_NO_VIGENTE' =>
      'Esta cita ya fue reemplazada o el caso ya no está derivado. Actualiza la información.',
    'DERIVACION_ESTADO_INVALIDO' =>
      'Esta cita ya no está programada. Actualiza la información.',
    'SOLICITUD_TRANSICION_INVALIDA' =>
      'La evaluación solo se reabre si el caso está derivado a Honduras, preparando el paquete para el exterior o denegado.',
    'VALIDACION' =>
      'Algunos datos no son válidos. Revisa el formulario e inténtalo de nuevo.',
    'NO_ENCONTRADO' =>
      'No se encontró el caso o la cita. Actualiza la información.',
    'SIN_PERMISO' => 'Tu usuario no tiene permiso para esta acción.',
    _ => fallback,
  };
}
