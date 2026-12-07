import 'dart:convert';

/// Tipos de valor que se editan en `PATCH /admin/configuracion/:clave`.
enum AdminConfigKind { texto, numero, booleano, lista, json }

/// Consentimientos (`TIPOS_CONSENTIMIENTO` del backend).
const adminConsentTypes = <String>[
  'divulgacion_informacion_medica',
  'marketing',
  'telesalud',
  'condiciones_atencion',
];

/// Estados de la solicitud (`LISTA_ESTADOS_SOLICITUD` del backend).
const adminRequestStates = <String>[
  'BORRADOR',
  'CAPTURA',
  'EN_REVISION',
  'INFO_ADICIONAL',
  'EN_EVALUACION',
  'PAQUETE_EXTERIOR',
  'COMPLETA',
  'ENVIADA',
  'ACEPTADA',
  'DENEGADA',
  'DERIVADA_HN',
  'ATENDIDA_HN',
];

/// Las 8 secciones del formulario (`CODIGOS_SECCIONES`), en el orden del backend.
const adminFormSections = <String>[
  'informacion_medica',
  'embarazo_nacimiento',
  'antecedentes_medicos',
  'medicamentos_alergias',
  'crecimiento_movilidad',
  'educacion',
  'profesional_salud',
  'consentimientos',
];

/// Las 6 secciones que se guardan como JSON (`CODIGOS_SECCIONES_JSON`).
const adminJsonSections = <String>[
  'informacion_medica',
  'embarazo_nacimiento',
  'antecedentes_medicos',
  'medicamentos_alergias',
  'crecimiento_movilidad',
  'educacion',
];

/// Categorías de tipo de documento (`tipos_documento.categoria`).
const adminDocumentCategories = <String>[
  'medico',
  'formulario',
  'consentimiento_firmado',
  'identidad',
  'financiero',
  'otro',
];

/// Etiquetas en español de los códigos que se muestran en administración.
const adminCodeLabels = <String, String>{
  'divulgacion_informacion_medica': 'Divulgación de información médica',
  'marketing': 'Uso de imágenes para marketing',
  'telesalud': 'Telesalud',
  'condiciones_atencion': 'Condiciones de atención',
  'BORRADOR': 'Borrador',
  'CAPTURA': 'Captura',
  'EN_REVISION': 'En revisión',
  'INFO_ADICIONAL': 'Información adicional',
  'EN_EVALUACION': 'En evaluación',
  'PAQUETE_EXTERIOR': 'Paquete al exterior',
  'COMPLETA': 'Completa',
  'ENVIADA': 'Enviada',
  'ACEPTADA': 'Aceptada',
  'DENEGADA': 'Denegada',
  'DERIVADA_HN': 'Derivada en Honduras',
  'ATENDIDA_HN': 'Atendida en Honduras',
  'informacion_medica': 'Información médica',
  'embarazo_nacimiento': 'Embarazo y nacimiento',
  'antecedentes_medicos': 'Antecedentes médicos',
  'medicamentos_alergias': 'Medicamentos y alergias',
  'crecimiento_movilidad': 'Crecimiento y movilidad',
  'educacion': 'Educación',
  'profesional_salud': 'Profesional de salud',
  'consentimientos': 'Consentimientos',
  'medico': 'Médico',
  'formulario': 'Formulario',
  'consentimiento_firmado': 'Consentimiento firmado',
  'identidad': 'Identidad',
  'financiero': 'Financiero',
  'otro': 'Otro',
};

/// Etiqueta en español de un código; si no se conoce, el mismo código.
String adminCodeLabel(String code) => adminCodeLabels[code] ?? code;

/// Cómo se edita una clave de configuración.
class AdminConfigSpec {
  final String clave;
  final AdminConfigKind kind;
  final String etiqueta;
  final String ayuda;
  final List<String>? opciones;
  final double? minimo;
  final double? maximo;
  const AdminConfigSpec({
    required this.clave,
    required this.kind,
    required this.etiqueta,
    required this.ayuda,
    this.opciones,
    this.minimo,
    this.maximo,
  });
}

