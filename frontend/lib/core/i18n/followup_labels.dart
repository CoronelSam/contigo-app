import 'contigo_language.dart';

/// Texto común de los dos resúmenes (médico y del expediente): el backend
/// permite enviar con pendientes y el equipo los pide después.
const familyPendingSubmitNote =
    'Puedes enviar tu solicitud con pendientes; el equipo podrá pedirte la información que falte.';

/// Cuando falta el profesional de salud el envío está bloqueado: el aviso
/// debe nombrar ese requisito en lugar de decir que se puede enviar.
const familyBlockedSubmitNote =
    'Falta el profesional de salud para poder enviar. Los demás pendientes puedes completarlos después; el equipo podrá pedirte la información que falte.';

/// Aviso de pendientes del resumen según si el envío está bloqueado.
String familyPendingNote({required bool blocked}) =>
    blocked ? familyBlockedSubmitNote : familyPendingSubmitNote;

/// Nombre visible de un requisito pendiente (`faltantes` del backend). Los
/// códigos del backend nunca deben mostrarse literalmente a las familias.
/// Lo usan el resumen médico, el resumen del expediente y el detalle del caso.
String familyPendingLabel(Map pending, {
  List<Map> sections = const [],
  List<Map> documents = const [],
  String? language,
}) {
  final english = (language ?? ContigoLanguage.current.value) == 'en';
  final code = (pending['codigo'] ?? '').toString();
  final type = (pending['tipo'] ?? '').toString().toLowerCase();
  final matches = type.contains('document') ? documents : sections;
  String? title;
  for (final entry in matches) {
    if (entry['codigo']?.toString() == code || entry['tipoDocumentoCodigo']?.toString() == code || entry['tipoDocumentoId']?.toString() == code) {
      title = (entry['titulo'] ?? entry['nombre'] ?? entry['etiqueta'])?.toString();
      break;
    }
  }
  const es = {
    'antecedentes_medicos': 'Antecedentes médicos',
    'informacion_medica': 'Información médica',
    'embarazo_nacimiento': 'Embarazo y nacimiento',
    'crecimiento_movilidad': 'Crecimiento y movilidad',
    'medicamentos_alergias': 'Medicamentos y alergias',
    'educacion': 'Educación',
    'profesional_salud': 'Profesional de salud',
    'consentimientos': 'Consentimientos',
    'fotos_condicion': 'Fotografías de la condición',
    // Consentimientos (`TIPOS_CONSENTIMIENTO` del backend).
    'divulgacion_informacion_medica': 'Autorización para divulgar información médica',
    'marketing': 'Uso de fotografías e historias con fines de difusión',
    'telesalud': 'Consentimiento para atención por telesalud',
    'condiciones_atencion': 'Condiciones de la atención',
  };
  const en = {
    'antecedentes_medicos': 'Medical history',
    'informacion_medica': 'Medical information',
    'embarazo_nacimiento': 'Pregnancy and birth',
    'crecimiento_movilidad': 'Growth and mobility',
    'medicamentos_alergias': 'Medications and allergies',
    'educacion': 'Education',
    'profesional_salud': 'Healthcare professional',
    'consentimientos': 'Consents',
    'fotos_condicion': 'Condition photographs',
    'divulgacion_informacion_medica': 'Authorization to disclose medical information',
    'marketing': 'Use of photos and stories for outreach',
    'telesalud': 'Consent for telehealth care',
    'condiciones_atencion': 'Terms of care',
  };
  if (type == 'profesional') title = null;
  // Un título del backend viene en español: se traduce si hay catálogo.
  title = title == null ? (english ? en : es)[code] : ContigoLanguage.translate(title);
  if (title == null || title.trim().isEmpty) {
    if (type == 'profesional') return english ? 'Healthcare professional' : 'Profesional de salud';
    return english ? 'Pending requirement' : 'Requisito pendiente';
  }
  return title;
}

/// Por qué falta un requisito, ya traducido. [professional] es el
/// `profesional` del expediente: el backend deja al profesional "incompleto"
/// también cuando sus datos están completos pero falta la certificación
/// (completitud.js, estadoProfesional); en ese caso se dice qué falta.
/// Es la misma regla en el resumen médico y en el del expediente.
String familyPendingReason(Map pending, {Map? professional}) {
  final motive = pending['motivo']?.toString();
  final dataComplete = professional != null &&
      ['nombre', 'especialidad', 'telefono'].every(
          (key) => (professional[key]?.toString().trim() ?? '').isNotEmpty);
  final reason = pending['tipo'] == 'profesional' && motive == 'incompleta' && dataComplete
      ? 'Falta la certificación médica'
      : switch (motive) {
          'falta' => 'Falta',
          'incompleta' => 'Incompleta',
          'rechazado' => 'Rechazado',
          'sin_validar' => 'Sin validar',
          'ocr_sin_revisar' => 'Pendiente de revisión',
          'firma_pendiente' => 'Firma pendiente',
          _ => motive ?? '',
        };
  return ContigoLanguage.translate(reason);
}

String familyRelationshipLabel(Object? value, {String? language}) {
  final english = (language ?? ContigoLanguage.current.value) == 'en';
  const es = {'madre': 'Madre', 'padre': 'Padre', 'abuela': 'Abuela', 'abuelo': 'Abuelo', 'tutor': 'Tutor', 'tutor_legal': 'Tutor legal', 'otro': 'Otro familiar'};
  const en = {'madre': 'Mother', 'padre': 'Father', 'abuela': 'Grandmother', 'abuelo': 'Grandfather', 'tutor': 'Guardian', 'tutor_legal': 'Legal guardian', 'otro': 'Other relative'};
  final code = (value ?? '').toString().toLowerCase().trim();
  return (english ? en : es)[code] ?? (english ? 'Guardian' : 'Responsable');
}

String familyPhoneLabel(Object? phone) {
  final clean = (phone ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');
  final digits = clean.startsWith('504') && clean.length == 11 ? clean.substring(3) : clean;
  if (digits.length == 8) return '+504 ${digits.substring(0,4)}-${digits.substring(4)}';
  return (phone ?? '').toString();
}
