import '../pacientes/family_errors.dart';

/// Reglas del profesional de salud (pantalla 19). Siguen el esquema Zod de
/// PUT /solicitudes/:id/profesional-salud; el backend sigue siendo quien decide.
///
/// Nombre, especialidad y teléfono son obligatorios en la app: sin ellos el
/// coordinador no puede confirmar el expediente y, una vez enviado, la familia
/// solo puede corregirlos si el coordinador abre una corrección de
/// `profesional_salud`.

/// Tipo de documento de la certificación médica.
const certificationDocumentType = 'certificacion_medica';

/// Máximo de caracteres del nombre (igual que el backend).
const professionalNameMaxLength = 200;

/// Máximo de caracteres del correo (igual que el backend).
const professionalEmailMaxLength = 254;

final _phoneSeparators = RegExp(r'[\s().-]');
final _hondurasLocal = RegExp(r'^\d{8}$');
final _hondurasWithCode = RegExp(r'^504\d{8}$');
final _internationalPhone = RegExp(r'^\+\d{8,15}$');
final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Igual que `normalizarTelefono` del backend: quita espacios, paréntesis,
/// puntos y guiones. Ocho dígitos son de Honduras (+504).
String normalizeProfessionalPhone(String value) {
  final clean = value.trim().replaceAll(_phoneSeparators, '');
  if (_hondurasLocal.hasMatch(clean)) return '+504$clean';
  if (_hondurasWithCode.hasMatch(clean)) return '+$clean';
  return clean;
}

/// El backend acepta `+` y de 8 a 15 dígitos después de normalizar.
bool isValidProfessionalPhone(String value) =>
    _internationalPhone.hasMatch(normalizeProfessionalPhone(value));

String? validateProfessionalName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Escribe el nombre del profesional de salud.';
  if (name.length > professionalNameMaxLength) {
    return 'El nombre puede tener hasta 200 caracteres.';
  }
  return null;
}

String? validateProfessionalSpeciality(String? value) =>
    value == null || value.isEmpty
    ? 'Selecciona la especialidad del profesional.'
    : null;

String? validateProfessionalPhone(String? value) {
  final phone = (value ?? '').trim();
  if (phone.isEmpty) return 'Escribe el teléfono del profesional de salud.';
  if (!isValidProfessionalPhone(phone)) {
    return 'Escribe un teléfono válido: 8 dígitos si es de Honduras, o el número con + y el código del país.';
  }
  return null;
}

/// El correo es opcional; si se escribe, debe ser válido.
String? validateProfessionalEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return null;
  if (email.length > professionalEmailMaxLength || !_email.hasMatch(email)) {
    return 'Escribe un correo electrónico válido.';
  }
  return null;
}

/// ¿Los campos obligatorios están completos y son válidos?
bool isProfessionalComplete({
  required String name,
  required String? speciality,
  required String phone,
  String email = '',
}) =>
    validateProfessionalName(name) == null &&
    validateProfessionalSpeciality(speciality) == null &&
    validateProfessionalPhone(phone) == null &&
    validateProfessionalEmail(email) == null;

/// Cuerpo de PUT /solicitudes/:id/profesional-salud.
///
/// `documentoCertificacionId` solo se envía cuando se conoce: en este endpoint
/// un `null` borra el vínculo con la certificación.
Map<String, dynamic> buildProfessionalPayload({
  required String name,
  required String speciality,
  required String phone,
  String email = '',
  String? certificationDocumentId,
}) {
  final contact = email.trim().toLowerCase();
  return {
    'nombre': name.trim().replaceAll(RegExp(r'\s+'), ' '),
    'especialidad': speciality,
    'telefono': normalizeProfessionalPhone(phone),
    'correo': contact.isEmpty ? null : contact,
    if (certificationDocumentId != null && certificationDocumentId.isNotEmpty)
      'documentoCertificacionId': certificationDocumentId,
  };
}

/// Documento vigente de la certificación médica en el detalle de la solicitud
/// (GET /solicitudes/:id → `documentos`), o null si todavía no existe.
String? certificationDocumentIdFrom(Map<String, dynamic> requestDetail) {
  final documents = requestDetail['documentos'];
  if (documents is! List) return null;
  for (final document in documents.whereType<Map>()) {
    final id = document['documentoId']?.toString();
    if (document['codigo'] == certificationDocumentType &&
        id != null &&
        id.isNotEmpty) {
      return id;
    }
  }
  return null;
}

/// ¿El cuerpo coincide con lo que ya guardó el servidor? En ese caso no hace
/// falta llamar al backend (por ejemplo, al volver a pasar por esta pantalla
/// con la solicitud ya enviada).
bool professionalPayloadUnchanged(
  Map<String, dynamic>? saved,
  Map<String, dynamic> payload,
) {
  if (saved == null) return false;
  for (final entry in payload.entries) {
    if (saved[entry.key]?.toString() != entry.value?.toString()) return false;
  }
  return true;
}

/// Campos obligatorios que faltan en `profesional` del detalle de la solicitud.
List<String> missingProfessionalFields(Map<String, dynamic>? professional) {
  bool empty(String key) =>
      (professional?[key]?.toString().trim() ?? '').isEmpty;
  return [
    for (final key in const ['nombre', 'especialidad', 'telefono'])
      if (empty(key)) key,
  ];
}

/// Antes de enviar a revisión: si el profesional es obligatorio y le faltan
/// datos, el envío se detiene mientras la familia todavía puede completarlos
/// (en CAPTURA). Después del envío ya no podría corregirlos desde la app.
bool professionalBlocksSubmission(Map<String, dynamic>? requestDetail) {
  final professional = requestDetail?['profesional'];
  if (professional is! Map) return false;
  return requestDetail?['estado'] == 'CAPTURA' &&
      professional['obligatorio'] == true &&
      missingProfessionalFields(
        Map<String, dynamic>.from(professional),
      ).isNotEmpty;
}

/// Código de la corrección que abre los datos del profesional tras el envío.
const professionalCorrectionSection = 'profesional_salud';

/// Con la respuesta de `GET /solicitudes/:id/correcciones?estado=abierta`:
/// ¿el equipo pidió corregir los datos del profesional de salud?
bool professionalCorrectionOpen(dynamic corrections) =>
    corrections is List &&
    corrections.whereType<Map>().any(
      (c) =>
          c['seccion'] == professionalCorrectionSection &&
          c['estado'] == 'abierta',
    );

/// Error del backend al guardar el profesional, en palabras para la familia.
String professionalErrorText(Object error) => familyErrorText(error, const {
  'SOLICITUD_EDICION_BLOQUEADA':
      'Tu solicitud ya fue enviada y estos datos no se pueden cambiar desde la app. Si necesitas corregirlos, escribe al Equipo Vanguardia en Mensajes.',
  'VALIDACION':
      'Revisa los datos del profesional: el teléfono, el correo o la especialidad no tienen un formato válido.',
  'NO_ENCONTRADO':
      'No encontramos esta solicitud. Vuelve al inicio e inténtalo de nuevo.',
});
