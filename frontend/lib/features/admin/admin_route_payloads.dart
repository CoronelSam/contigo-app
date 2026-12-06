import 'dart:convert';

import '../../core/api/api_client.dart';

// Armado y validación de los cuerpos que se envían a /admin/requisitos-ruta,
// /admin/proveedores-locales y /admin/reglas-ruta, con las mismas reglas de los
// esquemas Zod del backend (admin.schemas.js y ruta.schemas.js).

/// Rutas o etapas de un requisito (`LISTA_RUTAS_REQUISITO`).
const adminRequirementRoutes = <String>[
  'EVALUACION',
  'HONDURAS',
  'MEXICO',
  'INTERNACIONAL',
];

/// Rutas que puede sugerir una regla (`LISTA_RUTAS_SUGERIDAS`).
const adminSuggestedRoutes = <String>[
  'HONDURAS',
  'MEXICO',
  'INTERNACIONAL',
  'POR_EVALUAR',
];

/// Etiquetas en español de rutas y etapas.
const adminRouteLabels = <String, String>{
  'EVALUACION': 'Evaluación',
  'HONDURAS': 'Honduras',
  'MEXICO': 'Hospital Shriners México',
  'INTERNACIONAL': 'Programa internacional (Tampa)',
  'POR_EVALUAR': 'Por evaluar',
};

/// Tipos de proveedor local (`TIPOS_PROVEEDOR`).
const adminProviderTypes = <String, String>{
  'hospital_publico': 'Hospital público',
  'hospital_privado': 'Hospital privado',
  'clinica': 'Clínica',
  'jornada_medica': 'Jornada médica',
};

/// Hechos que pueden usar las reglas cuando la API todavía no los envió.
const adminDefaultRuleFacts = <String>[
  'edadAnios',
  'edadMeses',
  'sexo',
  'departamento',
  'municipio',
  'tiposAtencion',
  'condiciones',
  'cirugiasPrevias',
  'ayudasTecnicas',
  'caminaSolo',
  'especialidadesRequeridas',
  'proveedoresLocalesEnDepartamento',
  'proveedoresLocalesEnPais',
  'documentosEvaluacion',
  'tieneCertificacionMedica',
];

/// Operaciones de json-logic-js 2.x que el servidor sabe evaluar (sin `log`).
const adminJsonLogicOperators = <String>{
  '==', '===', '!=', '!==', '>', '>=', '<', '<=', '!!', '!', '%', 'in', //
  'cat', 'substr', '+', '*', '-', '/', 'min', 'max', 'merge', 'var',
  'missing', 'missing_some', 'if', '?:', 'and', 'or', 'filter', 'map',
  'reduce', 'all', 'none', 'some',
};

// --- Utilidades

/// Igualdad de valores JSON sin importar el orden de las llaves.
bool adminSameJson(dynamic a, dynamic b) => _canonico(a) == _canonico(b);

String _canonico(dynamic v) => jsonEncode(_ordenar(v));

dynamic _ordenar(dynamic v) {
  if (v is Map) {
    final llaves = v.keys.map((k) => '$k').toList()..sort();
    return {for (final k in llaves) k: _ordenar(v[k])};
  }
  if (v is List) return v.map(_ordenar).toList();
  return v;
}

bool _mismoConjunto(Iterable a, Iterable b) {
  final x = a.map((e) => '$e').toSet();
  final y = b.map((e) => '$e').toSet();
  return x.length == y.length && x.containsAll(y);
}

String? _textoOpcional(String? v) {
  final t = v?.trim() ?? '';
  return t.isEmpty ? null : t;
}

/// Entero dentro de un rango o `null` si no es válido.
int? adminParseInt(String input, int min, int max) {
  final n = int.tryParse(input.trim());
  return n == null || n < min || n > max ? null : n;
}

// --- Requisitos por ruta

/// Secciones sin repetir y en el orden del formulario.
List<String> adminNormalizeSections(
  Iterable<String> secciones,
  List<String> orden,
) {
  final elegidas = secciones.toSet();
  return orden.where(elegidas.contains).toList();
}

/// `POST /admin/requisitos-ruta`.
Map<String, dynamic> adminRequirementCreatePayload({
  required String ruta,
  required String tipoDocumentoId,
  required bool obligatorio,
  required int orden,
  required List<String> secciones,
}) => {
  'ruta': ruta,
  'tipoDocumentoId': tipoDocumentoId,
  'obligatorio': obligatorio,
  'orden': orden,
  'cubiertoPorSecciones': secciones,
};

