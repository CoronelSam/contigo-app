/// Traducciones al inglés de la solicitud médica y de las pantallas de administración.
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> medicoAdminEnglish = {
  // Comunes y fragmentos de textos compuestos.
  'Paso': 'Step',
  'Agregar': 'Add',
  'Regresar': 'Back',
  'Tipo': 'Type',
  'Rol': 'Role',
  'Código': 'Code',
  'Nombre': 'Name',
  'Descripción': 'Description',
  'Categoría': 'Category',
  'Lugar': 'Place',
  'Desde': 'From',
  'Hasta': 'To',
  'Periodo': 'Period',
  'Hoy': 'Today',
  'días': 'days',
  'Inicio de año': 'Start of year',
  'Registro': 'Record',
  'Sistema': 'System',
  'Activo': 'Active',
  'Invitado': 'Invited',
  'Familia': 'Family',
  'Administrador': 'Administrator',
  'México': 'Mexico',
  'Internacional': 'International',
  'Sin paquete': 'No package',
  'Revisa el valor de': 'Check the value of',

  // Solicitud médica: encabezados de cada sección.
  'Solicitud médica': 'Medical request',
  'Información médica inicial': 'Initial medical information',
  'Educación y antecedentes': 'Education and background',
  'Completa la información médica de tu hijo(a).':
      "Complete your child's medical information.",
  'Cuéntanos el motivo de la solicitud y la atención que necesita tu hijo(a).':
      'Tell us the reason for the request and the care your child needs.',
  'Información sobre el embarazo, el parto y el nacimiento de tu hijo(a).':
      "Information about the pregnancy, delivery and your child's birth.",
  'Condiciones de salud previas, familiares y atenciones médicas importantes.':
      'Previous and family health conditions and important medical care.',
  'Indica los medicamentos que usa tu hijo(a) y si tiene alguna alergia.':
      'List the medicines your child takes and whether they have any allergies.',
  'Cuéntanos sobre el desarrollo motor y la movilidad de tu hijo(a).':
      "Tell us about your child's motor development and mobility.",
  'Información escolar y otras observaciones relevantes.':
      'School information and other relevant observations.',
  'Los borradores se guardan en cada sección. Puedes continuar después.':
      'Drafts are saved in each section. You can continue later.',
  'Puedes guardar un borrador en cualquier momento.':
      'You can save a draft at any time.',

  // Solicitud médica: preguntas y campos.
  'Atención solicitada': 'Requested care',
  'Describe la atención': 'Describe the care',
  'Problema médico o diagnóstico': 'Medical problem or diagnosis',
  '¿Cuándo comenzó? (AAAA, AAAA-MM o AAAA-MM-DD)':
      'When did it start? (YYYY, YYYY-MM or YYYY-MM-DD)',
  'Tratamientos anteriores': 'Previous treatments',
  'Estudios disponibles': 'Available studies',
  '¿Recibió cuidados prenatales?': 'Did the mother receive prenatal care?',
  '¿Tomó medicamentos durante el embarazo?':
      'Were medicines taken during pregnancy?',
  '¿Cuáles medicamentos?': 'Which medicines?',
  '¿Cuándo ocurrió el parto?': 'When did the birth happen?',
  'Antes de la fecha prevista': 'Before the due date',
  'En la fecha prevista': 'On the due date',
  'Después de la fecha prevista': 'After the due date',
  'Tipo de parto': 'Type of delivery',
  'Parto vaginal': 'Vaginal delivery',
  'Cesárea': 'C-section',
  '¿Nació de nalgas?': 'Was it a breech birth?',
  'Peso al nacer (kg)': 'Birth weight (kg)',
  '¿Estuvo en cuidados intensivos neonatales?':
      'Was the baby in neonatal intensive care?',
  '¿Durante cuánto tiempo?': 'For how long?',
  'Condiciones médicas actuales o anteriores':
      'Current or previous medical conditions',
  'Otra condición': 'Other condition',
  '¿Tuvo cirugías u hospitalizaciones?':
      'Has your child had surgeries or hospital stays?',
  'Detalla las cirugías u hospitalizaciones':
      'Give details of the surgeries or hospital stays',
  'Cirugías previas': 'Previous surgeries',
  'Procedimiento': 'Procedure',
  '¿Hubo problemas con la anestesia?': 'Were there problems with anesthesia?',
  'Describe lo ocurrido': 'Describe what happened',
  '¿Recibió transfusiones?': 'Has your child received transfusions?',
  'Explica el motivo': 'Explain the reason',
  '¿Hay antecedentes familiares?': 'Is there a family medical history?',
  'Describe los antecedentes familiares': 'Describe the family history',
  '¿Toma medicamentos o suplementos?':
      'Does your child take medicines or supplements?',
  'Medicamentos, suplementos y remedios': 'Medicines, supplements and remedies',
  'Medicamento': 'Medicine',
  'Suplemento': 'Supplement',
  'Remedio casero': 'Home remedy',
  'Dosis': 'Dose',
  '¿Tiene alergias?': 'Does your child have allergies?',
  'Tipo de alergia': 'Type of allergy',
  'Reacción que presenta': 'Reaction',
  '¿Se sentó sin ayuda?': 'Did your child sit up without help?',
  'Edad en meses al sentarse': 'Age in months when sitting up',
  '¿Caminó con ayuda?': 'Did your child walk with help?',
  'Edad en meses al caminar con ayuda': 'Age in months when walking with help',
  '¿Caminó sin ayuda?': 'Did your child walk without help?',
  'Edad en meses al caminar solo': 'Age in months when walking alone',
  'Sí, lo logró': 'Yes, they did',
  'Aún no': 'Not yet',
  'No sé': "I don't know",
  'Ayudas para movilidad': 'Mobility aids',
  'Otra ayuda técnica': 'Other assistive device',
  'Terapias que recibe': 'Therapies received',
  'Otra terapia': 'Other therapy',
  'Actividades que puede hacer sin ayuda':
      'Activities your child can do without help',
  '¿Asiste regularmente a la escuela?':
      'Does your child attend school regularly?',
  '¿Recibe educación especial?': 'Does your child receive special education?',
  'Preocupaciones escolares': 'School concerns',

  // Solicitud médica: guardado y navegación.
  'Guardar borrador': 'Save draft',
  'Guardar y regresar': 'Save and go back',
  'Borrador guardado correctamente.': 'Draft saved.',
  'Avance guardado como borrador. Esta sección aún tiene campos pendientes.':
      'Progress saved as a draft. This section still has pending fields.',
  'Campos pendientes': 'Pending fields',
  'Puedes continuar y completarlos después.':
      'You can continue and complete them later.',
  'Sin guardar': 'Not saved',
  'Cambios sin guardar': 'Unsaved changes',
  'Puedes guardar este borrador antes de regresar.':
      'You can save this draft before going back.',
  'Seguir editando': 'Keep editing',
  'Descartar cambios': 'Discard changes',
  'Validación médica': 'Medical validation',

  // Solicitud médica: consentimientos.
  'Revisa y decide sobre las autorizaciones requeridas para la solicitud.':
      'Review and decide on the authorizations the request needs.',
  'Lee cada documento oficial antes de decidir. Puedes rechazar el uso de imágenes para marketing sin afectar la evaluación médica. Las firmas requeridas permanecen pendientes hasta que se validen los documentos firmados.':
      'Read each official document before deciding. You can refuse the use of images for marketing without affecting the medical evaluation. Required signatures stay pending until the signed documents are validated.',
  'No se pudieron cargar los consentimientos oficiales.':
      'The official consents could not be loaded.',
  'Reintentar carga': 'Retry loading',
  'He leído el texto completo': 'I have read the full text',
  '¿Cuál es tu decisión?': 'What is your decision?',
  'Acepto': 'I accept',
  'No acepto': 'I do not accept',
  'No aceptado': 'Not accepted',
  'Pendiente de decisión': 'Decision pending',
  'Decisión registrada': 'Decision recorded',
  'Decisiones registradas': 'Recorded decisions',
  'Tu decisión se guardará. No se genera ninguna firma digital.':
      'Your decision will be saved. No digital signature is created.',

  // Solicitud médica: resumen.
  'Resumen médico': 'Medical summary',
  'Resumen de la solicitud': 'Request summary',
  'Revisa la información registrada y el estado de cada sección.':
      'Review the recorded information and the status of each section.',
  'Editar información': 'Edit information',
  'Ver resumen': 'View summary',
  'Continuar a documentos': 'Continue to documents',

  // Administración: inicio.
  'Panel del administrador': 'Administrator dashboard',
  'Gestión general del sistema y sus usuarios.':
      'General management of the system and its users.',
  'Actualizar resumen': 'Refresh summary',
  'Usuarios registrados': 'Registered users',
  'Solicitudes de atención': 'Care requests',
  'Solicitud de atención': 'Care request',
  'Documentos procesados': 'Processed documents',
  'Actividad registrada': 'Recorded activity',
  'Información registrada en la API.': 'Information recorded in the API.',
  'No se ha registrado actividad administrativa reciente.':
      'No recent administrative activity has been recorded.',
  'Usuarios': 'Users',
  'Usuarios activos': 'Active users',
  'Reportes y estadísticas': 'Reports and statistics',
  'Catálogos de documentos': 'Document catalogs',
  'Administra los tipos de documento y catálogos.':
      'Manage document types and catalogs.',

  // Administración: usuarios y roles.
  'Cuentas y estados reales del servidor.':
      'Accounts and their real status on the server.',
  'Buscar por nombre o correo': 'Search by name or email',
  'Sin usuarios con estos filtros.': 'No users match these filters.',
  'Invitar': 'Invite',
  'Invitar personal': 'Invite staff',
  'Enviar invitación': 'Send invitation',
  'Reenviar invitación': 'Resend invitation',
  'Invitación solicitada.': 'Invitation requested.',
  'Invitación registrada. Verifica el estado del correo.':
      'Invitation recorded. Check the email status.',
  '¿Enviar un enlace nuevo a': 'Send a new link to',
  'El anterior quedará invalidado.': 'The previous one will stop working.',
  'Editar usuario': 'Edit user',
  'Editar cuenta': 'Edit account',
  'Cuenta actualizada.': 'Account updated.',
  'Motivo del cambio': 'Reason for the change',
  'Obligatorio si cambias el rol': 'Required if you change the role',
  'Indica el motivo del cambio de rol.': 'Give the reason for the role change.',
  'Confirmar cambios': 'Confirm changes',
  'Esta acción puede revocar sesiones y reasignar casos. ¿Continuar?':
      'This can revoke sessions and reassign cases. Continue?',
  'Consulta los roles del sistema y sus principales permisos.':
      'See the system roles and their main permissions.',
  'No se encontraron roles registrados.': 'No registered roles were found.',
  'Los cambios de rol se gestionan desde Administración de usuarios y requieren autorización administrativa.':
      'Role changes are managed from User administration and need administrative authorization.',
  'Registra al niño, llena formularios y da seguimiento.':
      'Registers the child, fills in forms and follows up.',
  'Captura información y revisa el OCR.':
      'Enters information and reviews the OCR.',
  'Valida expedientes, confirma destino y gestiona respuestas.':
      'Validates case files, confirms the destination and handles responses.',
  'Administra usuarios, catálogos, plantillas y reportes.':
      'Manages users, catalogs, templates and reports.',

  // Administración: reportes.
  'Indicadores generales del sistema.': 'General system indicators.',
  'La fecha inicial no puede superar la final.':
      'The start date cannot be after the end date.',
  'Los resultados provienen del servidor. Cuando no existen datos suficientes se muestra —; no se simulan estadísticas.':
      'Results come from the server. When there is not enough data, — is shown; statistics are never simulated.',
  'Casos del periodo': 'Cases in the period',
  'Completados': 'Completed',
  'Tiempo hasta decisión': 'Time to decision',
  'Precisión del OCR': 'OCR accuracy',
  'Rutas decididas': 'Decided routes',
  'Casos por mes': 'Cases per month',
  'No hay casos para este periodo.': 'There are no cases for this period.',
  'La API respondió, pero no se encontraron entradas en este formato.':
      'The API responded, but no entries were found in this format.',

  // Administración: plantillas oficiales.
  'Plantilla': 'Template',
  'Plantillas de formularios oficiales cargadas mediante la API.':
      'Official form templates uploaded through the API.',
  'No hay plantillas para este filtro.':
      'There are no templates for this filter.',
  'Ver PDF oficial': 'View official PDF',
  'Editar / activar': 'Edit / activate',
  'Editar plantilla oficial': 'Edit official template',
  'Versión activa': 'Active version',
  'Revisa el nombre y el orden (0–1000).': 'Check the name and order (0–1000).',
  'Plantilla actualizada.': 'Template updated.',
  'La plantilla no tiene un archivo PDF.': 'The template has no PDF file.',
  'No se pudo abrir el documento.': 'The document could not be opened.',
  'Registrar nueva versión': 'Register new version',
  'Registrar versión oficial': 'Register official version',
  'Selecciona el PDF aprobado y su mapa de campos oficial. Una nueva versión activa reemplaza a la anterior.':
      'Select the approved PDF and its official field map. A new active version replaces the previous one.',
  'Código (ej. solicitud_internacional)': 'Code (e.g. solicitud_internacional)',
  'Nombre oficial': 'Official name',
  'Método del PDF': 'PDF method',
  'Campos del formulario': 'Form fields',
  'Coordenadas': 'Coordinates',
  'Seleccionar PDF oficial': 'Select official PDF',
  'Mapa de campos (JSON, lista de objetos)':
      'Field map (JSON, list of objects)',
  'Zonas OCR (JSON opcional)': 'OCR zones (optional JSON)',
  'Revisa código, nombre, versión y orden.':
      'Check the code, name, version and order.',
  'El mapa debe contener campos con origen, tipo y destino válidos.':
      'The map must contain fields with a valid source, type and destination.',
  'Las zonas OCR deben ser una lista JSON.': 'OCR zones must be a JSON list.',
  'Selecciona un PDF válido.': 'Select a valid PDF.',
  'El PDF seleccionado está vacío.': 'The selected PDF is empty.',
  'El archivo debe ser PDF.': 'The file must be a PDF.',
  'Plantilla oficial registrada.': 'Official template registered.',
  'El servidor rechazó la plantilla': 'The server rejected the template',

  // Administración: ítems de catálogos.
  'Ítem': 'Item',
  'Agregar ítem': 'Add item',
  'Editar ítem': 'Edit item',
  'Etiquetas bilingües y orden desde la API.':
      'Bilingual labels and order from the API.',
  'No hay ítems para este catálogo.': 'There are no items for this catalog.',
  'Tipo de catálogo': 'Catalog type',
  'Catálogo existente (tipo)': 'Existing catalog (type)',
  'Etiqueta en español': 'Spanish label',
  'Etiqueta en inglés': 'English label',
  'Metadatos JSON': 'JSON metadata',
  'Completa las etiquetas, el orden y los metadatos válidos.':
      'Fill in the labels, the order and valid metadata.',
  'Catálogo actualizado.': 'Catalog updated.',
  'Catálogo actualizado': 'Catalog updated',
  'Ayuda técnica': 'Assistive device',
  'Condición médica': 'Medical condition',
  'Especialidad médica': 'Medical specialty',
  'Grado escolar': 'School grade',
  'Parentesco': 'Relationship',
  'Terapia': 'Therapy',
  'Tipo de atención': 'Type of care',

  // Administración: tipos de documento.
  'Catálogo de documentos': 'Document catalog',
  'Administra los tipos de documento del sistema.':
      'Manage the document types in the system.',
  'No hay tipos de documento registrados.':
      'There are no registered document types.',
  'Agregar documento': 'Add document',
  'Nuevo tipo de documento': 'New document type',
  'Editar documento': 'Edit document',
  'Código interno': 'Internal code',
  'Usa minúsculas y guiones bajos': 'Use lowercase letters and underscores',
  'Nombre en español': 'Spanish name',
  'Nombre en inglés': 'English name',
  'Descripción en español (opcional)': 'Spanish description (optional)',
  'Descripción en inglés (opcional)': 'English description (optional)',
  'Documento activo': 'Active document',
  'Confirmar estado': 'Confirm status',
  'Cambiar el estado puede afectar qué documentos se solicitan. ¿Continuar?':
      'Changing the status can affect which documents are requested. Continue?',
  // Formulario médico: validación, navegación y resumen.
  'Selecciona una opción': 'Choose an option',
  'Por ejemplo, 2024-03': 'For example, 2024-03',
  'Revisa los campos marcados en rojo.': 'Check the fields marked in red.',
  'Usa el formato AAAA, AAAA-MM o AAAA-MM-DD (por ejemplo, 2024-03).':
      'Use the format YYYY, YYYY-MM or YYYY-MM-DD (for example, 2024-03).',
  'La fecha no puede ser posterior a hoy.': 'The date cannot be after today.',
  'Escribe solo números.': 'Use numbers only.',
  'Escribe un número entero, sin decimales.':
      'Enter a whole number, without decimals.',
  'El número no puede ser negativo.': 'The number cannot be negative.',
  'Algún dato no tiene el formato correcto. Revisa los campos marcados e inténtalo de nuevo.':
      'Some information is not in the right format. Check the marked fields and try again.',
  'Esta sección cambió en otro dispositivo. Vuelve a abrirla para ver lo último guardado.':
      'This section changed on another device. Open it again to see the latest saved version.',
  'Falta la certificación médica. Esta parte quedará completa cuando la subas en Documentos; puedes hacerlo ahora o más tarde.':
      'The medical certification is missing. This part will be complete once you upload it in Documents; you can do it now or later.',
  'No hay requisitos pendientes.': 'There are no pending requirements.',
  'Puedes enviar tu solicitud con pendientes; el equipo podrá pedirte la información que falte.':
      'You can send your request with pending items; the team may ask you for the missing information.',
  'Falta el profesional de salud para poder enviar. Los demás pendientes puedes completarlos después; el equipo podrá pedirte la información que falte.':
      'The healthcare professional is required before sending. You can complete the other pending items later; the team may ask you for the missing information.',
  'Salir y continuar después': 'Exit and continue later',
};
