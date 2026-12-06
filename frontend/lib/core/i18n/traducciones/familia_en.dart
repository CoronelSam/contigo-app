/// Traducciones al inglés de Familia: profesional de salud obligatorio (F2), foto del niño, tutores y páginas de documentos (F9).
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> familiaEnglish = {
  // Errores comunes (pacientes/family_errors.dart).
  'No se pudo conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.':
      'Could not connect to the server. Check your connection and try again.',
  'Tu sesión terminó. Vuelve a iniciar sesión.':
      'Your session has ended. Please sign in again.',
  'Tu cuenta no tiene permiso para hacer este cambio.':
      'Your account is not allowed to make this change.',
  'Hiciste demasiados intentos. Espera unos minutos e inténtalo de nuevo.':
      'Too many attempts. Wait a few minutes and try again.',

  // F2: profesional de salud (medico/professional_rules.dart y pantalla 19).
  'Profesional de salud y certificación':
      'Health professional and certification',
  'Datos del médico que conoce el caso y certificación médica.':
      'Details of the doctor who knows the case, and the medical certification.',
  'La certificación médica debe completarla o firmarla un profesional autorizado. Se adjuntará como documento en la siguiente etapa; la familia no puede certificarla.':
      'The medical certification must be completed or signed by an authorized professional. It will be attached as a document in the next stage; the family cannot certify it.',
  'El nombre, la especialidad y el teléfono del profesional son obligatorios. El equipo los necesita para revisar tu solicitud.':
      'The professional’s name, specialty, and phone number are required. The team needs them to review your request.',
  'Nombre del profesional *': 'Professional’s name *',
  'Especialidad *': 'Specialty *',
  'Teléfono de contacto *': 'Contact phone number *',
  'Honduras: 8 dígitos. Otro país: + y el código del país.':
      'Honduras: 8 digits. Other countries: + and the country code.',
  'Correo electrónico (opcional)': 'Email address (optional)',
  'Adjuntar certificación médica en documentos':
      'Attach the medical certification in documents',
  'Reintentar carga de especialidades': 'Try loading specialties again',
  'Atrás': 'Back',
  'Guardar y seguir': 'Save and continue',
  'Escribe el nombre del profesional de salud.':
      'Enter the health professional’s name.',
  'El nombre puede tener hasta 200 caracteres.':
      'The name can have up to 200 characters.',
  'Selecciona la especialidad del profesional.':
      'Select the professional’s specialty.',
  'Escribe el teléfono del profesional de salud.':
      'Enter the health professional’s phone number.',
  'Escribe un teléfono válido: 8 dígitos si es de Honduras, o el número con + y el código del país.':
      'Enter a valid phone number: 8 digits for Honduras, or the number with + and the country code.',
  'Escribe un correo electrónico válido.': 'Enter a valid email address.',
  'Completa el nombre, la especialidad y el teléfono del profesional para continuar.':
      'Complete the professional’s name, specialty, and phone number to continue.',
  'Tu solicitud ya fue enviada y estos datos no se pueden cambiar desde la app. Si necesitas corregirlos, escribe al Equipo Vanguardia en Mensajes.':
      'Your request has already been submitted and this information cannot be changed in the app. If you need to correct it, write to the Vanguardia Team in Messages.',
  'Revisa los datos del profesional: el teléfono, el correo o la especialidad no tienen un formato válido.':
      'Check the professional’s details: the phone number, email, or specialty is not in a valid format.',
  'No encontramos esta solicitud. Vuelve al inicio e inténtalo de nuevo.':
      'We could not find this request. Go back to Home and try again.',

  // F2: resumen antes de enviar (documentos/documents_flow.dart, 28).
  'Faltan datos del profesional de salud: nombre, especialidad o teléfono. Complétalos antes de enviar; después del envío ya no podrás cambiarlos desde la app.':
      'Health professional details are missing: name, specialty, or phone number. Complete them before submitting; after submission you will not be able to change them in the app.',
  'Completar datos del profesional': 'Complete professional details',
  'Faltan datos del profesional de salud. Escribe al Equipo Vanguardia en Mensajes para completarlos.':
      'Health professional details are missing. Write to the Vanguardia Team in Messages to complete them.',

  // F9: ordenar y corregir páginas (documentos/document_page_rules.dart, 23–27).
  '¿Corregir las páginas?': 'Correct the pages?',
  'La captura volverá a quedar abierta: podrás ordenar, quitar o agregar páginas. Las páginas ya subidas se conservan, pero el documento quedará pendiente hasta que vuelvas a finalizar la captura.':
      'The capture will be opened again: you can reorder, remove, or add pages. Pages already uploaded are kept, but the document will stay pending until you finish the capture again.',
  'No, conservar captura': 'No, keep capture',
  'Sí, corregir páginas': 'Yes, correct pages',
  'Mover página arriba': 'Move page up',
  'Mover página abajo': 'Move page down',
  'Corregir páginas': 'Correct pages',
  'Ordena, quita o agrega páginas de esta captura mientras todavía no se procesa.':
      'Reorder, remove, or add pages in this capture while it has not been processed yet.',
  'Si una página quedó en otro orden o falta alguna, puedes corregirla mientras todavía no se procesa.':
      'If a page is out of order or missing, you can correct it while it has not been processed yet.',
  'Este documento ya se procesó. Para cambiar sus páginas, vuelve a la lista de documentos y repite la captura.':
      'This document has already been processed. To change its pages, go back to the document list and repeat the capture.',
  'Usa las flechas para cambiar el orden de las páginas.':
      'Use the arrows to change the order of the pages.',
  'Estas páginas ya están guardadas, pero el documento seguirá pendiente hasta que pulses «Subir páginas y finalizar captura».':
      'These pages are saved, but the document will stay pending until you tap “Upload pages and finish capture”.',
  'Las páginas solo se pueden ordenar o quitar mientras la captura está abierta. Usa «Corregir páginas» para volver a abrirla.':
      'Pages can only be reordered or removed while the capture is open. Use “Correct pages” to open it again.',
  'Este documento ya se procesó y está en revisión. Para cambiar sus páginas, repite la captura completa.':
      'This document has already been processed and is under review. To change its pages, repeat the whole capture.',
  'El documento cambió de estado. Actualiza la pantalla e inténtalo de nuevo.':
      'The document status changed. Refresh the screen and try again.',
  'Esta es una versión anterior del documento y ya no se puede cambiar.':
      'This is an earlier version of the document and can no longer be changed.',
  'Tu solicitud ya fue enviada y este documento no se puede cambiar desde la app. Si necesitas corregirlo, escribe al Equipo Vanguardia en Mensajes.':
      'Your request has already been submitted and this document cannot be changed in the app. If you need to correct it, write to the Vanguardia Team in Messages.',
  'Las páginas del documento cambiaron. Actualiza la pantalla e inténtalo de nuevo.':
      'The document pages changed. Refresh the screen and try again.',
  'No encontramos este documento. Actualiza la pantalla e inténtalo de nuevo.':
      'We could not find this document. Refresh the screen and try again.',
};