/// `PATCH /admin/requisitos-ruta/:id`: solo lo que cambió (la ruta y el tipo no cambian).
/// Vacío si no hay cambios.
Map<String, dynamic> adminRequirementPatchPayload(
  Map<String, dynamic> original, {
  required bool obligatorio,
  required int orden,
  required List<String> secciones,
  required bool activo,
}) {
  final antes = original['cubiertoPorSecciones'];
  return {
    if (original['obligatorio'] != obligatorio) 'obligatorio': obligatorio,
    if (original['orden'] != orden) 'orden': orden,
    if (!_mismoConjunto(antes is List ? antes : const [], secciones))
      'cubiertoPorSecciones': secciones,
    if ((original['activo'] != false) != activo) 'activo': activo,
  };
}

// --- Proveedores locales

final _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? adminValidateProviderName(String? v) {
  final t = v?.trim() ?? '';
  return t.length < 2 || t.length > 200
      ? 'Escribe de 2 a 200 caracteres'
      : null;
}

String? adminValidateProviderPhone(String? v) {
  final t = v?.trim() ?? '';
  return t.isNotEmpty && (t.length < 4 || t.length > 30)
      ? 'Escribe de 4 a 30 caracteres'
      : null;
}

String? adminValidateProviderEmail(String? v) {
  final t = v?.trim() ?? '';
  return t.isNotEmpty && (t.length > 254 || !_correo.hasMatch(t))
      ? 'Escribe un correo válido'
      : null;
}

String? adminValidateProviderAddress(String? v) {
  final t = v?.trim() ?? '';
  return t.isNotEmpty && (t.length < 2 || t.length > 500)
      ? 'Escribe de 2 a 500 caracteres'
      : null;
}

String? adminValidateProviderNotes(String? v) =>
    (v?.trim().length ?? 0) > 2000 ? 'Máximo 2000 caracteres' : null;

/// Contacto con solo los campos escritos (el backend no acepta textos vacíos).
Map<String, dynamic> adminProviderContact({
  String? telefono,
  String? correo,
  String? direccion,
}) => {
  if (_textoOpcional(telefono) != null) 'telefono': telefono!.trim(),
  if (_textoOpcional(correo) != null) 'correo': correo!.trim().toLowerCase(),
  if (_textoOpcional(direccion) != null) 'direccion': direccion!.trim(),
};

/// `POST /admin/proveedores-locales`.
Map<String, dynamic> adminProviderCreatePayload({
  required String nombre,
  required String tipo,
  required String departamentoCodigo,
  String? municipioCodigo,
  required List<String> especialidades,
  required Map<String, dynamic> contacto,
  String? notas,
}) => {
  'nombre': nombre.trim(),
  'tipo': tipo,
  'departamentoCodigo': departamentoCodigo,
  'municipioCodigo': municipioCodigo,
  'especialidades': especialidades.toSet().toList(),
  'contacto': contacto,
  'notas': _textoOpcional(notas),
};

/// `PATCH /admin/proveedores-locales/:id`: compara el proveedor como lo devuelve la API
/// (`departamento: {codigo}`, `municipio: {codigo} | null`) con el cuerpo nuevo y deja
/// solo lo que cambió. Vacío si no hay cambios.
Map<String, dynamic> adminProviderPatchPayload(
  Map<String, dynamic> original,
  Map<String, dynamic> nuevo, {
  required bool activo,
}) {
  String? codigoDe(dynamic lugar) =>
      lugar is Map ? lugar['codigo']?.toString() : null;
  final antesEspecialidades = original['especialidades'];
  final antesContacto = original['contacto'];
  final notasAntes = _textoOpcional(original['notas']?.toString());
  return {
    if (original['nombre'] != nuevo['nombre']) 'nombre': nuevo['nombre'],
    if (original['tipo'] != nuevo['tipo']) 'tipo': nuevo['tipo'],
    if (codigoDe(original['departamento']) != nuevo['departamentoCodigo'])
      'departamentoCodigo': nuevo['departamentoCodigo'],
    if (codigoDe(original['municipio']) != nuevo['municipioCodigo'])
      'municipioCodigo': nuevo['municipioCodigo'],
    if (!_mismoConjunto(
      antesEspecialidades is List ? antesEspecialidades : const [],
      nuevo['especialidades'] as List,
    ))
      'especialidades': nuevo['especialidades'],
    if (!adminSameJson(
      antesContacto is Map ? antesContacto : const {},
      nuevo['contacto'],
    ))
      'contacto': nuevo['contacto'],
    if (notasAntes != nuevo['notas']) 'notas': nuevo['notas'],
    if ((original['activo'] != false) != activo) 'activo': activo,
  };
}

