/// Reglas de presentación del voluntario. Los permisos efectivos siguen
/// siendo responsabilidad del backend y se validan en cada petición.
const volunteerCaseStates = <String, String>{
  '': 'Todos los estados',
  'asignado': 'Asignado',
  'pendiente_captura': 'Pendiente de captura',
  'captura_en_proceso': 'Captura en proceso',
  'en_revision': 'En revisión',
  'revisado': 'Revisado',
};

/// Un documento previamente capturado no se vuelve a capturar de oficio.
/// El servidor decide si hay autorización para sustituir versiones.
bool volunteerMayCaptureRequirement(Map<String, dynamic> requirement) {
  final type = requirement['tipoDocumento'];
  if (type is! Map || type['id'] == null) return false;
  if (requirement['cubiertoPorFormulario'] == true) return false;
  final status = requirement['estado']?.toString().toUpperCase() ?? 'FALTA';
  return status == 'FALTA' || status == 'RECHAZADO';
}

/// El cierre de OCR debe habilitarse solo cuando una persona revisó cada campo.
bool ocrReviewComplete(List<Map<String, dynamic>> fields) {
  return fields.isNotEmpty &&
      fields.every((field) {
        final state = field['estado']?.toString().toLowerCase();
        return state == 'confirmado' || state == 'corregido';
      });
}

/// Por qué el OCR marcó un campo como dudoso (`motivoDudoso` del backend), en
/// palabras para el voluntario. `null` si no hay motivo. Un número sin su
/// punto decimal (32 en vez de 3.2) llega como fuera de rango.
String? ocrDoubtReason(String? reason) => switch (reason) {
      null || '' => null,
      'CONFIANZA_BAJA' =>
        'El OCR no está seguro de esta lectura. Compárala con la foto.',
      'FECHA_INVALIDA' =>
        'La fecha leída no existe o no tiene el formato del formulario.',
      'FECHA_FUTURA' => 'La fecha leída está en el futuro.',
      'NUMERO_INVALIDO' => 'El número leído no es válido.',
      'MUY_GRANDE' || 'MUY_PEQUENO' =>
        'El número leído está fuera del rango que acepta el formulario. Revisa el punto decimal.',
      'VALOR_NO_PERMITIDO' =>
        'El valor leído no es una de las opciones del formulario.',
      _ => 'El formulario no aceptaría el valor leído. Corrígelo con la foto.',
    };

/// Estado de una corrección (`solicitudes_correccion.estado`), en palabras.
String volunteerCorrectionState(String? state) => switch (state) {
      'abierta' => 'Abierta',
      'resuelta' => 'Resuelta',
      'anulada' => 'Anulada',
      final other => other ?? '',
    };

/// Estado de un campo extraído por el OCR (`campos_extraidos.estado`).
String ocrFieldState(String? state) => switch (state) {
      'confirmado' => 'Confirmado',
      'corregido' => 'Corregido',
      null || 'propuesto' => 'Propuesto',
      final other => other,
    };
