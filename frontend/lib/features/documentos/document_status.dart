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
      'pendiente' || 'PENDIENTE' => 'OCR pendiente',
      'procesando' || 'PROCESANDO' => 'OCR en procesamiento',
      'completado' ||
      'COMPLETADO' ||
      'extraido' ||
      'EXTRAIDO' =>
        'OCR procesado; revisión humana pendiente',
      'confirmado' || 'CONFIRMADO' => 'OCR revisado',
      'error' ||
      'ERROR' ||
      'fallido' ||
      'FALLIDO' =>
        'El OCR requiere atención del equipo',
      null => 'Procesamiento OCR no registrado',
      _ => 'OCR: $status',
    };