// --- Reglas de ruta

final _nombreRegla = RegExp(r'^[a-z][a-z0-9_]{1,99}$');

String? adminValidateRuleName(String? v) => _nombreRegla.hasMatch(v ?? '')
    ? null
    : 'Usa minúsculas, números y guiones bajos (empieza con letra)';

String? adminValidateRulePriority(String? v) =>
    adminParseInt(v ?? '', 0, 10000) == null
    ? 'Escribe un número entero de 0 a 10000'
    : null;

String? adminValidateRuleMotive(String? v) {
  final t = v?.trim() ?? '';
  return t.length < 5 || t.length > 1000
      ? 'Escribe de 5 a 1000 caracteres'
      : null;
}

/// Resultado de validar la condición JSON Logic de una regla.
class AdminConditionResult {
  final Map<String, dynamic>? condicion;
  final String? error;
  final String? detalle;
  const AdminConditionResult.ok(this.condicion) : error = null, detalle = null;
  const AdminConditionResult.error(this.error, [this.detalle])
    : condicion = null;
  bool get ok => error == null;
}

/// ¿Es una operación JSON Logic? (un objeto con una sola llave, como en json-logic-js).
bool _esLogica(dynamic v) => v is Map && v.length == 1;

/// Argumentos de `var` en la condición, igual que `jsonLogic.uses_data`.
List<dynamic> adminJsonLogicVariables(dynamic logica) {
  final variables = <dynamic>[];
  void recorrer(dynamic nodo) {
    if (!_esLogica(nodo)) return;
    final op = '${(nodo as Map).keys.first}';
    final valor = nodo.values.first;
    final valores = valor is List ? valor : [valor];
    if (op == 'var') {
      variables.add(valores.isEmpty ? null : valores.first);
    } else {
      valores.forEach(recorrer);
    }
  }

  recorrer(logica);
  return variables;
}

Set<String> _operadoresDesconocidos(dynamic nodo) {
  final desconocidos = <String>{};
  void recorrer(dynamic n) {
    if (n is List) {
      n.forEach(recorrer);
      return;
    }
    // Un objeto con varias llaves es un dato literal: json-logic-js no lo evalúa.
    if (!_esLogica(n)) return;
    final op = '${(n as Map).keys.first}';
    if (!adminJsonLogicOperators.contains(op)) desconocidos.add(op);
    if (op != 'var') recorrer(n.values.first);
  }

  recorrer(nodo);
  return desconocidos;
}

/// Valida la condición antes de enviarla: JSON válido, un objeto con un solo operador
/// conocido y solo variables de la lista de hechos (`hechosDisponibles`).
AdminConditionResult adminParseRuleCondition(
  String input,
  List<String> hechos,
) {
  final texto = input.trim();
  if (texto.isEmpty) {
    return const AdminConditionResult.error('Escribe la condición');
  }
  dynamic valor;
  try {
    valor = jsonDecode(texto);
  } on FormatException {
    return const AdminConditionResult.error('La condición no es JSON válido');
  }
  if (valor is! Map) {
    return const AdminConditionResult.error(
      'La condición debe ser un objeto JSON con un operador',
    );
  }
  if (valor.length != 1) {
    return const AdminConditionResult.error(
      'La condición debe tener exactamente un operador en el primer nivel',
    );
  }
  final desconocidos = _operadoresDesconocidos(valor);
  if (desconocidos.isNotEmpty) {
    return AdminConditionResult.error(
      'Operador no reconocido',
      desconocidos.join(', '),
    );
  }
  final permitidos = (hechos.isEmpty ? adminDefaultRuleFacts : hechos).toSet();
  final ajenas = <String>[];
  for (final v in adminJsonLogicVariables(valor)) {
    final nombre = v is String || v is num ? '$v' : jsonEncode(v);
    final mostrado = nombre.isEmpty ? '""' : nombre;
    if (!permitidos.contains(nombre.split('.').first) &&
        !ajenas.contains(mostrado)) {
      ajenas.add(mostrado);
    }
  }
  if (ajenas.isNotEmpty) {
    return AdminConditionResult.error(
      'Variables que no son hechos disponibles',
      ajenas.join(', '),
    );
  }
  return AdminConditionResult.ok(Map<String, dynamic>.from(valor));
}

