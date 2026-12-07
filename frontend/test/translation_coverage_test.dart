import 'dart:io';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_rules.dart';
import 'package:contigo_frontend/features/documentos/document_page_rules.dart';
import 'package:contigo_frontend/features/documentos/document_status.dart';
import 'package:contigo_frontend/features/medico/medical_flow.dart';
import 'package:contigo_frontend/features/medico/professional_rules.dart';
import 'package:contigo_frontend/features/seguimiento/family_followup.dart';
import 'package:contigo_frontend/features/seguimiento/followup_data.dart';
import 'package:contigo_frontend/features/voluntario/volunteer_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pantallas cuyos textos deben estar completos en inglés. Al traducir otra
/// área, agrega aquí sus pantallas.
const _screens = [
  'lib/features/seguimiento/family_followup.dart',
  'lib/features/documentos/documents_flow.dart',
  'lib/features/voluntario/volunteer_flow.dart',
  'lib/features/voluntario/ocr_field_correction_page.dart',
  'lib/features/coordinador/coordinator_flow.dart',
  'lib/features/coordinador/coordinator_honduras_page.dart',
  'lib/features/coordinador/coordinator_assignment_page.dart',
  'lib/features/coordinador/coordinator_corrections.dart',
  'lib/features/pacientes/patient_edit_page.dart',
  'lib/features/medico/medical_flow.dart',
  'lib/features/medico/medical_prototype_widgets.dart',
  'lib/features/admin/admin_flow.dart',
  'lib/features/admin/admin_real_pages.dart',
  'lib/features/admin/admin_templates_page.dart',
  'lib/features/admin/admin_catalog_items_page.dart',
  'lib/features/admin/document_types_page.dart',
  'lib/features/admin/admin_configuration_page.dart',
  'lib/features/admin/admin_document_type_template.dart',
  'lib/features/admin/admin_local_providers_page.dart',
  'lib/features/admin/admin_route_requirements_page.dart',
  'lib/features/admin/admin_route_rules_page.dart',
  'lib/features/admin/admin_ui_shared.dart',
  'lib/features/access/access_screen.dart',
  'lib/features/access/email_verification_page.dart',
  'lib/features/access/legal_documents.dart',
  'lib/features/familia/widgets/family_prototype_shell.dart',
  'lib/features/home/family_home.dart',
  'lib/features/pacientes/patient_detail_page.dart',
  'lib/features/pacientes/patients_page.dart',
  'lib/features/perfil/profile_page.dart',
  'lib/features/solicitudes/new_request_page.dart',
  'lib/main.dart',
];

/// Uno o varios literales seguidos ('a' 'b'), unidos como los une Dart.
const _literals = r"((?:'(?:[^'\\]|\\.)*'\s*)+)";

String _join(String group) => RegExp(r"'((?:[^'\\]|\\.)*)'")
    .allMatches(group)
    .map((m) => m.group(1)!)
    .join()
    .replaceAll(r'\n', '\n')
    .replaceAll(r"\'", "'");

