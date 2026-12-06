import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/i18n/contigo_language.dart';
import 'package:contigo_frontend/core/i18n/traducciones/admin_configuracion_en.dart';
import 'package:contigo_frontend/features/admin/admin_config_values.dart';
import 'package:contigo_frontend/features/admin/admin_route_payloads.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Configuración: tipo de cada clave', () {
    test(
      'las claves conocidas tienen su tipo y las desconocidas se deducen',
      () {
        expect(
          adminConfigSpecFor('ocr.umbral_confianza', 0.8).kind,
          AdminConfigKind.numero,
        );
        expect(
          adminConfigSpecFor('auth.exigir_correo_verificado', false).kind,
          AdminConfigKind.booleano,
        );
        expect(
          adminConfigSpecFor('tablero.estados_ocultos', []).kind,
          AdminConfigKind.lista,
        );
        expect(
          adminConfigSpecFor('contactos.oficiales', {}).kind,
          AdminConfigKind.json,
        );
        expect(
          adminConfigSpecFor('nueva.texto', 'hola').kind,
          AdminConfigKind.texto,
        );
        expect(
          adminConfigSpecFor('nueva.lista', ['a']).kind,
          AdminConfigKind.lista,
        );
        expect(
          adminConfigSpecFor('nueva.mixta', [1, 'a']).kind,
          AdminConfigKind.json,
        );
        expect(
          adminConfigSpecFor('nueva.nula', null).kind,
          AdminConfigKind.json,
        );
      },
    );

    test('convierte el valor a texto editable', () {
      final lista = adminConfigSpecs['tablero.estados_ocultos']!;
      expect(
        adminConfigToText(lista, ['BORRADOR', 'ACEPTADA']),
        'BORRADOR\nACEPTADA',
      );
      final json = adminConfigSpecs['paquete.consentimiento_anexos']!;
      expect(
        adminConfigToText(json, {'medico': 'telesalud'}),
        '{\n  "medico": "telesalud"\n}',
      );
      expect(adminConfigToText(json, null), '{}');
    });
  });

  group('Configuración: validación antes de enviar', () {
    final umbral = adminConfigSpecs['ocr.umbral_confianza']!;
    final booleano = adminConfigSpecs['auth.exigir_correo_verificado']!;
    final firmas = adminConfigSpecs['consentimientos.requieren_firma']!;
    final ocultos = adminConfigSpecs['tablero.estados_ocultos']!;

    test('número entre 0 y 1, con punto o coma decimal', () {
      expect(adminParseConfigValue(umbral, '0.75').valor, 0.75);
      expect(adminParseConfigValue(umbral, '0,9').valor, 0.9);
      expect(adminParseConfigValue(umbral, '1').valor, 1);
      expect(adminParseConfigValue(umbral, '1.2').ok, isFalse);
      expect(adminParseConfigValue(umbral, '-0.1').ok, isFalse);
      expect(adminParseConfigValue(umbral, 'abc').ok, isFalse);
      expect(adminParseConfigValue(umbral, '').ok, isFalse);
    });

    test('booleano desde el interruptor o texto', () {
      expect(adminParseConfigValue(booleano, true).valor, true);
      expect(adminParseConfigValue(booleano, 'false').valor, false);
      expect(adminParseConfigValue(booleano, 'quizá').ok, isFalse);
    });

    test('listas: solo opciones válidas, sin repetir y en orden', () {
      final r = adminParseConfigValue(firmas, ['telesalud', 'marketing']);
      expect(r.valor, ['marketing', 'telesalud']);
      expect(adminParseConfigValue(firmas, <String>[]).valor, isEmpty);
      final ajeno = adminParseConfigValue(firmas, ['firma_inventada']);
      expect(ajeno.ok, isFalse);
      expect(ajeno.detalle, 'firma_inventada');
      expect(adminParseConfigValue(firmas, 'telesalud\ntelesalud').ok, isFalse);
    });

    test('el tablero no puede ocultar todos los estados', () {
      expect(adminParseConfigValue(ocultos, ['BORRADOR']).ok, isTrue);
      expect(adminParseConfigValue(ocultos, adminRequestStates).ok, isFalse);
    });

    test('contactos oficiales con su forma', () {
      final spec = adminConfigSpecs['contactos.oficiales']!;
      const valido =
          '{"organizacion":"Org de prueba","telefono":"+504 0000-0000",'
          '"correo":"contacto@ejemplo.test","horario":{"es":"Lunes","en":"Monday"}}';
      expect(adminParseConfigValue(spec, valido).ok, isTrue);
      expect(adminParseConfigValue(spec, '{"organizacion":').ok, isFalse);
      expect(adminParseConfigValue(spec, '[]').ok, isFalse);
      expect(
        adminParseConfigValue(
          spec,
          valido.replaceFirst('contacto@ejemplo.test', 'no-es'),
        ).ok,
        isFalse,
      );
      expect(
        adminParseConfigValue(
          spec,
          valido.replaceFirst('"en":"Monday"', ''),
        ).ok,
        isFalse,
      );
      final extra = adminParseConfigValue(
        spec,
        valido.replaceFirst('{', '{"fax":"1",'),
      );
      expect(extra.ok, isFalse);
      expect(extra.detalle, 'fax');
    });

    test('artículos de ayuda con los mismos códigos en los dos idiomas', () {
      final spec = adminConfigSpecs['ayuda.articulos']!;
      const articulo = '{"codigo":"como_usar","titulo":"T","cuerpo":"C"}';
      expect(
        adminParseConfigValue(spec, '{"es":[$articulo],"en":[$articulo]}').ok,
        isTrue,
      );
      expect(
        adminParseConfigValue(spec, '{"es":[$articulo],"en":[]}').ok,
        isFalse,
      );
      expect(
        adminParseConfigValue(
          spec,
          '{"es":[$articulo,$articulo],"en":[$articulo]}',
        ).ok,
        isFalse,
      );
    });

    test('consentimiento por sección o categoría', () {
      final secciones = adminConfigSpecs['paquete.consentimiento_secciones']!;
      expect(
        adminParseConfigValue(
          secciones,
          '{"educacion":"divulgacion_informacion_medica"}',
        ).ok,
        isTrue,
      );
      // `consentimientos` es sección del formulario pero no se guarda como JSON.
      expect(
        adminParseConfigValue(secciones, '{"consentimientos":"telesalud"}').ok,
        isFalse,
      );
      final anexos = adminConfigSpecs['paquete.consentimiento_anexos']!;
      expect(
        adminParseConfigValue(anexos, '{"medico":"telesalud"}').ok,
        isTrue,
      );
      expect(adminParseConfigValue(anexos, '{"medico":"otro"}').ok, isFalse);
    });

    test('resumen legible para la lista', () {
      expect(adminConfigPreview(booleano, true), 'Sí');
      expect(adminConfigPreview(firmas, ['telesalud']), 'Telesalud');
      expect(adminConfigPreview(firmas, []), 'Ninguno');
      expect(adminConfigPreview(umbral, null), 'Sin valor cargado');
      expect(adminConfigPreview(booleano, false, tr: (s) => '[$s]'), '[No]');
    });
  });

  group('Reglas de ruta: condición JSON Logic', () {
    test('acepta una condición con hechos disponibles', () {
      final r = adminParseRuleCondition(
        '{"and":[{">":[{"var":"proveedoresLocalesEnDepartamento"},0]},'
        '{"in":["pie_zambo",{"var":"tiposAtencion"}]}]}',
        adminDefaultRuleFacts,
      );
      expect(r.ok, isTrue);
      expect(r.condicion!.keys.single, 'and');
    });

    test('rechaza JSON inválido, listas y objetos sin un solo operador', () {
      expect(adminParseRuleCondition('', const []).ok, isFalse);
      expect(adminParseRuleCondition('{"==": [1', const []).ok, isFalse);
      expect(adminParseRuleCondition('[1,2]', const []).ok, isFalse);
      expect(adminParseRuleCondition('{}', const []).ok, isFalse);
      expect(
        adminParseRuleCondition('{"==":[1,1],"!=":[1,2]}', const []).ok,
        isFalse,
      );
    });

    test('rechaza operadores desconocidos', () {
      final r = adminParseRuleCondition(
        '{"or":[{"parecido":[{"var":"sexo"},"f"]}]}',
        adminDefaultRuleFacts,
      );
      expect(r.ok, isFalse);
      expect(r.detalle, 'parecido');
    });

    test('rechaza variables que no son hechos, como el servidor', () {
      final r = adminParseRuleCondition(
        '{"==":[{"var":"diagnostico"},"x"]}',
        adminDefaultRuleFacts,
      );
      expect(r.ok, isFalse);
      expect(r.detalle, 'diagnostico');
      // Las rutas con punto se validan por su primer segmento.
      expect(
        adminParseRuleCondition(
          '{"==":[{"var":"documentosEvaluacion.fotos"},"VALIDADO"]}',
          adminDefaultRuleFacts,
        ).ok,
        isTrue,
      );
      // Usa la lista que envía la API cuando la hay.
      expect(
        adminParseRuleCondition('{"==":[{"var":"sexo"},"f"]}', [
          'edadAnios',
        ]).ok,
        isFalse,
      );
    });

    test('recoge las variables igual que jsonLogic.uses_data', () {
      expect(
        adminJsonLogicVariables({
          'if': [
            {'var': 'edadAnios'},
            {
              'var': ['sexo', 'x'],
            },
            {
              '!': {'var': 'caminaSolo'},
            },
          ],
        }),
        ['edadAnios', 'sexo', 'caminaSolo'],
      );
    });
  });

  group('Reglas de ruta: cuerpos', () {
    final original = {
      'id': 'r1',
      'version': 2,
      'nombre': 'regla_a',
      'prioridad': 10,
      'condicion': {
        '>': [
          {'var': 'edadAnios'},
          5,
        ],
      },
      'rutaSugerida': 'HONDURAS',
      'motivoEs': 'Motivo de prueba',
      'motivoEn': 'Test reason',
      'activa': false,
    };

    test('crear y copiar a otra versión', () {
      final body = adminRuleCreatePayload(
        version: 3,
        nombre: ' regla_b ',
        prioridad: 5,
        condicion: const {
          '==': [1, 1],
        },
        rutaSugerida: 'POR_EVALUAR',
        motivoEs: ' Motivo ',
        motivoEn: 'Reason',
      );
      expect(body, {
        'version': 3,
        'nombre': 'regla_b',
        'prioridad': 5,
        'condicion': {
          '==': [1, 1],
        },
        'rutaSugerida': 'POR_EVALUAR',
        'motivoEs': 'Motivo',
        'motivoEn': 'Reason',
      });
      final copia = adminRuleCopyPayload(original, 4);
      expect(copia['version'], 4);
      expect(copia.containsKey('id'), isFalse);
      expect(copia.containsKey('activa'), isFalse);
    });

    test('editar envía solo lo que cambió y nunca la versión', () {
      final igual = Map<String, dynamic>.from(original)
        ..['condicion'] = {
          '>': [
            {'var': 'edadAnios'},
            5,
          ],
        };
      expect(adminRulePatchPayload(original, igual), isEmpty);
      final cambio = Map<String, dynamic>.from(original)
        ..['prioridad'] = 20
        ..['version'] = 9;
      expect(adminRulePatchPayload(original, cambio), {'prioridad': 20});
    });

    test('siguiente versión libre', () {
      expect(adminNextRuleVersion(const []), 1);
      expect(
        adminNextRuleVersion([
          {'version': 1},
          {'version': 3},
        ]),
        4,
      );
    });

    test('validaciones de nombre, prioridad y motivo', () {
      expect(adminValidateRuleName('regla_1'), isNull);
      expect(adminValidateRuleName('Regla'), isNotNull);
      expect(adminValidateRuleName('r'), isNotNull);
      expect(adminValidateRulePriority('10000'), isNull);
      expect(adminValidateRulePriority('10001'), isNotNull);
      expect(adminValidateRuleMotive('abcd'), isNotNull);
      expect(adminValidateRuleMotive('abcde'), isNull);
    });
  });

  group('Requisitos por ruta: cuerpos', () {
    final original = {
      'id': 'q1',
      'ruta': 'MEXICO',
      'obligatorio': true,
      'orden': 10,
      'cubiertoPorSecciones': ['educacion', 'informacion_medica'],
      'activo': true,
    };

    test('crear con las secciones en el orden del formulario', () {
      final secciones = adminNormalizeSections({
        'educacion',
        'informacion_medica',
      }, adminFormSections);
      expect(
        adminRequirementCreatePayload(
          ruta: 'HONDURAS',
          tipoDocumentoId: 't1',
          obligatorio: false,
          orden: 3,
          secciones: secciones,
        ),
        {
          'ruta': 'HONDURAS',
          'tipoDocumentoId': 't1',
          'obligatorio': false,
          'orden': 3,
          'cubiertoPorSecciones': ['informacion_medica', 'educacion'],
        },
      );
    });

    test('editar: solo lo que cambió; el orden de las secciones no cuenta', () {
      expect(
        adminRequirementPatchPayload(
          original,
          obligatorio: true,
          orden: 10,
          secciones: ['informacion_medica', 'educacion'],
          activo: true,
        ),
        isEmpty,
      );
      expect(
        adminRequirementPatchPayload(
          original,
          obligatorio: false,
          orden: 10,
          secciones: const [],
          activo: false,
        ),
        {'obligatorio': false, 'cubiertoPorSecciones': [], 'activo': false},
      );
    });
  });

  group('Proveedores locales: cuerpos', () {
    final original = {
      'id': 'p1',
      'nombre': 'Clínica de prueba',
      'tipo': 'clinica',
      'departamento': {'codigo': '08', 'nombre': 'Francisco Morazán'},
      'municipio': {'codigo': '0801', 'nombre': 'Distrito Central'},
      'especialidades': ['ortopedia_pediatrica', 'cirugia_plastica'],
      'contacto': {'telefono': '+504 0000-0000'},
      'activo': true,
      'notas': null,
    };

    test('el contacto omite los campos vacíos', () {
      expect(
        adminProviderContact(
          telefono: ' 2222-0000 ',
          correo: ' A@Ejemplo.TEST ',
          direccion: '',
        ),
        {'telefono': '2222-0000', 'correo': 'a@ejemplo.test'},
      );
    });

    test('crear con municipio opcional y notas nulas', () {
      final body = adminProviderCreatePayload(
        nombre: ' Hospital de prueba ',
        tipo: 'hospital_publico',
        departamentoCodigo: '05',
        especialidades: ['neurocirugia', 'neurocirugia'],
        contacto: const {},
        notas: '  ',
      );
      expect(body, {
        'nombre': 'Hospital de prueba',
        'tipo': 'hospital_publico',
        'departamentoCodigo': '05',
        'municipioCodigo': null,
        'especialidades': ['neurocirugia'],
        'contacto': {},
        'notas': null,
      });
    });

    test('editar sin cambios no envía nada', () {
      final nuevo = adminProviderCreatePayload(
        nombre: 'Clínica de prueba',
        tipo: 'clinica',
        departamentoCodigo: '08',
        municipioCodigo: '0801',
        especialidades: ['cirugia_plastica', 'ortopedia_pediatrica'],
        contacto: adminProviderContact(telefono: '+504 0000-0000'),
      );
      expect(adminProviderPatchPayload(original, nuevo, activo: true), isEmpty);
    });

    test('editar: cambio de lugar, contacto y desactivación', () {
      final nuevo = adminProviderCreatePayload(
        nombre: 'Clínica de prueba',
        tipo: 'clinica',
        departamentoCodigo: '05',
        especialidades: ['ortopedia_pediatrica', 'cirugia_plastica'],
        contacto: const {},
        notas: 'Nota ficticia',
      );
      expect(adminProviderPatchPayload(original, nuevo, activo: false), {
        'departamentoCodigo': '05',
        'municipioCodigo': null,
        'contacto': {},
        'notas': 'Nota ficticia',
        'activo': false,
      });
    });

    test('validaciones de los campos del proveedor', () {
      expect(adminValidateProviderName('A'), isNotNull);
      expect(adminValidateProviderName('AB'), isNull);
      expect(adminValidateProviderEmail(''), isNull);
      expect(adminValidateProviderEmail('no-es-correo'), isNotNull);
      expect(adminValidateProviderPhone('123'), isNotNull);
      expect(adminValidateProviderPhone(''), isNull);
      expect(adminValidateProviderAddress('x'), isNotNull);
    });
  });

  test('errores del backend con mensaje claro y detalle técnico', () {
    final conocido = adminErrorMessage(
      const ApiException('La versión 1 ya se usó', 409, 'REGLAS_VERSION_USADA'),
    );
    expect(conocido.mensaje, adminErrorMessages['REGLAS_VERSION_USADA']);
    expect(conocido.detalle, 'La versión 1 ya se usó (REGLAS_VERSION_USADA)');
    final otro = adminErrorMessage(
      const ApiException('Algo pasó', 409, 'OTRO_CODIGO'),
    );
    expect(otro.mensaje, 'Algo pasó');
    expect(otro.detalle, '(OTRO_CODIGO)');
    expect(
      adminErrorMessage(StateError('x')).mensaje,
      'No se pudo completar la acción.',
    );
  });

  test('los textos fijos de estas pantallas tienen su inglés', () {
    final textos = <String>[
      for (final spec in adminConfigSpecs.values) ...[
        spec.etiqueta,
        spec.ayuda,
      ],
      ...adminCodeLabels.values,
      ...adminRouteLabels.values,
      ...adminProviderTypes.values,
      ...adminErrorMessages.values,
      'Sí',
      'No',
      'Ninguno',
      'Sin valor cargado',
    ];
    final faltan = textos
        .where((t) => !adminConfiguracionEnglish.containsKey(t))
        .toList();
    expect(faltan, isEmpty);
    addTearDown(() => ContigoLanguage.current.value = 'es');
    ContigoLanguage.current.value = 'en';
    expect(ContigoLanguage.translate('Reglas de ruta'), 'Route rules');
    expect(
      adminConfigPreview(adminConfigSpecs['consentimientos.requieren_firma']!, [
        'telesalud',
      ], tr: ContigoLanguage.translate),
      'Telehealth',
    );
  });
}
