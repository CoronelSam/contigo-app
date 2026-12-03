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