/// Textos en español que la pantalla muestra a través de la traducción.
Set<String> _translatable(String source) {
  final patterns = [
    // _tr('…'), ContigoText('…'), ErrorNotice('…'), showMessage(context, '…').
    RegExp(r"(?:_tr|_t|adminTr|ContigoText|ContigoLanguage\.translate|ErrorNotice)\(\s*" +
        _literals),
    // Ayudantes que traducen su texto: fieldDecoration, _link, _stat y los de admin.
    RegExp(r"\b(?:fieldDecoration|_link|_stat|_counter|_tile|_metric|_dateLabel)\(\s*" +
        _literals),
    // _step(51, 'título', 'subtítulo', …) de admin.
    RegExp(r"\b_step\(\s*\w+,\s*" + _literals),
    RegExp(r"\b_step\(\s*\w+,\s*\w+,\s*" + _literals),
    RegExp(r"\b_step\(\s*\w+,\s*'[^']*',\s*" + _literals),
    // Encabezados del área médica.
    RegExp(r"\b(?:stageLabel|description):\s*" + _literals),
    // _heading(42, 'título', 'subtítulo', …) del coordinador.
    RegExp(r"_heading\(\s*\d+,\s*" + _literals),
    RegExp(r"_heading\(\s*\d+,\s*'[^']*',\s*" + _literals),
    // Errores propios que la pantalla muestra sin el prefijo de StateError.
    RegExp(r"StateError\(\s*" + _literals),
    // Mapas código → etiqueta ('imagen_borrosa': 'Imagen borrosa').
    // Solo valores con mayúscula: los minúsculos son códigos o campos del payload.
    RegExp(r"'[a-zA-Z_]+':\s*(?='[A-ZÁÉÍÓÚ¿¡])" + _literals + r","),
    // Ramas de switch que dan una etiqueta ('activo' => 'Activo',).
    RegExp(r"=>\s*(?='[A-ZÁÉÍÓÚ¿¡])" + _literals + r","),
    RegExp(r"showMessage\(\s*context,\s*" + _literals),
    // title: / subtitle: de FamilyStepHeader, FamilyPrototypeShell y ContigoScaffold.
    RegExp(r"\b(?:title|subtitle):\s*" + _literals),
    RegExp(r"\btitle:\s*[\w.!]+\s*\?\s*" + _literals),
    RegExp(r"\btitle:\s*[\w.!]+\s*\?\s*'[^']*'\s*:\s*" + _literals),
    // _StageHeading('título', 'descripción') y _action('título', …).
    RegExp(r"(?:_StageHeading|_action)\(\s*" + _literals),
    RegExp(r"_StageHeading\(\s*'[^']*',\s*" + _literals),
    // Filtros ('codigo', 'Etiqueta') y contactos add('Etiqueta', …).
    RegExp(r"\('[a-z_]+',\s*(?='[A-ZÁÉÍÓÚ¿¡])" + _literals + r"\)"),
    // Solo etiquetas: add('q=…') arma parámetros de la URL.
    RegExp(r"\badd\(\s*(?='[A-ZÁÉÍÓÚ])" + _literals),
  ];
  return {
    for (final pattern in patterns)
      for (final match in pattern.allMatches(source)) _join(match.group(1)!),
  }..removeWhere((text) =>
      // Las cadenas compuestas ('${_tr('Caso')} $code') se revisan por partes.
      // '$e' muestra el mensaje de la excepción tal como llega.
      text.trim().isEmpty || text.startsWith(r'$'));
}

/// ContigoLanguage traduce algunos textos por su prefijo ('¡Hola, $nombre!').
bool _translatedByPrefix(String text) {
  final previous = ContigoLanguage.current.value;
  ContigoLanguage.current.value = 'en';
  try {
    return ContigoLanguage.translate(text) != text;
  } finally {
    ContigoLanguage.current.value = previous;
  }
}

bool _hasEnglish(String text) =>
    ContigoLanguage.hasEnglish(text) || _translatedByPrefix(text);

