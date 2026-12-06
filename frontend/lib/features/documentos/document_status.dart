/// Reglas de presentación de documentos. Los estados vienen del backend.
String documentStatusLabel(String? status) => switch (status) {
      'VALIDADO' => 'Validado',
      'CAPTURADO' => 'Capturado · en revisión',
      'RECHAZADO' => 'Requiere nueva captura',
      _ => 'Pendiente',
    };

/// El backend decide si una nueva versión está permitida; el cliente evita
/// ofrecer el reemplazo de uno ya validado.
bool mayCaptureDocument(String? status) => status != 'VALIDADO';

bool canSubmitRequest(String? state) => const {
      'CAPTURA',
      'INFO_ADICIONAL',
      'PAQUETE_EXTERIOR',
    }.contains(state);

String ocrStatusText(String? status) => switch (status) {
      // Estados de `extracciones.estado` en el backend; los demás se conservan
      // por compatibilidad.
      'en_cola' || 'pendiente' || 'PENDIENTE' => 'OCR pendiente',
      'procesando' || 'PROCESANDO' => 'OCR en procesamiento',
      'por_confirmar' ||
      'completado' ||
      'COMPLETADO' ||
      'extraido' ||
      'EXTRAIDO' =>
        'OCR procesado; revisión humana pendiente',
      'confirmada' || 'confirmado' || 'CONFIRMADO' => 'OCR revisado',
      'cancelada' => 'OCR cancelado',
      'fallida' ||
      'error' ||
      'ERROR' ||
      'fallido' ||
      'FALLIDO' =>
        'El OCR requiere atención del equipo',
      null => 'Procesamiento OCR no registrado',
      _ => 'OCR: $status',
    };
