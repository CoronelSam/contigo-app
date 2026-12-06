/// Traducciones al inglés de Coordinador: asignar voluntario (F3), rechazar documentos, pedir nueva captura y corrección de sección (F5).
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> coordinadorAccionesEnglish = {
  // Estados del caso
  'Borrador': 'Draft',
  'Captura': 'Capture',
  'En revisión': 'Under review',
  'Información adicional': 'Additional information',
  'En evaluación': 'Under evaluation',
  'Paquete al exterior': 'Package for abroad',
  'Completo': 'Complete',
  'Enviado': 'Sent',
  'Aceptado': 'Accepted',
  'Denegado': 'Declined',
  'Derivado a Honduras': 'Referred in Honduras',
  'Atendido en Honduras': 'Seen in Honduras',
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
  'Esta asignación no se puede cambiar desde la app.':
      'This assignment cannot be changed from the app.',
  'No se pudo confirmar la lista completa de voluntarios del caso.':
      'The full list of volunteers for this case could not be confirmed.',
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
