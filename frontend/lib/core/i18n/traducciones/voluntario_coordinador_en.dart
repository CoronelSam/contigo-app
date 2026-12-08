/// Traducciones al inglés de Voluntario (35–41) y del flujo principal del Coordinador (42–50).
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> voluntarioCoordinadorEnglish = {
  // Nuevas pantallas del coordinador (mensajes, avisos, historia, paquetes).
  'Ese voluntario ya está asignado a este caso.': 'That volunteer is already assigned to this case.',
  'El caso ya tiene un voluntario y la configuración no permite asignar otro. Usa «Reasignar».': 'This case already has a volunteer. Use Reassign.',
  'El caso ya terminó: no se le asignan voluntarios.': 'This case is closed and cannot receive volunteers.',
  'Esa asignación ya estaba cerrada. Actualiza la pantalla.': 'The assignment was already closed. Refresh the page.',
  'En el estado actual del caso no se pueden pedir correcciones.': 'Corrections cannot be requested in the current case state.',
  'Ya hay una corrección abierta para esta sección. La familia todavía no la ha guardado.': 'There is already an open correction for this section.',
  'El documento cambió de estado. Actualiza la pantalla e inténtalo de nuevo.': 'The document status changed. Refresh and try again.',
  'Hay una versión más reciente de este documento. Actualiza la pantalla.': 'There is a newer version of this document. Refresh the page.',
  'El caso ya no se puede modificar en su estado actual.': 'This case cannot be changed in its current state.',
  'Tu cuenta no tiene permiso para esta acción.': 'Your account does not have permission for this action.',
  'No se encontró el caso, el documento o la asignación. Actualiza la pantalla.': 'The case, document or assignment could not be found. Refresh the page.',
  'El servidor no aceptó los datos. Revísalos e inténtalo de nuevo.': 'The server rejected the data. Check it and try again.',
  'Mensajes con la familia': 'Messages with the family',
  'Familia': 'Family',
  'Tú': 'You',
  'Todavía no hay mensajes de la familia.': 'There are no messages from the family yet.',
  'Escribe un mensaje...': 'Write a message...',
  'Enviar mensaje': 'Send message',
  'Abrir archivo': 'Open file',
  'Adjuntar imagen o PDF': 'Attach image or PDF',
  'Ver mensajes anteriores': 'View older messages',
  'Archivo inválido o superior a 10 MB.': 'Invalid file or larger than 10 MB.',
  'El archivo supera los 10 MB.': 'The file is larger than 10 MB.',
  'Mensajes sin leer': 'Unread messages',
  'Notificaciones': 'Notifications',
  'Notificación': 'Notification',
  'No leídas': 'Unread',
  'Leídas': 'Read',
  'Todas': 'All',
  'Marcar todas como leídas': 'Mark all as read',
  'No hay notificaciones.': 'There are no notifications.',
  'Notificación leída. Abre el expediente desde el tablero.': 'Notification read. Open the case from the board.',
  'Ver más': 'Load more',
  'En preparación por la familia': 'Being prepared by the family',
  'Trabajo del equipo': 'Team workload',
  'Ver documento': 'View document',
  'Ver resultados OCR': 'View OCR results',
  'Resultados OCR': 'OCR results',
  'No hay páginas disponibles.': 'No pages available.',
  'No hay campos OCR disponibles.': 'No OCR fields available.',
  'Decisión registrada': 'Recorded decision',
  'Requiere evaluación': 'Requires evaluation',
  'Selecciona un destino.': 'Select a destination.',
  'Inicio': 'Start',
  'Cambio registrado': 'Change recorded',
  'Acepta': 'Accepts',
  'No acepta': 'Does not accept',
  'Pendiente': 'Pending',
  'No hay envíos registrados.': 'No shipments recorded.',
  'No hay respuestas registradas.': 'No responses recorded.',
  'Envíos registrados': 'Recorded shipments',
  'Respuestas registradas': 'Recorded responses',
  'Historial de paquetes': 'Package history',
  'Todavía no hay paquetes para este caso.': 'There are no packages for this case yet.',
  'Final': 'Final',
  'Borrador': 'Draft',
  'Tipo': 'Type',
  'Reintentar': 'Retry',
  'Falló la generación del PDF. Actualiza para intentar de nuevo.': 'PDF generation failed. Refresh to try again.',
  'No se pudo completar la operación. Inténtalo de nuevo.': 'Could not complete the operation. Please try again.',
  // Comunes y fragmentos de textos compuestos.
  'Paciente': 'Patient',
  'Campo': 'Field',
  'Campos': 'Fields',
  'Hojas': 'Sheets',
  'Páginas': 'Pages',
  'Página anterior': 'Previous page',
  'Página siguiente': 'Next page',
  'Abrir página': 'Open page',
  'Revisadas': 'Reviewed',
  'Procesamiento': 'Processing',
  'Progreso': 'Progress',
  'Paquete': 'Package',
  'Destino': 'Destination',
  'Asignación': 'Assignment',
  'Estado de solicitud': 'Request status',
  'Estado del expediente': 'Case file status',
  'Días en este estado': 'Days in this status',
  'casos': 'cases',
  'Sin fecha': 'No date',
  'No disponible': 'Not available',
  '(vacío)': '(empty)',
  'Leído': 'Read',
  'Revisado': 'Reviewed',
  'requiere comprobación': 'needs checking',
  'Requisitos pendientes': 'Pending requirements',
  'Revisa antes de confirmar.': 'Review before confirming.',
  'Ruta a registrar': 'Route to record',
  'Esta es una decisión del equipo autorizado.':
      'This decision belongs to the authorized team.',
  'Sugerencia del sistema': 'System suggestion',
  'Consentimientos registrados': 'Recorded consents',
  'Destino confirmado del paquete': 'Confirmed package destination',
  'Fecha del envío': 'Shipment date',
  'Fecha de respuesta': 'Response date',
  'Revisiones OCR': 'OCR reviews',
  'Abriendo…': 'Opening…',
  'Enviar': 'Send',
  'Registrar': 'Record',
  'Validar': 'Validate',
  'Corregir': 'Correct',
  'Buscar': 'Search',

  // Estados (volunteer_rules.dart y coordinator_rules.dart).
  'Todos los estados': 'All statuses',
  'Asignado': 'Assigned',
  'Pendiente de captura': 'Capture pending',
  'Captura en proceso': 'Capture in progress',
  'Abierta': 'Open',
  'Resuelta': 'Resolved',
  'Anulada': 'Voided',
  'Propuesto': 'Proposed',
  'Confirmado': 'Confirmed',
  'Corregido': 'Corrected',
  'En cola': 'Queued',
  'Generando': 'Generating',
  'Listo': 'Ready',
  'Falló': 'Failed',

  // Dudas del OCR (ocrDoubtReason).
  'El OCR no está seguro de esta lectura. Compárala con la foto.':
      'The OCR is not sure about this reading. Compare it with the photo.',
  'La fecha leída no existe o no tiene el formato del formulario.':
      'The date read does not exist or does not match the form’s format.',
  'La fecha leída está en el futuro.': 'The date read is in the future.',
  'El número leído no es válido.': 'The number read is not valid.',
  'El número leído está fuera del rango que acepta el formulario. Revisa el punto decimal.':
      'The number read is outside the range the form accepts. Check the decimal point.',
  'El valor leído no es una de las opciones del formulario.':
      'The value read is not one of the form’s options.',
  'El formulario no aceptaría el valor leído. Corrígelo con la foto.':
      'The form would not accept the value read. Correct it using the photo.',

  // 35: inicio del voluntario.
  'Inicio del voluntario': 'Volunteer home',
  'Gestiona únicamente los casos que tienes asignados.':
      'Manage only the cases assigned to you.',
  'Asignados': 'Assigned',
  'Por revisar': 'To review',
  'Capturas pendientes': 'Pending captures',
  'Revisados': 'Reviewed',
  'Ver casos asignados': 'See assigned cases',
  'El voluntario verifica el OCR y solicita nuevas capturas. La validación final del documento corresponde al coordinador.':
      'The volunteer checks the OCR and requests new captures. Final document validation is up to the coordinator.',

  // 36: casos asignados.
  'Elegir caso para captura': 'Choose a case to capture',
  'Casos asignados': 'Assigned cases',
  'Mis casos': 'My cases',
  'Busca por código o nombre del niño.': 'Search by code or child’s name.',
  'Buscar caso (2 caracteres o más)': 'Search case (2 or more characters)',
  'Estado de asignación': 'Assignment status',
  'Volver a listar': 'List again',
  'No hay casos asignados con estos filtros.':
      'No assigned cases match these filters.',

  // 37: caso asignado y captura en jornada.
  'Caso asignado': 'Assigned case',
  'Revisión de documentos': 'Document review',
  'Verifica el expediente del paciente asignado.':
      'Check the assigned patient’s case file.',
  'Este caso todavía no tiene requisitos documentales activos.':
      'This case does not have any active document requirements yet.',
  'Revisar OCR': 'Review OCR',
  'Historial de correcciones': 'Correction history',
  'Correcciones recientes': 'Recent corrections',
  'Aún no hay correcciones registradas.': 'No corrections recorded yet.',
  'Fotografía los documentos del caso asignado.':
      'Photograph the documents for the assigned case.',
  'Selecciona el tipo de documento': 'Choose the document type',
  'No hay documentos que se puedan capturar en esta etapa.':
      'There are no documents that can be captured at this stage.',
  'Toma una fotografía del documento': 'Take a photo of the document',
  '✓ Buena iluminación': '✓ Good lighting',
  '✓ Toda la hoja visible': '✓ The whole page visible',
  '✓ Evita sombras y reflejos': '✓ Avoid shadows and glare',
  'Comprueba que las páginas correspondan al paciente correcto y sean legibles.':
      'Check that the pages belong to the right patient and are readable.',
  'Nueva captura solicitada a la familia.':
      'New capture requested from the family.',
  'La validación o rechazo final de un documento corresponde al coordinador.':
      'Final validation or rejection of a document is up to the coordinator.',
  'Ver página': 'View page',
  'No se encontró la página.': 'The page was not found.',
  'Este documento es un PDF; se abrirá con el visor disponible en el dispositivo.':
      'This document is a PDF; it will open in the device’s viewer.',
  'No se pudo abrir el PDF.': 'Could not open the PDF.',
  'Abrir PDF': 'Open PDF',

  // 38–39: revisión y corrección del OCR.
  'Revisar texto extraído': 'Review extracted text',
  'Verifica cada dato propuesto por el OCR antes de confirmarlo.':
      'Check each value proposed by the OCR before confirming it.',
  'Campo confirmado': 'Field confirmed',
  'Campo corregido': 'Field corrected',
  'Confirmar revisión completa': 'Confirm full review',
  'Confirma o corrige todos los campos antes de finalizar la revisión.':
      'Confirm or correct every field before finishing the review.',
  'Ver confirmación': 'See confirmation',
  'La confianza automática no equivale a verificación humana. Cada campo debe revisarse.':
      'Automatic confidence is not the same as human verification. Every field must be reviewed.',
  'Corregir OCR': 'Correct OCR',
  'Corrección de campos': 'Field correction',
  'Comprueba los valores extraídos y guarda el dato correcto.':
      'Check the extracted values and save the correct one.',
  'Verifica la información con el documento original antes de corregirla.':
      'Check the information against the original document before correcting it.',
  'Valor leído por OCR': 'Value read by OCR',
  'Casilla marcada': 'Box checked',
  'Valor correcto': 'Correct value',
  'Valor corregido': 'Corrected value',
  'Respeta el formato de fecha que indica el documento.':
      'Use the date format shown on the document.',
  'Guardar corrección': 'Save correction',
  'Volver a revisar': 'Back to review',
  'Selecciona una opción.': 'Choose an option.',
  'Introduce un número válido.': 'Enter a valid number.',
  'Introduce la fecha del documento.': 'Enter the document date.',

  // 40: confirmar revisión e historial.
  'Confirmar revisión': 'Confirm review',
  'Revisa el resultado antes de marcarlo como revisado.':
      'Check the result before marking it as reviewed.',
  'Revisión finalizada': 'Review finished',
  'Revisión preparada': 'Review ready',
  'Campos revisados': 'Fields reviewed',
  'Esta operación confirma los valores OCR revisados. La validación final del documento corresponde al coordinador.':
      'This confirms the reviewed OCR values. Final document validation is up to the coordinator.',
  'Volver al expediente': 'Back to the case file',
  'Marcar como revisado': 'Mark as reviewed',
  'Historial de acciones': 'Action history',
  'Revisa las correcciones solicitadas.': 'Review the requested corrections.',
  'No hay correcciones registradas para este expediente.':
      'No corrections are recorded for this case file.',

  // 41: solicitar nueva captura.
  'Nueva captura': 'New capture',
  'Solicitar nueva captura': 'Request new capture',
  'Indica a la familia por qué debe volver a fotografiar el documento.':
      'Tell the family why they need to photograph the document again.',
  'Motivo de la solicitud': 'Reason for the request',
  'Imagen borrosa': 'Blurry image',
  'Página incompleta': 'Incomplete page',
  'Texto ilegible': 'Unreadable text',
  'Documento incorrecto': 'Wrong document',
  'Instrucciones para la familia (opcional)':
      'Instructions for the family (optional)',
  'Solicitar una nueva captura no significa rechazar la atención médica.':
      'Requesting a new capture does not mean rejecting medical care.',
  '¿Enviar solicitud de nueva captura?': 'Send the new capture request?',
  'Se notificará a la familia y se abrirá una corrección para este documento.':
      'The family will be notified and a correction will be opened for this document.',

  // 42–43: inicio del coordinador, tablero y actividad.
  'Coordinador': 'Coordinator',
  '¡Bienvenido, coordinador!': 'Welcome, coordinator!',
  'Gestiona y revisa los expedientes de las familias.':
      'Manage and review families’ case files.',
  'Completos': 'Complete',
  'Enviados': 'Sent',
  'Tablero de solicitudes': 'Request board',
  'Actividad reciente': 'Recent activity',
  'Actividad del sistema': 'System activity',
  'No hay actividad reciente registrada.': 'No recent activity recorded.',
  'Solicitudes': 'Requests',
  'Busca y filtra los casos.': 'Search and filter cases.',
  'Nombre del niño o código': 'Child’s name or code',
  'No se encontraron casos.': 'No cases found.',
  'Actividad': 'Activity',
  'Movimientos registrados en el sistema.': 'Activity recorded in the system.',
  'No hay actividad.': 'No activity.',

  // 44: expediente, historia clínica y bitácora.
  'Expediente': 'Case file',
  'Expediente del niño': 'Child’s case file',
  'Consulta los datos y revisiones del caso.':
      'See the case details and reviews.',
  'Historia clínica': 'Medical history',
  'Documentos y validación': 'Documents and validation',
  'Bitácora de cambios': 'Change log',
  'Paquete y envío': 'Package and shipment',
  'Información registrada de forma confidencial.':
      'Information recorded confidentially.',
  'Bitácora': 'Log',
  'Bitácora del expediente': 'Case file log',
  'Registro de modificaciones realizadas.': 'Record of changes made.',
  'No hay movimientos registrados.': 'No activity recorded.',

  // 45: validación.
  'Validación': 'Validation',
  'Validación del expediente': 'Case file validation',
  'Revisa la información y confirma que el expediente esté completo.':
      'Review the information and confirm the case file is complete.',
  'Validar documento': 'Validate document',
  'Confirmar expediente completo': 'Confirm complete case file',
  'Confirmar expediente': 'Confirm case file',
  'El sistema verificará todos los requisitos. ¿Deseas confirmar esta etapa?':
      'The system will check every requirement. Do you want to confirm this stage?',
  'Etapa confirmada correctamente.': 'Stage confirmed successfully.',
  'Confirma únicamente si ya revisaste las páginas y el OCR.':
      'Confirm only if you have already reviewed the pages and the OCR.',
  'Documento validado.': 'Document validated.',

  // 46: destino.
  'Confirmación del destino': 'Destination confirmation',
  'Revisa la sugerencia y registra una decisión autorizada.':
      'Review the suggestion and record an authorized decision.',
  'La sugerencia no constituye una decisión médica ni autorización de atención.':
      'The suggestion is not a medical decision or an authorization for care.',
  'Destino decidido': 'Decided destination',
  'Nombre del evaluador': 'Evaluator’s name',
  'Cargo del evaluador': 'Evaluator’s position',
  'Tipo de dictamen': 'Type of assessment',
  'Médico evaluador': 'Evaluating physician',
  'Comité médico': 'Medical committee',
  'Justificación del dictamen (mín. 30 caracteres)':
      'Assessment justification (min. 30 characters)',
  'Destino confirmado': 'Destination confirmed',
  'Confirmar destino': 'Confirm destination',
  'Completa la justificación (mínimo 30 caracteres), nombre y cargo del evaluador.':
      'Fill in the justification (at least 30 characters) and the evaluator’s name and position.',
  'Confirmar decisión de ruta': 'Confirm route decision',
  'Decisión de ruta registrada.': 'Route decision recorded.',

  // 47–48: paquete PDF.
  'Paquete PDF': 'PDF package',
  'Vista previa del PDF': 'PDF preview',
  'Revisa el paquete antes de compartir.':
      'Review the package before sharing it.',
  'La revisión del PDF es obligatoria antes del envío. El backend genera el archivo y devuelve enlaces temporales.':
      'Reviewing the PDF is required before sending. The server generates the file and returns temporary links.',
  'Generar paquete PDF': 'Generate PDF package',
  'Preparar otro paquete': 'Prepare another package',
  'Actualizar progreso': 'Refresh progress',
  'Revisar y confirmar el PDF': 'Review and confirm the PDF',
  'Paquete solicitado. Consulta su progreso.':
      'Package requested. Check its progress.',
  'El paquete no corresponde a esta solicitud.':
      'The package does not belong to this request.',
  'Generar PDF': 'Generate PDF',
  'Prepara los formularios y anexos del caso.':
      'Prepare the case forms and attachments.',
  'Borrador: permite revisar. Final: únicamente cuando el expediente esté COMPLETA y sin faltantes.':
      'Draft: for review. Final: only when the case file is COMPLETE with nothing missing.',
  'Generar borrador': 'Generate draft',
  'Generar paquete final': 'Generate final package',
  'Revisión PDF': 'PDF review',
  'Revisa anexos y advertencias antes de confirmar.':
      'Review attachments and warnings before confirming.',
  'Abre cada página para revisar el contenido original del PDF.':
      'Open each page to review the PDF’s original content.',
  'El paquete borrador se puede revisar, pero debes generar el paquete final para compartirlo.':
      'You can review the draft package, but you must generate the final package to share it.',
  'Confirmar revisión y abrir PDF completo':
      'Confirm review and open full PDF',
  'Abrir PDF completo': 'Open full PDF',
  'No se pudo abrir el PDF completo.': 'Could not open the full PDF.',
  'No se pudo abrir la página del PDF.': 'Could not open the PDF page.',
  'El servidor no devolvió el enlace del PDF.':
      'The server did not return the PDF link.',
  'La revisión quedó registrada, pero no se pudo abrir el PDF.':
      'The review was recorded, but the PDF could not be opened.',
  'Falló la generación del PDF': 'PDF generation failed',

  // 49: registrar envío.
  'Registrar envío': 'Record shipment',
  'Registra el envío externo a Shriners.':
      'Record the shipment sent to Shriners.',
  'El backend no envía automáticamente documentos a Shriners. Esta pantalla registra un envío que ya ocurrió.':
      'The system does not send documents to Shriners automatically. This screen records a shipment that already happened.',
  'Esto registra un envío realizado fuera de la aplicación. ¿Confirmas que el envío ya se efectuó?':
      'This records a shipment made outside the app. Do you confirm the shipment has already been made?',
  'Método de envío': 'Shipping method',
  'Mensajería': 'Courier',
  'Portal': 'Portal',
  'Entrega personal': 'Hand delivery',
  'N.º de guía (opcional)': 'Tracking number (optional)',
  'Observaciones (opcional)': 'Notes (optional)',
  'Envío registrado': 'Shipment recorded',
  'Envío registrado.': 'Shipment recorded.',

  // 50: registrar respuesta.
  'Respuesta': 'Response',
  'Registrar respuesta': 'Record response',
  'Registra la respuesta comunicada por Shriners.':
      'Record the response communicated by Shriners.',
  'Requiere más información': 'More information needed',
  'Registrar una respuesta no equivale a prometer atención. Solo registra lo que fue comunicado oficialmente.':
      'Recording a response is not a promise of care. Only record what was officially communicated.',
  'Guardar respuesta': 'Save response',
  'Confirmar respuesta': 'Confirm response',
  'Verifica que exista una respuesta oficial antes de registrarla.':
      'Make sure there is an official response before recording it.',
  'Respuesta registrada.': 'Response recorded.',
};
