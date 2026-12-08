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
  'Tu solicitud ya fue enviada y estos datos no se pueden cambiar desde la app. Si necesitas corregirlos, escribe al Equipo CONTIGO en Mensajes.':
      'Your request has already been submitted and this information cannot be changed in the app. If you need to correct it, write to the CONTIGO Team in Messages.',
  'Revisa los datos del profesional: el teléfono, el correo o la especialidad no tienen un formato válido.':
      'Check the professional’s details: the phone number, email, or specialty is not in a valid format.',
  'No encontramos esta solicitud. Vuelve al inicio e inténtalo de nuevo.':
      'We could not find this request. Go back to Home and try again.',

  // F2: resumen antes de enviar (documentos/documents_flow.dart, 28).
  'Faltan datos del profesional de salud: nombre, especialidad o teléfono. Complétalos antes de enviar; después del envío solo podrás cambiarlos si el Equipo CONTIGO te lo pide.':
      'Health professional details are missing: name, specialty, or phone number. Complete them before submitting; after submission you can only change them if the CONTIGO Team asks you to.',
  'Completar datos del profesional': 'Complete professional details',
  'Faltan datos del profesional de salud. Escribe al Equipo CONTIGO en Mensajes para completarlos.':
      'Health professional details are missing. Write to the CONTIGO Team in Messages to complete them.',
  'El Equipo CONTIGO pidió corregir los datos del profesional de salud. Revísalos y guárdalos para avisarle.':
      'The CONTIGO Team asked you to correct the health professional details. Review and save them to let the team know.',
  'Corregir datos del profesional': 'Correct professional details',
  'Datos del profesional enviados al Equipo CONTIGO.':
      'Professional details sent to the CONTIGO Team.',

  // F9: datos del niño, foto y tutores (pacientes/patient_detail_page.dart).
  'Datos del niño o niña': 'Child details',
  'año': 'year',
  'años': 'years',
  'Tomar foto': 'Take photo',
  'Elegir de la galería': 'Choose from gallery',
  'Cambiar foto': 'Change photo',
  'Agregar foto': 'Add photo',
  'Foto actualizada': 'Photo updated',
  'Solo tu familia y el equipo que atiende el caso pueden ver esta foto.':
      'Only your family and the team handling the case can see this photo.',
  'Padres, madres y tutores': 'Parents and guardians',
  'Todavía no hay un responsable legal registrado.':
      'No legal guardian has been registered yet.',
  'Responsable legal': 'Legal guardian',
  'Tu cuenta': 'Your account',
  'Editar': 'Edit',
  'Quitar': 'Remove',
  'Ver o iniciar solicitud': 'View or start request',
  '¿Quitar a este tutor?': 'Remove this guardian?',
  'Dejará de estar vinculado a este niño o niña. Sus datos no se borran y puedes volver a agregarlo después.':
      'They will no longer be linked to this child. Their details are not deleted and you can add them again later.',
  'Sí, quitar': 'Yes, remove',
  'Tutor quitado': 'Guardian removed',
  'Datos del tutor actualizados': 'Guardian details updated',
  'Editar datos del tutor': 'Edit guardian details',
  'Guardar cambios': 'Save changes',
  'Guardar tutor': 'Save guardian',
  'No hay cambios para guardar.': 'There are no changes to save.',
  'Eres tú: no puedes quitar tu propio vínculo con el niño o niña.':
      'This is you: you cannot remove your own link to the child.',
  'Tiene su propia cuenta: solo esa persona o el Equipo CONTIGO pueden cambiar sus datos o quitarla.':
      'This person has their own account: only they or the CONTIGO Team can change their details or remove them.',
  'Es el único responsable legal: agrega otro responsable legal antes de quitarlo.':
      'This is the only legal guardian: add another legal guardian before removing them.',
  'El niño o niña debe tener al menos un responsable legal. Agrega otro responsable legal antes de quitar a esta persona.':
      'The child must have at least one legal guardian. Add another legal guardian before removing this person.',
  'No puedes quitar tu propio vínculo: perderías el acceso a la información del niño o niña.':
      'You cannot remove your own link: you would lose access to the child’s information.',
  'Esta persona tiene su propia cuenta. Solo ella o el Equipo CONTIGO pueden cambiar sus datos.':
      'This person has their own account. Only they or the CONTIGO Team can change their details.',
  'No encontramos a esta persona entre los tutores del niño o niña. Actualiza la pantalla.':
      'We could not find this person among the child’s guardians. Refresh the screen.',
  'Revisa los datos: hay un campo con un formato que no se acepta.':
      'Check the details: one field has a format that is not accepted.',
  'No se pudo leer la imagen. Toma otra foto o elige otra imagen.':
      'The image could not be read. Take another photo or choose another image.',
  'La foto es demasiado grande. Elige una imagen de menos de 10 MB.':
      'The photo is too large. Choose an image smaller than 10 MB.',
  'La foto debe ser una imagen JPG, PNG o WebP.':
      'The photo must be a JPG, PNG, or WebP image.',
  'No se pudo recibir la foto. Inténtalo de nuevo.':
      'The photo could not be received. Please try again.',
  'No encontramos los datos de este niño o niña. Actualiza la pantalla.':
      'We could not find this child’s details. Refresh the screen.',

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
  'Tu solicitud ya fue enviada y este documento no se puede cambiar desde la app. Si necesitas corregirlo, escribe al Equipo CONTIGO en Mensajes.':
      'Your request has already been submitted and this document cannot be changed in the app. If you need to correct it, write to the CONTIGO Team in Messages.',
  'Las páginas del documento cambiaron. Actualiza la pantalla e inténtalo de nuevo.':
      'The document pages changed. Refresh the screen and try again.',
  'No encontramos este documento. Actualiza la pantalla e inténtalo de nuevo.':
      'We could not find this document. Refresh the screen and try again.',
  'Editar datos': 'Edit details',
  'Editar datos del niño o niña': 'Edit child details',
  'Datos del niño o niña actualizados': 'Child details updated',
  'Los datos de este niño o niña ya están en revisión y no se pueden cambiar desde la app. Si hay que corregir algo, escribe al Equipo CONTIGO en Mensajes.':
      'This child’s details are already under review and cannot be changed in the app. If something needs correcting, write to the CONTIGO Team in Messages.',
  'No encontramos a este niño o niña. Actualiza la pantalla e inténtalo de nuevo.':
      'We could not find this child. Refresh the screen and try again.',
  // Nombres propios: se muestran igual en ambos idiomas.
  'CONTIGO': 'CONTIGO',
  'Shriners Honduras': 'Shriners Honduras',
  'Contraseña actual': 'Current password',
  'Tu expediente está en estado': 'Your case file is in status',
  'La modalidad está bloqueada para proteger la solicitud ya enviada.':
      'The mode is locked to protect the request you already sent.',
  'pendiente de implementar': 'not implemented yet',
  // Mis niños (frente A).
  'Selecciona la fecha de nacimiento': 'Select the date of birth',
  'Selecciona el departamento': 'Select the department',
  'Selecciona el municipio': 'Select the municipality',
  'Selecciona el sexo': 'Select the sex',
  'Tutor agregado correctamente': 'Guardian added',
  'Completa los campos obligatorios, incluida la fecha, el sexo y la ubicación.':
      'Fill in the required fields, including the date, sex and location.',
  // Elegir modalidad.
  '¿Cambiar la modalidad?': 'Change the method?',
  'Vas a cambiar la forma de completar tu solicitud. Revisa tu avance antes de continuar.':
      'You are about to change how you complete your request. Review your progress before continuing.',
  'Sí, cambiar': 'Yes, change',
  'Actual': 'Current',
  '¿Cerrar sesión?': 'Sign out?',
  'Tendrás que volver a iniciar sesión para consultar tus solicitudes.':
      'You will need to sign in again to check your requests.',
};