/// Claves conocidas del backend (`configuracion.claves.js`), cada una con su tipo.
const adminConfigSpecs = <String, AdminConfigSpec>{
  'contactos.oficiales': AdminConfigSpec(
    clave: 'contactos.oficiales',
    kind: AdminConfigKind.json,
    etiqueta: 'Contactos oficiales',
    ayuda:
        'Organización, teléfono, correo y horario que ve la familia en Ayuda. El horario y la dirección van en español e inglés.',
  ),
  'ayuda.articulos': AdminConfigSpec(
    clave: 'ayuda.articulos',
    kind: AdminConfigKind.json,
    etiqueta: 'Artículos de ayuda',
    ayuda:
        'Artículos en español (es) y en inglés (en), con los mismos códigos en los dos idiomas.',
  ),
  'solicitudes.permitir_multiples_abiertas': AdminConfigSpec(
    clave: 'solicitudes.permitir_multiples_abiertas',
    kind: AdminConfigKind.booleano,
    etiqueta: 'Permitir varias solicitudes abiertas por niño',
    ayuda: 'Si está apagado, cada niño tiene una sola solicitud abierta.',
  ),
  'consentimientos.requieren_firma': AdminConfigSpec(
    clave: 'consentimientos.requieren_firma',
    kind: AdminConfigKind.lista,
    etiqueta: 'Consentimientos que requieren firma',
    ayuda:
        'Los consentimientos marcados quedan con firma pendiente hasta que se sube la hoja firmada.',
    opciones: adminConsentTypes,
  ),
  'ocr.umbral_confianza': AdminConfigSpec(
    clave: 'ocr.umbral_confianza',
    kind: AdminConfigKind.numero,
    etiqueta: 'Umbral de confianza del OCR',
    ayuda:
        'De 0 a 1. Los campos con menor confianza se marcan como dudosos para revisión.',
    minimo: 0,
    maximo: 1,
  ),
  'paquete.bloquear_firmas_pendientes': AdminConfigSpec(
    clave: 'paquete.bloquear_firmas_pendientes',
    kind: AdminConfigKind.booleano,
    etiqueta: 'Bloquear el paquete con firmas pendientes',
    ayuda:
        'Si está encendido, no se genera el paquete final mientras falten firmas.',
  ),
  'paquete.consentimiento_secciones': AdminConfigSpec(
    clave: 'paquete.consentimiento_secciones',
    kind: AdminConfigKind.json,
    etiqueta: 'Consentimiento que exige cada sección',
    ayuda:
        'Objeto sección → consentimiento. Sin ese consentimiento aceptado, la sección queda en blanco en el paquete.',
  ),
  'paquete.consentimiento_anexos': AdminConfigSpec(
    clave: 'paquete.consentimiento_anexos',
    kind: AdminConfigKind.json,
    etiqueta: 'Consentimiento que exige cada categoría de documento',
    ayuda:
        'Objeto categoría → consentimiento. Sin ese consentimiento aceptado, el documento no se anexa al paquete.',
  ),
  'auth.exigir_correo_verificado': AdminConfigSpec(
    clave: 'auth.exigir_correo_verificado',
    kind: AdminConfigKind.booleano,
    etiqueta: 'Exigir correo verificado para iniciar sesión',
    ayuda: 'Si está encendido, nadie entra sin verificar su correo.',
  ),
  'asignaciones.varios_voluntarios': AdminConfigSpec(
    clave: 'asignaciones.varios_voluntarios',
    kind: AdminConfigKind.booleano,
    etiqueta: 'Varios voluntarios en un mismo caso',
    ayuda:
        'Permite asignar a la vez más de un voluntario a un caso, por ejemplo en una jornada.',
  ),
  'tablero.estados_ocultos': AdminConfigSpec(
    clave: 'tablero.estados_ocultos',
    kind: AdminConfigKind.lista,
    etiqueta: 'Estados ocultos en el tablero del coordinador',
    ayuda:
        'El tablero no muestra estos estados si no se filtra por estado. No se pueden ocultar todos.',
    opciones: adminRequestStates,
  ),
};

/// Tipo de una clave que la app todavía no conoce, a partir de su valor actual.
AdminConfigKind adminInferConfigKind(dynamic valor) {
  if (valor is bool) return AdminConfigKind.booleano;
  if (valor is num) return AdminConfigKind.numero;
  if (valor is String) return AdminConfigKind.texto;
  if (valor is List && valor.every((v) => v is String)) {
    return AdminConfigKind.lista;
  }
  return AdminConfigKind.json;
}