void main() {
  for (final path in _screens) {
    final source = File(path).readAsStringSync();

    test('todos los textos de $path tienen inglés', () {
      final texts = _translatable(source);
      expect(texts, isNotEmpty);
      final missing = texts.where((t) => !_hasEnglish(t)).toList()..sort();
      expect(missing, isEmpty, reason: 'Faltan en el diccionario');
    });

    test('$path no deja textos fijos sin traducir', () {
      final interpolated = _translatable(source)
          .where((t) => t.contains(r'$') && !_translatedByPrefix(t));
      expect(interpolated, isEmpty,
          reason: 'Una cadena con \${…} nunca coincide con el diccionario');
      final raw = RegExp(
              r"(?<![A-Za-z])Text\(\s*'[A-Za-zÁÉÍÓÚÑáéíóúñ¿¡]|"
              r"\b(?:tooltip|hintText|labelText|helperText):\s*'[A-Za-zÁÉÍÓÚ¿¡]|"
              // Mensajes de validadores: Flutter los muestra sin traducir.
              r"\?\s*'[A-ZÁÉÍÓÚ¿¡][^']*'\s*:\s*null\b|"
              r"\?\s*null\s*:\s*'[A-ZÁÉÍÓÚ¿¡]")
          .allMatches(source)
          .map((m) => source.substring(m.start, m.end + 30))
          .toList();
      expect(raw, isEmpty, reason: 'Envuélvelos en ContigoText o _tr');
    });
  }

  test('las etiquetas calculadas tienen inglés', () {
    final texts = <String>{
      ...volunteerCaseStates.values,
      for (final code in const ['abierta', 'resuelta', 'anulada'])
        volunteerCorrectionState(code),
      for (final code in const ['propuesto', 'confirmado', 'corregido', null])
        ocrFieldState(code),
      for (final code in const [
        'CONFIANZA_BAJA',
        'FECHA_INVALIDA',
        'FECHA_FUTURA',
        'NUMERO_INVALIDO',
        'MUY_GRANDE',
        'VALOR_NO_PERMITIDO',
        'OTRO',
      ])
        ocrDoubtReason(code)!,
      for (final code in const ['MEXICO', 'INTERNACIONAL', 'HONDURAS', null])
        CoordinatorRules.routeLabel(code),
      for (final code in const ['en_cola', 'generando', 'listo', 'fallido'])
        CoordinatorRules.packageStateLabel(code),
      for (final code in const [
        'SOLICITUD_CREADA',
        'CAPTURA',
        'EN_REVISION',
        'EVALUACION_RUTA',
        'SIGUIENTE_PASO_SEGUN_RUTA',
        'DERIVADA_HN',
        'ATENDIDA_HN',
        'PAQUETE_EXTERIOR',
        'COMPLETA',
        'ENVIADA',
        'RESPUESTA',
      ])
        followupLabel(code),
      followupDate(null),
      for (final code in const ['completa', 'incompleta', 'vacia'])
        followupSectionStatus(code),
      for (final code in const [
        'seccion',
        'documento',
        'profesional',
        'consentimiento',
        null,
      ])
        followupMissingType(code),
      for (final code in const [
        'falta',
        'incompleta',
        'rechazado',
        'sin_validar',
        'ocr_sin_revisar',
        'firma_pendiente',
      ])
        followupMissingReason(code),
      for (final code in const ['app', 'fotos', null]) followupModality(code),
      for (final code in const ['VALIDADO', 'CAPTURADO', 'RECHAZADO', null])
        documentStatusLabel(code),
      for (final code in const [
        'en_cola',
        'procesando',
        'por_confirmar',
        'confirmada',
        'cancelada',
        'fallida',
        null,
      ])
        ocrStatusText(code),
      for (final code in const [
        'DOCUMENTO_NO_EDITABLE',
        'DOCUMENTO_OCR_EN_REVISION',
        'DOCUMENTO_ESTADO_INVALIDO',
        'DOCUMENTO_NO_VIGENTE',
        'SOLICITUD_EDICION_BLOQUEADA',
        'VALIDACION',
        'NO_ENCONTRADO',
      ])
        documentPageErrorText(ApiException('', 409, code)),
      for (final (_, title) in medicalSections) title,
      for (final value in const ['', 'x', '1', 'a@b']) ...[
        validateProfessionalName(value),
        validateProfessionalSpeciality(value),
        validateProfessionalPhone(value),
        validateProfessionalEmail(value),
      ].whereType<String>(),
      // Encabezado de área de FamilyStepHeader.
      'ÁREA FAMILIAR',
      'SOLICITUD MÉDICA',
      'DOCUMENTOS',
      'SEGUIMIENTO',
      'VOLUNTARIADO',
      'COORDINACIÓN',
      'ADMINISTRACIÓN',
    };
    final missing =
        texts.where((t) => !ContigoLanguage.hasEnglish(t)).toList()..sort();
    expect(missing, isEmpty);
  });

  test('traduce un texto compuesto de seguimiento al cambiar el idioma', () {
    ContigoLanguage.current.value = 'en';
    addTearDown(() => ContigoLanguage.current.value = 'es');
    expect(ContigoLanguage.translate(followupLabel('EN_REVISION')),
        isNot(followupLabel('EN_REVISION')));
    expect(ContigoLanguage.translate('Mis solicitudes'), 'My requests');
  });
}

