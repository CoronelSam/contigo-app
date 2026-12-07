import 'dart:io';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_rules.dart';
import 'package:contigo_frontend/features/documentos/document_page_rules.dart';
import 'package:contigo_frontend/features/documentos/document_status.dart';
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
    RegExp(r"(?:_tr|_t|ContigoText|ContigoLanguage\.translate|ErrorNotice)\(\s*" +
        _literals),
    // Ayudantes que traducen su texto: fieldDecoration, _link, _stat.
    RegExp(r"\b(?:fieldDecoration|_link|_stat)\(\s*" + _literals),
    // _heading(42, 'título', 'subtítulo', …) del coordinador.
    RegExp(r"_heading\(\s*\d+,\s*" + _literals),
    RegExp(r"_heading\(\s*\d+,\s*'[^']*',\s*" + _literals),
    // Errores propios que la pantalla muestra sin el prefijo de StateError.
    RegExp(r"StateError\(\s*" + _literals),
    // Mapas código → etiqueta ('imagen_borrosa': 'Imagen borrosa').
    RegExp(r"'[a-z_]+':\s*" + _literals + r","),
    RegExp(r"showMessage\(\s*context,\s*" + _literals),
    // title: / subtitle: de FamilyStepHeader, FamilyPrototypeShell y ContigoScaffold.
    RegExp(r"\b(?:title|subtitle):\s*" + _literals),
    RegExp(r"\btitle:\s*[\w.!]+\s*\?\s*" + _literals),
    RegExp(r"\btitle:\s*[\w.!]+\s*\?\s*'[^']*'\s*:\s*" + _literals),
    // _StageHeading('título', 'descripción') y _action('título', …).
    RegExp(r"(?:_StageHeading|_action)\(\s*" + _literals),
    RegExp(r"_StageHeading\(\s*'[^']*',\s*" + _literals),
    // Filtros ('codigo', 'Etiqueta') y contactos add('Etiqueta', …).
    RegExp(r"\('[a-z_]+',\s*" + _literals + r"\)"),
    // Solo etiquetas: add('q=…') arma parámetros de la URL.
    RegExp(r"\badd\(\s*(?='[A-ZÁÉÍÓÚ])" + _literals),
  ];
  return {
    for (final pattern in patterns)
      for (final match in pattern.allMatches(source)) _join(match.group(1)!),
  }..removeWhere((text) =>
      // Las cadenas compuestas ('${_tr('Caso')} $code') se revisan por partes.
      text.trim().isEmpty || text.startsWith(r'${'));
}

void main() {
  for (final path in _screens) {
    final source = File(path).readAsStringSync();

    test('todos los textos de $path tienen inglés', () {
      final texts = _translatable(source);
      expect(texts, isNotEmpty);
      final missing =
          texts.where((t) => !ContigoLanguage.hasEnglish(t)).toList()..sort();
      expect(missing, isEmpty, reason: 'Faltan en el diccionario');
    });

    test('$path no deja textos fijos sin traducir', () {
      final interpolated = _translatable(source).where((t) => t.contains(r'$'));
      expect(interpolated, isEmpty,
          reason: 'Una cadena con \${…} nunca coincide con el diccionario');
      final raw = RegExp(
              r"(?<![A-Za-z])Text\(\s*'[A-Za-zÁÉÍÓÚÑáéíóúñ¿¡]|"
              r"\b(?:tooltip|hintText|labelText|helperText):\s*'")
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