/// Especificación de una clave: la conocida o una deducida del valor.
AdminConfigSpec adminConfigSpecFor(String clave, dynamic valor) =>
    adminConfigSpecs[clave] ??
    AdminConfigSpec(
      clave: clave,
      kind: adminInferConfigKind(valor),
      etiqueta: clave,
      ayuda: '',
    );

/// Texto editable de un valor (para los tipos que se editan como texto).
String adminConfigToText(AdminConfigSpec spec, dynamic valor) {
  switch (spec.kind) {
    case AdminConfigKind.booleano:
      return valor == true ? 'true' : 'false';
    case AdminConfigKind.numero:
    case AdminConfigKind.texto:
      return valor == null ? '' : '$valor';
    case AdminConfigKind.lista:
      return valor is List ? valor.map((v) => '$v').join('\n') : '';
    case AdminConfigKind.json:
      return const JsonEncoder.withIndent(
        '  ',
      ).convert(valor ?? <String, dynamic>{});
  }
}

/// Resultado de convertir y validar un valor antes de enviarlo.
class AdminConfigResult {
  final dynamic valor;
  final String? error;
  final String? detalle;
  const AdminConfigResult.ok(this.valor) : error = null, detalle = null;
  const AdminConfigResult.error(this.error, [this.detalle]) : valor = null;
  bool get ok => error == null;
}

/// Convierte la entrada del formulario al valor que espera el backend y lo valida
/// con las mismas reglas del esquema de la clave. `entrada` es `bool` para los
/// booleanos, `List<String>` para las listas con opciones y `String` en el resto.
AdminConfigResult adminParseConfigValue(AdminConfigSpec spec, dynamic entrada) {
  switch (spec.kind) {
    case AdminConfigKind.booleano:
      if (entrada is bool) return AdminConfigResult.ok(entrada);
      final texto = '$entrada'.trim().toLowerCase();
      if (texto == 'true') return const AdminConfigResult.ok(true);
      if (texto == 'false') return const AdminConfigResult.ok(false);
      return const AdminConfigResult.error('Elige sí o no');
    case AdminConfigKind.numero:
      final texto = '${entrada ?? ''}'.trim().replaceAll(',', '.');
      final numero = num.tryParse(texto);
      if (texto.isEmpty || numero == null || !numero.isFinite) {
        return const AdminConfigResult.error('Escribe un número válido');
      }
      if ((spec.minimo != null && numero < spec.minimo!) ||
          (spec.maximo != null && numero > spec.maximo!)) {
        return AdminConfigResult.error(
          'El número está fuera del rango permitido',
          '${_numero(spec.minimo)} – ${_numero(spec.maximo)}',
        );
      }
      return AdminConfigResult.ok(numero);
    case AdminConfigKind.texto:
      final texto = '${entrada ?? ''}'.trim();
      if (texto.isEmpty) {
        return const AdminConfigResult.error('El valor no puede quedar vacío');
      }
      return AdminConfigResult.ok(texto);
    case AdminConfigKind.lista:
      return _parseLista(spec, entrada);
    case AdminConfigKind.json:
      final texto = '${entrada ?? ''}'.trim();
      dynamic valor;
      try {
        valor = jsonDecode(texto);
      } on FormatException {
        return const AdminConfigResult.error('El JSON no es válido');
      }
      final problema = _validarJsonDeClave(spec.clave, valor);
      return problema ?? AdminConfigResult.ok(valor);
  }
}

String _numero(double? n) {
  if (n == null) return '…';
  return n == n.roundToDouble() ? n.toInt().toString() : n.toString();
}

