/// Traducciones al inglés de Coordinador: asignar voluntario (F3), rechazar documentos, pedir nueva captura y corrección de sección (F5).
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> coordinadorAccionesEnglish = {
  // Estados del caso
  'Borrador': 'Draft',
  'Captura': 'Capture',
  'En revisión': 'Under review',
  'Información adicional': 'Additional information',
  'En evaluación': 'In evaluation',
  'Paquete al exterior': 'Package for abroad',
  // En femenino: el estado es de la solicitud.
  'Completa': 'Complete',
  'Enviada': 'Sent',
  'Aceptada': 'Accepted',
  'Aceptado': 'Accepted',
  'Denegada': 'Declined',
  'Derivada a Honduras': 'Referred in Honduras',
  'Atendida en Honduras': 'Seen in Honduras',
  'Pendiente de validación': 'Pending validation',
  'Primero confirma el expediente completo. El destino se decide cuando el expediente pasa a evaluación.':
      'First confirm the complete case file. The destination is decided once the case moves to evaluation.',
  'La familia todavía está completando la solicitud. El destino se decide cuando el expediente pasa a evaluación.':
      'The family is still completing the request. The destination is decided once the case moves to evaluation.',
  'El destino ya no se puede modificar en este estado.':
      'The destination can no longer be changed in this status.',
  'CONTIGO no envía automáticamente documentos a Shriners. Esta pantalla registra un envío que ya ocurrió.':
      'CONTIGO does not send documents to Shriners automatically. This screen records a shipment that already happened.',
  'La respuesta de Shriners se registra cuando la solicitud está enviada.':
      'The Shriners response is recorded once the request has been sent.',
  'La revisión del PDF es obligatoria antes del envío. CONTIGO genera el archivo y lo comparte mediante enlaces temporales.':
      'Reviewing the PDF is required before sending. CONTIGO generates the file and shares it through temporary links.',
  'N.º de guía': 'Tracking number',
  'Ordenados por tiempo en el estado actual: primero los que llevan más tiempo esperando.':
      'Sorted by time in the current status: those waiting the longest come first.',
  'Selecciona el resultado de la respuesta.': 'Select the response result.',
  'Selecciona un resultado': 'Select a result',
  'caso': 'case',
  'Envíos registrados': 'Recorded shipments',
  'Respuestas de Shriners': 'Shriners responses',
  'Imagen': 'Image',
  'Archivo': 'File',
  'Documento PDF': 'PDF document',
  'No se pudo abrir el archivo': 'The file could not be opened',
  'Sin estado': 'No status',
  'Estado del caso': 'Case status',
  'Caso': 'Case',

  // Errores del backend por código
  'Ese voluntario ya está asignado a este caso.':
      'That volunteer is already assigned to this case.',
  'El caso ya tiene un voluntario y la configuración no permite asignar otro. Usa «Reasignar».':
      'This case already has a volunteer and the settings do not allow another one. Use “Reassign”.',
  'El caso ya terminó: no se le asignan voluntarios.':
      'This case is closed: volunteers cannot be assigned.',
  'Esa asignación ya estaba cerrada. Actualiza la pantalla.':
      'That assignment was already closed. Refresh the screen.',
  'En el estado actual del caso no se pueden pedir correcciones.':
      'Corrections cannot be requested in the current case status.',
  'Ya hay una corrección abierta para esta sección. La familia todavía no la ha guardado.':
      'There is already an open correction for this section. The family has not saved it yet.',
  'El documento cambió de estado. Actualiza la pantalla e inténtalo de nuevo.':
      'The document status changed. Refresh the screen and try again.',
  'Hay una versión más reciente de este documento. Actualiza la pantalla.':
      'There is a newer version of this document. Refresh the screen.',
  'El caso ya no se puede modificar en su estado actual.':
      'The case can no longer be changed in its current status.',
  'Tu cuenta no tiene permiso para esta acción.':
      'Your account does not have permission for this action.',
  'No se encontró el caso, el documento o la asignación. Actualiza la pantalla.':
      'The case, document or assignment was not found. Refresh the screen.',
  'El servidor no aceptó los datos. Revísalos e inténtalo de nuevo.':
      'The server did not accept the data. Check it and try again.',

  // F3: asignar voluntario
  'Voluntario': 'Volunteer',
  'Voluntarios': 'Volunteers',
  'Voluntario del caso': 'Case volunteer',
  'Asigna o cambia al voluntario que acompaña la captura de documentos.':
      'Assign or change the volunteer who supports document capture.',
  'Asignación vigente': 'Current assignment',
  'Este caso no tiene voluntario asignado.':
      'This case has no assigned volunteer.',
  'Voluntario asignado': 'Assigned volunteer',
  'Asignar voluntario': 'Assign volunteer',
  'Asignar otro voluntario': 'Assign another volunteer',
  'Asignar': 'Assign',
  'Reasignar': 'Reassign',
  'Reasignar caso': 'Reassign case',
  'Cerrar asignación': 'Close assignment',
  'El caso terminó: no se asignan voluntarios.':
      'The case is closed: volunteers cannot be assigned.',
  'Al reasignar o cerrar, el voluntario anterior deja de ver el caso de inmediato. El voluntario nuevo recibe un aviso.':
      'When you reassign or close, the previous volunteer immediately loses access to the case. The new volunteer receives a notification.',
  'podrá ver este caso y capturar sus documentos. Recibirá un aviso.':
      'will be able to see this case and capture its documents. They will receive a notification.',
  'Nuevo voluntario': 'New volunteer',
  'Voluntario anterior': 'Previous volunteer',
  'El voluntario anterior dejará de ver el caso de inmediato.':
      'The previous volunteer will immediately lose access to the case.',
  'dejará de ver este caso de inmediato. El caso no se cierra.':
      'will immediately lose access to this case. The case stays open.',
  'Notas internas (opcional)': 'Internal notes (optional)',
  'Voluntario asignado.': 'Volunteer assigned.',
  'Caso reasignado.': 'Case reassigned.',
  'Asignación cerrada.': 'Assignment closed.',
  'Elige a un voluntario activo. La carga indica cuántos casos tiene asignados ahora.':
      'Choose an active volunteer. The workload shows how many cases they currently have.',
  'Nombre del voluntario': 'Volunteer name',
  'Buscar / actualizar': 'Search / refresh',
  'No se encontraron voluntarios activos.': 'No active volunteers found.',
  'Casos activos': 'Active cases',
  'Ya asignado a este caso': 'Already assigned to this case',
  'Página': 'Page',

  // F5: motivos de corrección
  'La imagen está borrosa': 'The image is blurry',
  'La página está cortada o incompleta': 'The page is cut off or incomplete',
  'El texto no se puede leer': 'The text cannot be read',
  'No es el documento que se pidió': 'This is not the requested document',
  'No cumple con lo que se pide': 'It does not meet the requirement',
  'Falta información': 'Some information is missing',
  'Hay información incorrecta': 'Some information is incorrect',
  'Otro motivo': 'Other reason',

  // F5: pantallas de corrección
  'Rechazar': 'Reject',
  'Rechazar documento': 'Reject document',
  'Pedir nueva captura': 'Request new capture',
  'Pedir corrección': 'Request correction',
  'Corregir sección': 'Correct section',
  'Corrección': 'Correction',
  'Motivo': 'Reason',
  'Enviar solicitud': 'Send request',
  'Enviando…': 'Sending…',
  'Indica a la familia qué debe corregir, en lenguaje claro.':
      'Tell the family what they need to correct, in plain language.',
  'Indicaciones para la familia (obligatorias)':
      'Instructions for the family (required)',
  'Indicaciones para la familia (opcional)':
      'Instructions for the family (optional)',
  'El documento quedará rechazado y la familia recibirá un aviso para enviarlo de nuevo. Rechazar un documento no es rechazar la solicitud.':
      'The document will be rejected and the family will be notified to send it again. Rejecting a document does not reject the request.',
  'La familia recibirá un aviso para volver a fotografiar o subir este documento.':
      'The family will be notified to photograph or upload this document again.',
  'La familia podrá editar solo esta sección y recibirá un aviso. La corrección se cierra cuando la familia guarda la sección.':
      'The family will be able to edit only this section and will be notified. The correction closes when the family saves the section.',
  'Al enviarla, el caso pasará a Información adicional.':
      'Once sent, the case will move to Additional information.',
  '¿Rechazar este documento?': 'Reject this document?',
  '¿Pedir una nueva captura?': 'Request a new capture?',
  '¿Pedir la corrección de esta sección?':
      'Request a correction for this section?',
  'El caso pasará a Información adicional y la familia recibirá un aviso.':
      'The case will move to Additional information and the family will be notified.',
  'La familia recibirá un aviso.': 'The family will be notified.',
  'Una corrección no es una decisión médica ni rechaza la atención del niño.':
      'A correction is not a medical decision and does not deny care for the child.',
  'Puedes devolver documentos o secciones a la familia para que los corrija.':
      'You can send documents or sections back to the family for correction.',
  'En este estado no se pueden devolver documentos ni pedir correcciones.':
      'In this status, documents cannot be sent back and corrections cannot be requested.',
  'No se pudieron cargar las correcciones abiertas.':
      'Could not load the open corrections.',
  'No hay correcciones abiertas en este caso.':
      'There are no open corrections in this case.',
  'Correcciones abiertas': 'Open corrections',

  // F5: validación y resultado
  'Elige un motivo.': 'Choose a reason.',
  'Esta sección no admite correcciones desde la app.':
      'This section cannot be sent back for correction from the app.',
  'Explica a la familia qué debe corregir.':
      'Explain to the family what they need to correct.',
  'Las indicaciones admiten hasta 1000 caracteres.':
      'Instructions can be up to 1000 characters long.',
  'Corrección enviada. El caso pasó a Información adicional y la familia recibió un aviso.':
      'Correction sent. The case moved to Additional information and the family was notified.',
  'Corrección enviada. La familia recibió un aviso para corregirla.':
      'Correction sent. The family was notified so they can correct it.',
};
