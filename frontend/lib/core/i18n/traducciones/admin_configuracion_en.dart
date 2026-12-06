/// Traducciones al inglés de Administración: requisitos por ruta, configuración, plantilla por tipo de documento, proveedores y reglas de ruta (F8).
/// Cada área tiene su propio archivo para que los cambios en paralelo no choquen.
const Map<String, String> adminConfiguracionEnglish = {
  // Menú y encabezados
  '52 · Administración de usuarios': '52 · User management',
  '53 · Roles y permisos': '53 · Roles and permissions',
  '54 · Catálogos': '54 · Catalogs',
  '55 · Plantillas oficiales': '55 · Official templates',
  '56 · Reportes': '56 · Reports',
  'Ítems de catálogos': 'Catalog items',
  'Tipos de documento': 'Document types',
  'Plantillas oficiales': 'Official templates',
  'Configuración del sistema': 'System settings',
  'Requisitos por ruta': 'Requirements by route',
  'Proveedores locales': 'Local providers',
  'Reglas de ruta': 'Route rules',

  // Comunes
  'Confirmar': 'Confirm',
  'Todas': 'All',
  'Todos': 'All',
  'Activos': 'Active',
  'Inactivos': 'Inactive',
  'Inactivo': 'Inactive',
  'Activa': 'Active',
  'Inactiva': 'Inactive',
  'Activado': 'On',
  'Desactivado': 'Off',
  'Activar': 'Activate',
  'Desactivar': 'Deactivate',
  'Copiar': 'Copy',
  'Quitar': 'Remove',
  'Sí': 'Yes',
  'No': 'No',
  'Ninguno': 'None',
  'Versión': 'Version',
  'Reglas': 'Rules',
  'Orden': 'Order',
  'Obligatorio': 'Required',
  'Opcional': 'Optional',
  'No hay cambios para guardar': 'There are no changes to save',
  'No se pudo completar la acción.': 'The action could not be completed.',
  'Último cambio': 'Last change',
  'Mostrar inactivos': 'Show inactive',

  // Errores del backend
  'El servidor rechazó los datos.': 'The server rejected the data.',
  'Tu cuenta no tiene permiso para esta acción.':
      'Your account does not have permission for this action.',
  'Tu sesión venció. Vuelve a iniciar sesión.':
      'Your session expired. Please sign in again.',
  'El registro ya no existe. Actualiza la lista.':
      'The record no longer exists. Refresh the list.',
  'Ese documento ya es requisito de esa ruta: edítalo o reactívalo en la lista.':
      'That document is already a requirement for that route: edit it or reactivate it in the list.',
  'El tipo de documento está inactivo: actívalo antes de usarlo como requisito.':
      'The document type is inactive: activate it before using it as a requirement.',
  'El tipo tiene requisitos activos: desactívalos antes de desactivar el tipo.':
      'The type has active requirements: deactivate them before deactivating the type.',
  'Esa versión ya se usó en evaluaciones y no se puede modificar: crea una versión nueva.':
      'That version was already used in evaluations and cannot be changed: create a new version.',
  'Esa versión no tiene reglas.': 'That version has no rules.',
  'Ya hay una regla con ese nombre en la versión.':
      'There is already a rule with that name in the version.',

  // Etiquetas de códigos
  'Divulgación de información médica': 'Disclosure of medical information',
  'Uso de imágenes para marketing': 'Use of images for marketing',
  'Telesalud': 'Telehealth',
  'Condiciones de atención': 'Conditions of care',
  'Borrador': 'Draft',
  'Captura': 'Capture',
  'En revisión': 'In review',
  'Información adicional': 'Additional information',
  'En evaluación': 'In evaluation',
  'Paquete al exterior': 'Package abroad',
  'Completa': 'Complete',
  'Enviada': 'Sent',
  'Aceptada': 'Accepted',
  'Denegada': 'Denied',
  'Derivada en Honduras': 'Referred in Honduras',
  'Atendida en Honduras': 'Treated in Honduras',
  'Información médica': 'Medical information',
  'Embarazo y nacimiento': 'Pregnancy and birth',
  'Antecedentes médicos': 'Medical history',
  'Medicamentos y alergias': 'Medications and allergies',
  'Crecimiento y movilidad': 'Growth and mobility',
  'Educación': 'Education',
  'Profesional de salud': 'Health professional',
  'Consentimientos': 'Consents',
  'Médico': 'Medical',
  'Formulario': 'Form',
  'Consentimiento firmado': 'Signed consent',
  'Identidad': 'Identity',
  'Financiero': 'Financial',
  'Otro': 'Other',
  'Evaluación': 'Evaluation',
  'Honduras': 'Honduras',
  'Hospital Shriners México': 'Shriners Hospital Mexico',
  'Programa internacional (Tampa)': 'International program (Tampa)',
  'Por evaluar': 'To be evaluated',
  'Hospital público': 'Public hospital',
  'Hospital privado': 'Private hospital',
  'Clínica': 'Clinic',
  'Jornada médica': 'Medical outreach day',

  // Configuración: claves
  'Contactos oficiales': 'Official contacts',
  'Organización, teléfono, correo y horario que ve la familia en Ayuda. El horario y la dirección van en español e inglés.':
      'Organization, phone, email and hours the family sees in Help. Hours and address go in Spanish and English.',
  'Artículos de ayuda': 'Help articles',
  'Artículos en español (es) y en inglés (en), con los mismos códigos en los dos idiomas.':
      'Articles in Spanish (es) and English (en), with the same codes in both languages.',
  'Permitir varias solicitudes abiertas por niño':
      'Allow several open requests per child',
  'Si está apagado, cada niño tiene una sola solicitud abierta.':
      'When off, each child has a single open request.',
  'Consentimientos que requieren firma': 'Consents that require a signature',
  'Los consentimientos marcados quedan con firma pendiente hasta que se sube la hoja firmada.':
      'Selected consents stay pending signature until the signed form is uploaded.',
  'Umbral de confianza del OCR': 'OCR confidence threshold',
  'De 0 a 1. Los campos con menor confianza se marcan como dudosos para revisión.':
      'From 0 to 1. Fields with lower confidence are flagged as doubtful for review.',
  'Bloquear el paquete con firmas pendientes':
      'Block the package with pending signatures',
  'Si está encendido, no se genera el paquete final mientras falten firmas.':
      'When on, the final package is not generated while signatures are missing.',
  'Consentimiento que exige cada sección': 'Consent required by each section',
  'Objeto sección → consentimiento. Sin ese consentimiento aceptado, la sección queda en blanco en el paquete.':
      'Object section → consent. Without that consent accepted, the section stays blank in the package.',
  'Consentimiento que exige cada categoría de documento':
      'Consent required by each document category',
  'Objeto categoría → consentimiento. Sin ese consentimiento aceptado, el documento no se anexa al paquete.':
      'Object category → consent. Without that consent accepted, the document is not attached to the package.',
  'Exigir correo verificado para iniciar sesión':
      'Require a verified email to sign in',
  'Si está encendido, nadie entra sin verificar su correo.':
      'When on, nobody signs in without verifying their email.',
  'Varios voluntarios en un mismo caso': 'Several volunteers on the same case',
  'Permite asignar a la vez más de un voluntario a un caso, por ejemplo en una jornada.':
      'Allows assigning more than one volunteer to a case at the same time, for example during an outreach day.',
  'Estados ocultos en el tablero del coordinador':
      'Statuses hidden on the coordinator board',
  'El tablero no muestra estos estados si no se filtra por estado. No se pueden ocultar todos.':
      'The board does not show these statuses unless filtered by status. Not all of them can be hidden.',

  // Configuración: validación
  'Elige sí o no': 'Choose yes or no',
  'Escribe un número válido': 'Enter a valid number',
  'El número está fuera del rango permitido':
      'The number is outside the allowed range',
  'El valor no puede quedar vacío': 'The value cannot be empty',
  'El JSON no es válido': 'The JSON is not valid',
  'No repitas valores': 'Do not repeat values',
  'Valores no permitidos': 'Values not allowed',
  'No puedes ocultar todos los estados del tablero':
      'You cannot hide every status on the board',
  'Campos no permitidos': 'Fields not allowed',
  'Escribe el texto en español (es) y en inglés (en)':
      'Write the text in Spanish (es) and English (en)',
  'El valor debe ser un objeto JSON': 'The value must be a JSON object',
  'Faltan campos o son demasiado largos': 'Fields are missing or too long',
  'Escribe un correo válido': 'Enter a valid email',
  'dePrueba debe ser true o false': 'dePrueba must be true or false',
  'Cada idioma lleva una lista de hasta 50 artículos':
      'Each language has a list of up to 50 articles',
  'Cada artículo lleva codigo, titulo y cuerpo':
      'Each article has codigo, titulo and cuerpo',
  'Código de artículo repetido': 'Repeated article code',
  'Los dos idiomas deben tener los mismos códigos de artículo':
      'Both languages must have the same article codes',
  'Consentimiento no reconocido': 'Unrecognized consent',
  'Sin valor cargado': 'No value loaded',

  // Configuración: pantallas
  'Configuración guardada': 'Settings saved',
  'Reglas que la organización puede cambiar sin publicar una versión nueva. Cada cambio queda en la bitácora con el valor anterior.':
      'Rules the organization can change without releasing a new version. Each change is logged with the previous value.',
  'No hay claves de configuración disponibles.':
      'There are no settings available.',
  'Guardar configuración': 'Save settings',
  'El cambio se aplica de inmediato para todos los usuarios. ¿Guardar?':
      'The change applies immediately to all users. Save?',
  'Valor numérico': 'Numeric value',
  'Valor': 'Value',
  'Un valor por línea': 'One value per line',
  'Valor en JSON': 'Value in JSON',
  'Validar y dar formato': 'Validate and format',
  'Esta clave todavía no tiene valor. Al guardar se crea.':
      'This setting has no value yet. Saving creates it.',

  // Requisitos por ruta
  'Requisitos actualizados': 'Requirements updated',
  'Cubierto por las secciones': 'Covered by the sections',
  'Tipo de documento inactivo': 'Inactive document type',
  'Documentos que se piden en la evaluación y en cada ruta. Desactivar un requisito no cambia los documentos ya capturados.':
      'Documents requested in the evaluation and on each route. Deactivating a requirement does not change documents already captured.',
  'Agregar requisito': 'Add requirement',
  'Editar requisito': 'Edit requirement',
  'Esta ruta no pide documentos por ahora.':
      'This route does not request documents for now.',
  'Desactivar requisito': 'Deactivate requirement',
  'Desde ahora este documento no se pedirá en esta ruta. Los documentos ya capturados no cambian. ¿Continuar?':
      'From now on this document will not be requested on this route. Documents already captured do not change. Continue?',
  'Tipo de documento': 'Document type',
  'Elige un tipo': 'Choose a type',
  'Ruta o etapa': 'Route or stage',
  'La ruta y el tipo de documento no cambian. Para otro documento, agrega un requisito nuevo.':
      'The route and document type do not change. For another document, add a new requirement.',
  'Orden en la lista': 'Order in the list',
  'Escribe un número de 0 a 1000': 'Enter a number from 0 to 1000',
  'Secciones que cubren este documento': 'Sections that cover this document',
  'Si la familia completa estas secciones en la app, el documento cuenta como entregado.':
      'If the family completes these sections in the app, the document counts as delivered.',
  'Requisito activo': 'Active requirement',

  // Plantilla del tipo de documento
  'Plantilla del tipo de documento actualizada':
      'Document type template updated',
  'Quitar plantilla': 'Remove template',
  'Sin plantilla, el OCR deja de correr en los documentos nuevos de este tipo. Los datos ya extraídos no cambian. ¿Continuar?':
      'Without a template, OCR stops running on new documents of this type. Data already extracted does not change. Continue?',
  'zonas de OCR': 'OCR zones',
  'Versión inactiva': 'Inactive version',
  'Sin zonas de OCR: el OCR no correrá': 'No OCR zones: OCR will not run',
  'Vinculada ahora': 'Currently linked',
  'Plantilla para OCR': 'OCR template',
  'El OCR solo corre en los documentos de este tipo si tienen una plantilla vinculada con zonas de OCR. Sin vínculo, la captura funciona pero los datos no se extraen automáticamente. Si la versión vinculada se reemplaza, el OCR usa la versión activa del mismo código. Cambiar la plantilla sube la versión del tipo de documento.':
      'OCR only runs on documents of this type when they have a linked template with OCR zones. Without a link, capture works but data is not extracted automatically. If the linked version is replaced, OCR uses the active version of the same code. Changing the template raises the document type version.',
  'Sin plantilla': 'No template',
  'El OCR no corre para este tipo de documento.':
      'OCR does not run for this document type.',
  'No hay plantillas registradas. Regístralas en Plantillas oficiales (55).':
      'There are no registered templates. Register them in Official templates (55).',
  'Sin plantilla: el OCR no corre': 'No template: OCR does not run',
  'Plantilla para OCR vinculada': 'OCR template linked',

  // Proveedores locales
  'Proveedor guardado': 'Provider saved',
  'Hospitales, clínicas y jornadas en Honduras a los que el coordinador puede derivar un caso. Un proveedor inactivo no aparece para nuevas derivaciones.':
      'Hospitals, clinics and outreach days in Honduras to which the coordinator can refer a case. An inactive provider does not appear for new referrals.',
  'Agregar proveedor': 'Add provider',
  'Editar proveedor': 'Edit provider',
  'No hay proveedores con este filtro.':
      'There are no providers with this filter.',
  'Elige el departamento': 'Choose the department',
  'Elige de 1 a 30 especialidades': 'Choose 1 to 30 specialties',
  'Desactivar proveedor': 'Deactivate provider',
  'El proveedor dejará de aparecer para nuevas derivaciones. Las citas ya registradas no cambian. ¿Continuar?':
      'The provider will no longer appear for new referrals. Appointments already registered do not change. Continue?',
  'Nombre del proveedor': 'Provider name',
  'Tipo de proveedor': 'Provider type',
  'Departamento': 'Department',
  'Municipio (opcional)': 'Municipality (optional)',
  'Sin municipio': 'No municipality',
  'Especialidades que atiende': 'Specialties offered',
  'Del catálogo de especialidades médicas. El coordinador solo puede derivar a la especialidad que el proveedor atiende.':
      'From the medical specialties catalog. The coordinator can only refer to a specialty the provider offers.',
  'fuera del catálogo': 'not in the catalog',
  'Contacto (opcional)': 'Contact (optional)',
  'Teléfono': 'Phone',
  'Correo': 'Email',
  'Dirección': 'Address',
  'Notas internas (opcional)': 'Internal notes (optional)',
  'Proveedor activo': 'Active provider',
  'Escribe de 2 a 200 caracteres': 'Enter 2 to 200 characters',
  'Escribe de 4 a 30 caracteres': 'Enter 4 to 30 characters',
  'Escribe de 2 a 500 caracteres': 'Enter 2 to 500 characters',
  'Máximo 2000 caracteres': 'Maximum 2000 characters',

  // Reglas de ruta
  'Regla guardada': 'Rule saved',
  'Las sugerencias de ruta nuevas usarán las reglas de esta versión.':
      'New route suggestions will use the rules of this version.',
  'Deja de usarse la versión activa': 'The active version stops being used',
  'Las evaluaciones ya registradas no cambian. ¿Activar?':
      'Evaluations already registered do not change. Activate?',
  'Versión activada': 'Version activated',
  'Copiar en una versión nueva': 'Copy into a new version',
  'Se copian todas las reglas de esta versión. La versión nueva queda inactiva hasta que la actives. ¿Continuar?':
      'All the rules of this version are copied. The new version stays inactive until you activate it. Continue?',
  'Versión copiada': 'Version copied',
  'Reglas copiadas': 'Rules copied',
  'Sugiere': 'Suggests',
  'Criterios que sugieren atender en Honduras o derivar al exterior. Las reglas solo sugieren: una persona decide la ruta.':
      'Criteria that suggest care in Honduras or referral abroad. Rules only suggest: a person decides the route.',
  'Todavía no hay reglas. Sin reglas activas, todas las sugerencias quedan "Por evaluar".':
      'There are no rules yet. Without active rules, every suggestion stays "To be evaluated".',
  'Usada en evaluaciones': 'Used in evaluations',
  'Esta versión ya se usó en evaluaciones y no se puede modificar. Para cambiar criterios, cópiala en una versión nueva, ajústala y actívala.':
      'This version was already used in evaluations and cannot be changed. To change criteria, copy it into a new version, adjust it and activate it.',
  'Las sugerencias nuevas usan esta versión. Puedes editarla mientras ninguna evaluación la use.':
      'New suggestions use this version. You can edit it while no evaluation uses it.',
  'Esta versión no está activa: sus reglas no se usan hasta activarla.':
      'This version is not active: its rules are not used until it is activated.',
  'Agregar regla': 'Add rule',
  'Nueva versión': 'New version',
  'Activar esta versión': 'Activate this version',
  'Esta versión no tiene reglas.': 'This version has no rules.',
  'Ver regla': 'View rule',
  'Nueva regla': 'New rule',
  'Editar regla': 'Edit rule',
  'Usada en evaluaciones: solo lectura.': 'Used in evaluations: read only.',
  'La regla solo sugiere una ruta; una persona decide.':
      'The rule only suggests a route; a person decides.',
  'Nombre interno': 'Internal name',
  'Prioridad (menor se evalúa primero)': 'Priority (lower is evaluated first)',
  'Ruta sugerida': 'Suggested route',
  'Motivo en español': 'Reason in Spanish',
  'Motivo en inglés': 'Reason in English',
  'Condición (JSON Logic)': 'Condition (JSON Logic)',
  'Solo puede usar los hechos disponibles, nunca texto clínico libre. Ejemplo: {"in": ["pie_zambo", {"var": "tiposAtencion"}]}':
      'It can only use the available facts, never free clinical text. Example: {"in": ["pie_zambo", {"var": "tiposAtencion"}]}',
  'Hechos disponibles (toca para insertar)': 'Available facts (tap to insert)',
  'Usa minúsculas, números y guiones bajos (empieza con letra)':
      'Use lowercase letters, numbers and underscores (start with a letter)',
  'Escribe un número entero de 0 a 10000':
      'Enter a whole number from 0 to 10000',
  'Escribe de 5 a 1000 caracteres': 'Enter 5 to 1000 characters',
  'Escribe la condición': 'Write the condition',
  'La condición no es JSON válido': 'The condition is not valid JSON',
  'La condición debe ser un objeto JSON con un operador':
      'The condition must be a JSON object with an operator',
  'La condición debe tener exactamente un operador en el primer nivel':
      'The condition must have exactly one operator at the top level',
  'Operador no reconocido': 'Unrecognized operator',
  'Variables que no son hechos disponibles':
      'Variables that are not available facts',
};