/// Condición con formato legible para el editor.
String adminPrettyCondition(dynamic condicion) => const JsonEncoder.withIndent(
  '  ',
).convert(condicion ?? <String, dynamic>{});

/// `POST /admin/reglas-ruta`.
Map<String, dynamic> adminRuleCreatePayload({
  required int version,
  required String nombre,
  required int prioridad,
  required Map<String, dynamic> condicion,
  required String rutaSugerida,
  required String motivoEs,
  required String motivoEn,
}) => {
  'version': version,
  'nombre': nombre.trim(),
  'prioridad': prioridad,
  'condicion': condicion,
  'rutaSugerida': rutaSugerida,
  'motivoEs': motivoEs.trim(),
  'motivoEn': motivoEn.trim(),
};

/// Cuerpo para copiar una regla existente en otra versión.
Map<String, dynamic> adminRuleCopyPayload(
  Map<String, dynamic> regla,
  int version,
) => adminRuleCreatePayload(
  version: version,
  nombre: '${regla['nombre']}',
  prioridad: (regla['prioridad'] as num).toInt(),
  condicion: Map<String, dynamic>.from(regla['condicion'] as Map),
  rutaSugerida: '${regla['rutaSugerida']}',
  motivoEs: '${regla['motivoEs']}',
  motivoEn: '${regla['motivoEn']}',
);

/// `PATCH /admin/reglas-ruta/:id`: lo que cambió respecto a la regla original (la
/// versión no cambia). Vacío si no hay cambios.
Map<String, dynamic> adminRulePatchPayload(
  Map<String, dynamic> original,
  Map<String, dynamic> nueva,
) {
  const campos = [
    'nombre',
    'prioridad',
    'condicion',
    'rutaSugerida',
    'motivoEs',
    'motivoEn',
  ];
  return {
    for (final campo in campos)
      if (!adminSameJson(original[campo], nueva[campo])) campo: nueva[campo],
  };
}

/// Siguiente número de versión libre a partir del resumen de `GET /admin/reglas-ruta`.
int adminNextRuleVersion(List<dynamic> versiones) {
  var mayor = 0;
  for (final v in versiones) {
    final n = v is Map ? v['version'] : null;
    if (n is num && n > mayor) mayor = n.toInt();
  }
  return mayor + 1;
}

// --- Errores del backend

/// Mensajes claros para los códigos de error de estas pantallas.
const adminErrorMessages = <String, String>{
  'VALIDACION': 'El servidor rechazó los datos.',
  'SIN_PERMISO': 'Tu cuenta no tiene permiso para esta acción.',
  'NO_AUTENTICADO': 'Tu sesión venció. Vuelve a iniciar sesión.',
  'NO_ENCONTRADO': 'El registro ya no existe. Actualiza la lista.',
  'REQUISITO_EXISTE':
      'Ese documento ya es requisito de esa ruta: edítalo o reactívalo en la lista.',
  'REQUISITO_TIPO_INACTIVO':
      'El tipo de documento está inactivo: actívalo antes de usarlo como requisito.',
  'TIPO_DOCUMENTO_CON_REQUISITOS':
      'El tipo tiene requisitos activos: desactívalos antes de desactivar el tipo.',
  'REGLAS_VERSION_USADA':
      'Esa versión ya se usó en evaluaciones y no se puede modificar: crea una versión nueva.',
  'REGLAS_VERSION_VACIA': 'Esa versión no tiene reglas.',
  'REGLAS_NOMBRE_REPETIDO': 'Ya hay una regla con ese nombre en la versión.',
};

/// Mensaje en español para mostrar y detalle técnico (mensaje y código del backend).
({String mensaje, String? detalle}) adminErrorMessage(Object error) {
  if (error is ApiException) {
    final conocido = adminErrorMessages[error.code];
    final codigo = error.code == null ? '' : ' (${error.code})';
    if (conocido != null) {
      return (mensaje: conocido, detalle: '${error.message}$codigo');
    }
    return (
      mensaje: error.message,
      detalle: codigo.isEmpty ? null : codigo.trim(),
    );
  }
  return (mensaje: 'No se pudo completar la acción.', detalle: '$error');
}
