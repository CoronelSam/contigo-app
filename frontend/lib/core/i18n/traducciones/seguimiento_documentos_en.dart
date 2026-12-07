/// Traducciones al inglés de Familia: documentos (22–29) y seguimiento del caso (30–34).
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> seguimientoDocumentosEnglish = {
  // Encabezado de área de FamilyStepHeader (todas las pantallas).
  'ÁREA FAMILIAR': 'FAMILY AREA',
  'SOLICITUD MÉDICA': 'MEDICAL REQUEST',
  'DOCUMENTOS': 'DOCUMENTS',
  'SEGUIMIENTO': 'FOLLOW-UP',
  'VOLUNTARIADO': 'VOLUNTEERING',
  'COORDINACIÓN': 'COORDINATION',
  'ADMINISTRACIÓN': 'ADMINISTRATION',

  // Fragmentos de textos compuestos ('Caso X', 'Fecha: X', …).
  'Estado': 'Status',
  'Estado actual': 'Current status',
  'Ruta': 'Route',
  'Por definir': 'To be determined',
  'Cita': 'Appointment',
  'Fecha': 'Date',
  'Hora': 'Time',
  'Hora por confirmar': 'Time to be confirmed',
  'Por confirmar': 'To be confirmed',
  'Resultado': 'Result',
  'Modalidad': 'Method',
  'Formulario médico': 'Medical form',
  'Pendientes': 'Pending items',
  'Horario': 'Hours',
  'Sin leer': 'Unread',
  'Equipo CONTIGO': 'CONTIGO Team',
  'Niño': 'Child',
  'Niño o niña': 'Child',
  'Tú': 'You',
  'Leído': 'Read',
  'Completado': 'Completed',
  'En curso': 'In progress',
  'Pendiente': 'Pending',
  'Información adicional solicitada': 'Additional information requested',
  'Sin fecha registrada': 'No date recorded',
  'Páginas en el servidor': 'Pages on the server',
  'Subiendo página': 'Uploading page',
  'de': 'of',
  'enviados para revisión': 'sent for review',
  'aprobados de': 'approved out of',
  'Requerido': 'Required',
  'Cubierto por formulario': 'Covered by the form',
  'Elementos pendientes': 'Pending items',
  'No se envió el mensaje': 'The message was not sent',
  'No se pudo adjuntar': 'Could not attach the file',

  // Etapas del seguimiento (followupLabel).
  'Solicitud creada': 'Request created',
  'Captura de información': 'Information entry',
  'En revisión del expediente': 'Case file under review',
  'Evaluación de la ruta de atención': 'Care route evaluation',
  'Próximos pasos': 'Next steps',
  'Derivación en Honduras': 'Referral in Honduras',
  'Atención en Honduras': 'Care in Honduras',
  'Preparación de documentos para el exterior':
      'Preparing documents for care abroad',
  'Expediente completo': 'Case file complete',
  'Documentación enviada': 'Documents sent',
  'Respuesta registrada': 'Response recorded',

  // Códigos del expediente (followup_data.dart).
  'Completa': 'Complete',
  'Incompleta': 'Incomplete',
  'Sin empezar': 'Not started',
  'Sección': 'Section',
  'Profesional de salud': 'Health professional',
  'Consentimiento': 'Consent',
  'Requisito': 'Requirement',
  'Falta': 'Missing',
  'Rechazado': 'Rejected',
  'Sin validar': 'Not validated',
  'Pendiente de revisión': 'Pending review',
  'Firma pendiente': 'Signature pending',
  'Falta la certificación médica': 'Medical certification missing',
  'Autorización para divulgar información médica':
      'Authorization to disclose medical information',
  'Uso de fotografías e historias con fines de difusión':
      'Use of photos and stories for outreach',
  'Consentimiento para atención por telesalud': 'Consent for telehealth care',
  'Condiciones de la atención': 'Terms of care',
  'Desde la app': 'In the app',
  'Por fotos': 'By photos',
  'Sin elegir': 'Not chosen',

  // Estados de documentos y OCR (document_status.dart).
  'Validado': 'Validated',
  'Capturado · en revisión': 'Captured · under review',
  'Requiere nueva captura': 'New capture needed',
  'OCR pendiente': 'OCR pending',
  'OCR en procesamiento': 'OCR in progress',
  'OCR procesado; revisión humana pendiente':
      'OCR processed; human review pending',
  'OCR revisado': 'OCR reviewed',
  'OCR cancelado': 'OCR canceled',
  'El OCR requiere atención del equipo': 'The OCR needs the team’s attention',
  'Procesamiento OCR no registrado': 'No OCR processing recorded',

  // 30: mis solicitudes, seguimiento, detalle, citas y cierre.
  'Mis solicitudes': 'My requests',
  'Seguimiento de solicitudes': 'Request follow-up',
  'Consulta el estado real del expediente de cada niño.':
      'Check the current status of each child’s case file.',
  'Todavía no hay solicitudes registradas para consultar.':
      'There are no requests to check yet.',
  'Seguimiento del caso': 'Case follow-up',
  'Revisa el avance de la solicitud y los próximos pasos.':
      'See how your request is progressing and what comes next.',
  'Detalle del caso': 'Case details',
  'Información registrada y requisitos pendientes.':
      'Recorded information and pending requirements.',
  'No hay faltantes reportados por el servidor.':
      'The server reports no missing items.',
  'Citas': 'Appointments',
  'Citas y observaciones': 'Appointments and notes',
  'Únicamente se muestran citas registradas oficialmente.':
      'Only officially scheduled appointments are shown.',
  'Por ahora no hay citas registradas. No significa que tu solicitud haya sido rechazada.':
      'There are no appointments scheduled yet. This does not mean your request was rejected.',
  'Las observaciones o solicitudes de información adicional se reflejan en el seguimiento del expediente.':
      'Notes and requests for additional information appear in the case file follow-up.',
  'Cierre del caso': 'Case closure',
  'Estado final del caso': 'Final case status',
  'Consulta si el proceso ha terminado.':
      'Check whether the process has ended.',
  'El cierre del caso lo gestiona el equipo autorizado conforme al proceso de atención. Esta pantalla solo informa: no permite cambiar el estado desde la cuenta familiar.':
      'The case is closed by the authorized team according to the care process. This screen is for information only: the family account cannot change the status.',

  // 31: mensajes.
  'Mensajes': 'Messages',
  'Conversa con tu coordinador de caso.': 'Chat with your case coordinator.',
  'Coordinador del caso': 'Case coordinator',
  'Todavía no hay mensajes. Escribe al coordinador de tu caso.':
      'No messages yet. Write to your case coordinator.',
  'Ver mensajes anteriores': 'See earlier messages',
  'Adjuntar imagen o PDF': 'Attach an image or PDF',
  'Escribe un mensaje...': 'Write a message...',
  'Enviar mensaje': 'Send message',
  'Mensaje enviado': 'Message sent',
  'Archivo enviado': 'File sent',
  'Abrir archivo adjunto': 'Open attachment',
  'El archivo supera los 10 MB.': 'The file is larger than 10 MB.',
  'No se pudo leer el archivo.': 'Could not read the file.',
  'No hay una URL autorizada para este archivo.':
      'There is no authorized link for this file.',
  'No se pudo abrir el adjunto.': 'Could not open the attachment.',

  // 32: notificaciones.
  'Notificaciones': 'Notifications',
  'Mantente al día con el estado de tu solicitud.':
      'Stay up to date on your request.',
  'Todas': 'All',
  'No leídas': 'Unread',
  'Leídas': 'Read',
  'Marcar todas como leídas': 'Mark all as read',
  'Notificaciones marcadas como leídas': 'Notifications marked as read',
  'No tienes notificaciones en esta categoría.':
      'You have no notifications in this category.',
  'Ver más notificaciones': 'See more notifications',
  'Notificación': 'Notification',
  'Esta notificación no está vinculada a una solicitud.':
      'This notification is not linked to a request.',

  // 33: ayuda y recursos.
  'Ayuda y recursos': 'Help and resources',
  'Encuentra guías y respuestas para completar tu solicitud.':
      'Find guides and answers to complete your request.',
  'No hay guías publicadas por el equipo por el momento.':
      'The team has not published any guides yet.',
  'Guía de ayuda': 'Help guide',
  'Contacto de apoyo': 'Support contact',
  'Los contactos oficiales de apoyo están pendientes de publicación.':
      'The official support contacts have not been published yet.',
  'Los contactos oficiales estarán disponibles aquí.':
      'The official contacts will be available here.',
  'Teléfono de apoyo': 'Support phone',
  'Correo de apoyo': 'Support email',
  'Sitio oficial': 'Official website',
  'Contacto no disponible.': 'Contact not available.',
  'No se pudo abrir el contacto.': 'Could not open the contact.',

  // 34: corrección de documento.
  'Corrección de documento': 'Document correction',
  'Reemplaza el archivo solicitado.': 'Replace the requested file.',
  'No tienes documentos con nuevas capturas pendientes.':
      'You have no documents that need a new capture.',
  'Ver todos los documentos': 'See all documents',
  'Se necesita una nueva captura': 'A new capture is needed',
  'Este documento necesita una captura nueva.':
      'This document needs a new capture.',
  'Documento:': 'Document:',
  'Archivo anterior:': 'Previous file:',
  'Ver imagen o archivo enviado': 'See the image or file you sent',
  'Tomar nueva foto o elegir archivo': 'Take a new photo or choose a file',
  'No se pudo recuperar el archivo.': 'Could not retrieve the file.',
  'No se pudo abrir el archivo.': 'Could not open the file.',

  // 22: documentos requeridos.
  'Documentos requeridos': 'Required documents',
  'Revisa la lista de documentos que necesitas para completar tu solicitud.':
      'Review the list of documents you need to complete your request.',
  'El caso todavía no tiene requisitos documentales asignados.':
      'The case does not have any document requirements yet.',
  'Actualizar lista de documentos': 'Refresh document list',
  'Siguiente · Revisar expediente': 'Next · Review case file',

  // 23: detalle del documento.
  'Detalle del documento': 'Document details',
  'Consulta cómo preparar y fotografiar este documento.':
      'See how to prepare and photograph this document.',
  '¿Para qué sirve?': 'What is it for?',
  'Consulta las indicaciones del documento en el catálogo.':
      'See the document instructions in the catalog.',
  '¿Cómo fotografiarlo?': 'How to photograph it',
  'Buena iluminación': 'Good lighting',
  'Toda la hoja visible': 'The whole page visible',
  'Evita sombras': 'Avoid shadows',
  'Reintentar ayuda': 'Reload help',
  'Documento validado. Para sustituirlo se requiere autorización del coordinador.':
      'Document validated. Replacing it requires the coordinator’s authorization.',
  'Continuar o repetir captura': 'Continue or redo the capture',
  'Tomar foto o seleccionar archivo': 'Take a photo or choose a file',
  'La vista previa no está disponible.': 'The preview is not available.',

  // 24–27: captura.
  'Capturar documento': 'Capture document',
  'Captura en jornada': 'Capture at an outreach event',
  'Captura recibida': 'Capture received',
  'Buena iluminación · Toda la hoja visible · Evita sombras':
      'Good lighting · The whole page visible · Avoid shadows',
  'Galería': 'Gallery',
  'Seleccionar imagen o PDF': 'Choose an image or PDF',
  'Páginas capturadas': 'Captured pages',
  'Revisa que estén completas y legibles antes de continuar.':
      'Check that they are complete and readable before you continue.',
  'Documento capturado correctamente. El procesamiento OCR se realiza en el servidor. Una persona revisará la información antes de validarla.':
      'Document captured successfully. OCR processing happens on the server. A person will review the information before validating it.',
  'Actualizar procesamiento': 'Refresh processing status',
  'Guardada en el expediente': 'Saved in the case file',
  'Eliminar página del servidor': 'Delete page from the server',
  'Subida al servidor': 'Uploaded to the server',
  'Eliminar página': 'Delete page',
  'Agrega al menos una página para continuar.':
      'Add at least one page to continue.',
  'No cierres esta pantalla mientras se envía el archivo.':
      'Do not close this screen while the file is being sent.',
  'Consultar páginas en el servidor': 'Check pages on the server',
  'Subir páginas y finalizar captura': 'Upload pages and finish capture',
  'Captura sin guardar': 'Unsaved capture',
  'Las páginas que todavía no subiste se perderán si regresas. Las páginas enviadas al servidor se conservarán.':
      'Pages you have not uploaded yet will be lost if you go back. Pages already sent to the server will be kept.',
  'Seguir aquí': 'Stay here',
  'Salir': 'Leave',
  'PDF seleccionado. Se conservará el archivo original al subirlo.':
      'PDF selected. The original file will be kept when uploaded.',
  'Cerrar': 'Close',
  'La imagen supera 10 MB.': 'The image is larger than 10 MB.',
  'El archivo supera 10 MB.': 'The file is larger than 10 MB.',
  'Preparando documento': 'Preparing document',
  'Procesando documento': 'Processing document',
  'Captura recibida · pendiente de revisión':
      'Capture received · pending review',
  'Puedes volver a intentar sin perder las páginas subidas.':
      'You can try again without losing the pages already uploaded.',
  'El servidor no devolvió el documento.':
      'The server did not return the document.',
  'El documento no tiene páginas.': 'The document has no pages.',

  // 28–29: resumen y envío.
  'Resumen del expediente': 'Case file summary',
  'Envío confirmado': 'Submission confirmed',
  'Revisa la información y el estado de tu solicitud antes de enviarla a revisión.':
      'Check your request’s information and status before sending it for review.',
  'Estado de las secciones': 'Section status',
  'El equipo podrá solicitar información adicional.':
      'The team may ask for additional information.',
  'Editar información y documentos': 'Edit information and documents',
  'Conservar borrador y regresar': 'Keep draft and go back',
  'Enviar a revisión': 'Send for review',
  'Este expediente no permite un nuevo envío.':
      'This case file cannot be submitted again.',
  '¡Recibimos tus documentos!': 'We received your documents!',
  'Nuestro equipo revisará la información y te notificará sobre el avance.':
      'Our team will review the information and let you know about any progress.',
  'Código de caso': 'Case code',
  'Este envío corresponde a la entrega de tu información a CONTIGO. Aún no es la aceptación médica por parte de Shriners.':
      'This submission sends your information to CONTIGO. It is not yet medical acceptance by Shriners.',
  'Ver seguimiento': 'See follow-up',
  'Consultar estado del expediente': 'Check case file status',
  'Datos del profesional enviados al Equipo CONTIGO.':
      'Health professional details sent to the CONTIGO Team.',
  // Documentos y envío (frente A).
  'documento capturado': 'document captured',
  'documentos capturados': 'documents captured',
  'aprobado de': 'approved out of',
  'Completar requisitos pendientes': 'Complete pending requirements',
  'Conservar borrador y salir': 'Keep draft and exit',
  '¿Enviar a revisión?': 'Send for review?',
  'Sí, enviar': 'Yes, send',
  'Después de enviar no podrás cambiar la información, salvo que el equipo te lo solicite. ¿Deseas enviar?':
      'After sending you will not be able to change the information unless the team asks you to. Send now?',
  'El equipo puede recibirlo así y solicitarte información adicional. Después de enviar no podrás editarlo libremente. ¿Deseas enviarlo?':
      'The team can receive it like this and ask you for more information. After sending you will not be able to edit it freely. Send it?',
};