AdminConfigResult _parseLista(AdminConfigSpec spec, dynamic entrada) {
  final List<String> valores;
  if (entrada is List) {
    valores = entrada
        .map((v) => '$v'.trim())
        .where((v) => v.isNotEmpty)
        .toList();
  } else {
    valores = '${entrada ?? ''}'
        .split('\n')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toList();
  }
  final repetidos = <String>{};
  final vistos = <String>{};
  for (final v in valores) {
    if (!vistos.add(v)) repetidos.add(v);
  }
  if (repetidos.isNotEmpty) {
    return AdminConfigResult.error('No repitas valores', repetidos.join(', '));
  }
  final opciones = spec.opciones;
  if (opciones != null) {
    final ajenos = valores.where((v) => !opciones.contains(v)).toList();
    if (ajenos.isNotEmpty) {
      return AdminConfigResult.error(
        'Valores no permitidos',
        ajenos.join(', '),
      );
    }
    // En el orden de las opciones, para que el cambio se lea igual que la lista.
    valores.sort((a, b) => opciones.indexOf(a).compareTo(opciones.indexOf(b)));
  }
  if (spec.clave == 'tablero.estados_ocultos' &&
      valores.length >= adminRequestStates.length) {
    return const AdminConfigResult.error(
      'No puedes ocultar todos los estados del tablero',
    );
  }
  return AdminConfigResult.ok(valores);
}

AdminConfigResult? _validarJsonDeClave(String clave, dynamic valor) {
  switch (clave) {
    case 'contactos.oficiales':
      return _validarContactos(valor);
    case 'ayuda.articulos':
      return _validarArticulos(valor);
    case 'paquete.consentimiento_secciones':
      return _validarMapaConsentimientos(valor, adminJsonSections);
    case 'paquete.consentimiento_anexos':
      return _validarMapaConsentimientos(valor, adminDocumentCategories);
    default:
      return null;
  }
}

final _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _codigoArticulo = RegExp(r'^[a-z][a-z0-9_]{1,59}$');

bool _texto(dynamic v, int max) =>
    v is String && v.trim().isNotEmpty && v.trim().length <= max;

AdminConfigResult? _clavesAjenas(Map valor, Set<String> permitidas) {
  final ajenas = valor.keys
      .map((k) => '$k')
      .where((k) => !permitidas.contains(k));
  if (ajenas.isEmpty) return null;
  return AdminConfigResult.error('Campos no permitidos', ajenas.join(', '));
}

AdminConfigResult? _bilingue(Map valor, String campo, int max) {
  final v = valor[campo];
  if (v is! Map ||
      v.length != 2 ||
      !_texto(v['es'], max) ||
      !_texto(v['en'], max)) {
    return AdminConfigResult.error(
      'Escribe el texto en español (es) y en inglés (en)',
      campo,
    );
  }
  return null;
}

AdminConfigResult? _validarContactos(dynamic valor) {
  if (valor is! Map) {
    return const AdminConfigResult.error('El valor debe ser un objeto JSON');
  }
  final ajenas = _clavesAjenas(valor, {
    'dePrueba',
    'organizacion',
    'telefono',
    'whatsapp',
    'correo',
    'horario',
    'direccion',
  });
  if (ajenas != null) return ajenas;
  final faltan = [
    if (!_texto(valor['organizacion'], 200)) 'organizacion',
    if (!_texto(valor['telefono'], 30)) 'telefono',
    if (valor.containsKey('whatsapp') && !_texto(valor['whatsapp'], 30))
      'whatsapp',
  ];
  if (faltan.isNotEmpty) {
    return AdminConfigResult.error(
      'Faltan campos o son demasiado largos',
      faltan.join(', '),
    );
  }
  final correo = valor['correo'];
  if (correo is! String || !_correo.hasMatch(correo.trim())) {
    return const AdminConfigResult.error('Escribe un correo válido', 'correo');
  }
  if (valor.containsKey('dePrueba') && valor['dePrueba'] is! bool) {
    return const AdminConfigResult.error(
      'dePrueba debe ser true o false',
      'dePrueba',
    );
  }
  final horario = _bilingue(valor, 'horario', 300);
  if (horario != null) return horario;
  if (valor.containsKey('direccion')) return _bilingue(valor, 'direccion', 500);
  return null;
}

