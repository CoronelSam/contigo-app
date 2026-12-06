import 'dart:io';

import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/core/i18n/traducciones/coordinador_acciones_en.dart';
import 'package:contigo_frontend/features/coordinador/coordinator_action_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Textos en español que las pantallas nuevas pasan por `_tr(...)` o
/// `fieldDecoration(...)`.
Set<String> _literals(String path) {
  final source = File(path).readAsStringSync();
  final pattern = RegExp(r"(?:_tr|fieldDecoration)\(\s*'((?:[^'\\]|\\.)*)'");
  return pattern.allMatches(source).map((m) => m.group(1)!).toSet();
}

bool _hasEnglish(String spanish) =>
    ContigoLanguage.english.containsKey(spanish) ||
    coordinadorAccionesEnglish.containsKey(spanish);

void main() {
  const screens = [
    'lib/features/coordinador/coordinator_assignment_page.dart',
    'lib/features/coordinador/coordinator_corrections.dart',
  ];

  for (final path in screens) {
    test('todos los textos de $path tienen inglés', () {
      final texts = _literals(path);
      expect(texts, isNotEmpty);
      final missing = texts.where((t) => !_hasEnglish(t)).toList();
      expect(missing, isEmpty);
    });
  }

  test('estados, motivos y mensajes de las reglas tienen inglés', () {
    final texts = <String>{
      ...coordinatorCaseStateLabels.values,
      coordinatorCaseStateLabel(null),
      ...CoordinatorCorrectionRules.reasonLabels.values,
      for (final code in const [
        'ASIGNACION_DUPLICADA',
        'ASIGNACION_CASO_OCUPADO',
        'ASIGNACION_CASO_CERRADO',
        'ASIGNACION_CERRADA',
        'CORRECCION_NO_PERMITIDA',
        'CORRECCION_YA_ABIERTA',
        'DOCUMENTO_ESTADO_INVALIDO',
        'DOCUMENTO_NO_VIGENTE',
        'SOLICITUD_EDICION_BLOQUEADA',
        'SIN_PERMISO',
        'NO_ENCONTRADO',
        'VALIDACION',
      ])
        coordinatorActionErrorText(code, ''),
      CoordinatorCorrectionRules.validate(
        CoordinatorCorrectionKind.section,
        null,
        '',
      )!,
      CoordinatorCorrectionRules.validate(
        CoordinatorCorrectionKind.section,
        'otro',
        '',
        section: 'educacion',
      )!,
      CoordinatorCorrectionRules.validate(
        CoordinatorCorrectionKind.section,
        'otro',
        'x',
        section: 'consentimientos',
      )!,
      CoordinatorCorrectionRules.validate(
        CoordinatorCorrectionKind.rejectDocument,
        'otro',
        'x' * 1001,
      )!,
      CoordinatorCorrectionRules.resultMessage('EN_REVISION', 'INFO_ADICIONAL'),
      CoordinatorCorrectionRules.resultMessage(
        'INFO_ADICIONAL',
        'INFO_ADICIONAL',
      ),
    };
    final missing = texts.where((t) => !_hasEnglish(t)).toList();
    expect(missing, isEmpty);
  });

  test('el inglés se aplica al cambiar de idioma', () {
    ContigoLanguage.current.value = 'en';
    addTearDown(() => ContigoLanguage.current.value = 'es');
    expect(ContigoLanguage.translate('Asignar voluntario'), 'Assign volunteer');
    expect(ContigoLanguage.translate('Otro motivo'), 'Other reason');
  });
}