AdminConfigResult? _validarArticulos(dynamic valor) {
  if (valor is! Map) {
    return const AdminConfigResult.error('El valor debe ser un objeto JSON');
  }
  final ajenas = _clavesAjenas(valor, {'es', 'en'});
  if (ajenas != null) return ajenas;
  final codigos = <String, List<String>>{};
  for (final idioma in ['es', 'en']) {
    final lista = valor[idioma];
    if (lista is! List || lista.length > 50) {
      return AdminConfigResult.error(
        'Cada idioma lleva una lista de hasta 50 artículos',
        idioma,
      );
    }
    final vistos = <String>[];
    for (final articulo in lista) {
      if (articulo is! Map ||
          articulo.length != 3 ||
          articulo['codigo'] is! String ||
          !_codigoArticulo.hasMatch(articulo['codigo']) ||
          !_texto(articulo['titulo'], 200) ||
          !_texto(articulo['cuerpo'], 20000)) {
        return AdminConfigResult.error(
          'Cada artículo lleva codigo, titulo y cuerpo',
          idioma,
        );
      }
      if (vistos.contains(articulo['codigo'])) {
        return AdminConfigResult.error(
          'Código de artículo repetido',
          '$idioma: ${articulo['codigo']}',
        );
      }
      vistos.add(articulo['codigo']);
    }
    codigos[idioma] = vistos..sort();
  }
  if (codigos['es']!.join(',') != codigos['en']!.join(',')) {
    return const AdminConfigResult.error(
      'Los dos idiomas deben tener los mismos códigos de artículo',
    );
  }
  return null;
}

AdminConfigResult? _validarMapaConsentimientos(
  dynamic valor,
  List<String> claves,
) {
  if (valor is! Map) {
    return const AdminConfigResult.error('El valor debe ser un objeto JSON');
  }
  final ajenas = _clavesAjenas(valor, claves.toSet());
  if (ajenas != null) return ajenas;
  final invalidos = valor.entries
      .where((e) => !adminConsentTypes.contains(e.value))
      .map((e) => '${e.key}: ${e.value}');
  if (invalidos.isNotEmpty) {
    return AdminConfigResult.error(
      'Consentimiento no reconocido',
      invalidos.join(', '),
    );
  }
  return null;
}

String _mismo(String texto) => texto;

/// Resumen corto de un valor para la lista de claves. `tr` traduce los textos fijos
/// y las etiquetas de los códigos.
String adminConfigPreview(
  AdminConfigSpec spec,
  dynamic valor, {
  String Function(String) tr = _mismo,
}) {
  if (valor == null) return tr('Sin valor cargado');
  switch (spec.kind) {
    case AdminConfigKind.booleano:
      return tr(valor == true ? 'Sí' : 'No');
    case AdminConfigKind.numero:
    case AdminConfigKind.texto:
      return '$valor';
    case AdminConfigKind.lista:
      if (valor is! List || valor.isEmpty) return tr('Ninguno');
      return valor.map((v) => tr(adminCodeLabel('$v'))).join(', ');
    case AdminConfigKind.json:
      final resumen = _resumenJson(spec.clave, valor, tr);
      if (resumen != null) return resumen;
      final texto = jsonEncode(valor);
      return texto.length > 90 ? '${texto.substring(0, 90)}…' : texto;
  }
}

/// Resumen legible de las claves JSON que ve la familia, en lugar del JSON crudo.
String? _resumenJson(String clave, dynamic valor, String Function(String) tr) {
  if (valor is! Map) return null;
  switch (clave) {
    case 'ayuda.articulos':
      String cuenta(String idioma, String nombre) {
        final lista = valor[idioma];
        final n = lista is List ? lista.length : 0;
        return '$n ${tr(n == 1 ? 'artículo en $nombre' : 'artículos en $nombre')}';
      }
      return '${cuenta('es', 'español')}, ${cuenta('en', 'inglés')}';
    case 'contactos.oficiales':
      final partes = [valor['organizacion'], valor['telefono'], valor['correo']]
          .where((v) => v != null && '$v'.trim().isNotEmpty)
          .map((v) => '$v')
          .toList();
      return partes.isEmpty ? tr('Sin contactos') : partes.join(' · ');
  }
  // Mapas de código a código (p. ej., sección → consentimiento): etiqueta: etiqueta.
  if (valor.isNotEmpty && valor.values.every((v) => v is String)) {
    final texto = valor.entries
        .map((e) =>
            '${tr(adminCodeLabel('${e.key}'))}: ${tr(adminCodeLabel('${e.value}'))}')
        .join('; ');
    return texto.length > 120 ? '${texto.substring(0, 120)}…' : texto;
  }
  return null;
}
