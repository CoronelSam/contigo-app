import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../documentos/documents_flow.dart';
import 'medical_prototype_widgets.dart';
import 'medical_field_values.dart';
import 'medical_flow_rules.dart';
import 'professional_rules.dart';
import '../pacientes/family_errors.dart';
import '../seguimiento/followup_data.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
  valueListenable: ContigoLanguage.current,
  builder: (_, _, _) => build(),
);

/// Secciones oficiales de la API; no usar campos inventados.
const medicalSections = <(String, String)>[
  ('informacion_medica', 'Información médica inicial'),
  ('embarazo_nacimiento', 'Embarazo y nacimiento'),
  ('antecedentes_medicos', 'Antecedentes médicos'),
  ('medicamentos_alergias', 'Medicamentos y alergias'),
  ('crecimiento_movilidad', 'Crecimiento y movilidad'),
  ('educacion', 'Educación y antecedentes'),
];

const fieldLabels = <String, String>{
  'diagnostico': 'Problema médico o diagnóstico',
  'fechaInicio': '¿Cuándo comenzó? (AAAA, AAAA-MM o AAAA-MM-DD)',
  'atencionSolicitada': 'Atención solicitada',
  'atencionSolicitadaOtra': 'Describe la atención',
  'tratamientosPrevios': 'Tratamientos anteriores',
  'cirugias': 'Cirugías previas',
  'estudiosDisponibles': 'Estudios disponibles',
  'procedimiento': 'Procedimiento',
  'fecha': 'Fecha',
  'lugar': 'Lugar',
  'descripcion': 'Descripción',
  'cuidadosPrenatales': '¿Recibió cuidados prenatales?',
  'pesoNacerKg': 'Peso al nacer (kg)',
  'momentoParto': '¿Cuándo ocurrió el parto?',
  'tipoParto': 'Tipo de parto',
  'nacioDeNalgas': '¿Nació de nalgas?',
  'medicamentosEmbarazo': '¿Tomó medicamentos durante el embarazo?',
  'medicamentosEmbarazoDetalle': '¿Cuáles medicamentos?',
  'ucin': '¿Estuvo en cuidados intensivos neonatales?',
  'ucinDetalle': '¿Durante cuánto tiempo?',
  'condiciones': 'Condiciones médicas actuales o anteriores',
  'condicionesOtra': 'Otra condición',
  'antecedentesFamiliares': '¿Hay antecedentes familiares?',
  'antecedentesFamiliaresDetalle': 'Describe los antecedentes familiares',
  'cirugiasHospitalizaciones': '¿Tuvo cirugías u hospitalizaciones?',
  'cirugiasHospitalizacionesDetalle':
      'Detalla las cirugías u hospitalizaciones',
  'transfusiones': '¿Recibió transfusiones?',
  'transfusionesDetalle': 'Explica el motivo',
  'problemasAnestesia': '¿Hubo problemas con la anestesia?',
  'problemasAnestesiaDetalle': 'Describe lo ocurrido',
  'usaMedicamentos': '¿Toma medicamentos o suplementos?',
  'medicamentos': 'Medicamentos, suplementos y remedios',
  'tipo': 'Tipo',
  'nombre': 'Nombre',
  'dosis': 'Dosis',
  'motivo': 'Motivo',
  'alergias': '¿Tiene alergias?',
  'alergiasTipo': 'Tipo de alergia',
  'alergiasReaccion': 'Reacción que presenta',
  'sentarse': '¿Se sentó sin ayuda?',
  'sentarseEdadMeses': 'Edad en meses al sentarse',
  'caminarConAyuda': '¿Caminó con ayuda?',
  'caminarConAyudaEdadMeses': 'Edad en meses al caminar con ayuda',
  'caminarSolo': '¿Caminó sin ayuda?',
  'caminarSoloEdadMeses': 'Edad en meses al caminar solo',
  'ayudasTecnicas': 'Ayudas para movilidad',
  'ayudasTecnicasOtra': 'Otra ayuda técnica',
  'terapias': 'Terapias que recibe',
  'terapiasOtra': 'Otra terapia',
  'actividadesIndependientes': 'Actividades que puede hacer sin ayuda',
  'gradoEscolar': 'Grado escolar',
  'asisteEscuela': '¿Asiste regularmente a la escuela?',
  'educacionEspecial': '¿Recibe educación especial?',
  'preocupaciones': 'Preocupaciones escolares',
};

const _choiceLabels = <String, String>{
  'si': 'Sí',
  'no': 'No',
  'no_se': 'No sé',
  'antes': 'Antes de la fecha prevista',
  'en_fecha': 'En la fecha prevista',
  'despues': 'Después de la fecha prevista',
  'vaginal': 'Parto vaginal',
  'cesarea': 'Cesárea',
  'logrado': 'Sí, lo logró',
  'aun_no': 'Aún no',
  'medicamento': 'Medicamento',
  'suplemento': 'Suplemento',
  'remedio': 'Remedio casero',
};

String friendlyChoice(String key) =>
    _choiceLabels[key] ?? key.replaceAll('_', ' ');

class MedicalFlowPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final String caseCode;
  const MedicalFlowPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.caseCode,
  });
  @override
  State<MedicalFlowPage> createState() => _MedicalFlowPageState();
}

/// Los pasos (secciones, profesional, consentimientos y resumen) son estado de
/// esta única ruta. Cada página intercepta el "atrás" del sistema y del
/// encabezado con `PopScope` y llama a [_back], que retrocede un paso; solo en
/// el primer paso se sale del formulario.
class _MedicalFlowPageState extends State<MedicalFlowPage> {
  int step = 0;
  bool starting = true;
  Map<String, dynamic>? detail;

  @override
  void initState() {
    super.initState();
    _refresh(resume: true);
  }

  /// Lee el estado del expediente para las ✓ del encabezado. Con [resume]
  /// abre el formulario en el primer paso que no está completo.
  Future<void> _refresh({bool resume = false}) async {
    try {
      final result = await widget.session.api.get(
        '/solicitudes/${widget.requestId}',
      );
      if (!mounted || result is! Map) return;
      setState(() {
        detail = Map<String, dynamic>.from(result);
        if (resume) step = medicalResumeStep(detail);
      });
    } catch (_) {
      // Sin el estado se empieza en el paso 1 y sin ✓; cada página muestra
      // su propio error si el servidor no responde.
    } finally {
      if (mounted && starting) setState(() => starting = false);
    }
  }

  void _go(int target) {
    setState(() => step = target.clamp(0, medicalSummaryStep));
    _refresh();
  }

  void _next() => _go(step + 1);
  void _back() => step == 0 ? Navigator.pop(context) : _go(step - 1);

  /// Una sección guardada actualiza su ✓ sin esperar a otra lectura.
  void _sectionSaved(String code, String? state) {
    if (state == null) return;
    final sections = List<dynamic>.from(detail?['secciones'] as List? ?? []);
    final index = sections.indexWhere(
      (s) => s is Map && s['codigo']?.toString() == code,
    );
    final row = {'codigo': code, 'estado': state};
    if (index >= 0) {
      sections[index] = {...(sections[index] as Map), ...row};
    } else {
      sections.add(row);
    }
    setState(() => detail = {...?detail, 'secciones': sections});
  }

  @override
  Widget build(BuildContext context) {
    if (starting) {
      return const ContigoScaffold(
        title: 'Solicitud de atención',
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final completed = medicalCompletedSteps(detail);
    if (step < medicalProfessionalStep) {
      final section = medicalSections[step];
      return MedicalSectionPage(
        key: ValueKey('medical_$step'),
        session: widget.session,
        requestId: widget.requestId,
        code: section.$1,
        label: section.$2,
        stepNumber: step + 1,
        completedSteps: completed,
        onSaved: _sectionSaved,
        onNext: _next,
        onBack: _back,
      );
    }
    if (step == medicalProfessionalStep) {
      return ProfessionalPage(
        session: widget.session,
        requestId: widget.requestId,
        completedSteps: completed,
        onNext: _next,
        onBack: _back,
      );
    }
    if (step == medicalConsentsStep) {
      return ConsentsPage(
        session: widget.session,
        requestId: widget.requestId,
        completedSteps: completed,
        onNext: _next,
        onBack: _back,
      );
    }
    return MedicalSummaryPage(
      session: widget.session,
      requestId: widget.requestId,
      caseCode: widget.caseCode,
      onBack: _back,
      onEditStep: _go,
    );
  }
}

/// Muestra un aviso que no tapa los botones de navegación de abajo.
void _notify(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        content: ContigoText(text),
      ),
    );
}

/// Errores del servidor en palabras de la familia, nunca `e.toString()`.
String _errorText(Object error) => familyErrorText(error, const {
  'VALIDACION':
      'Algún dato no tiene el formato correcto. Revisa los campos marcados e inténtalo de nuevo.',
  'SECCION_VERSION_CONFLICTO':
      'Esta sección cambió en otro dispositivo. Vuelve a abrirla para ver lo último guardado.',
});

/// Pregunta larga: va arriba del campo para que no se corte con "…".
const _longLabel = 30;

/// Ejemplo de fecha aproximada para el campo vacío (se traduce al mostrarlo).
const _dateHint = 'Por ejemplo, 2024-03';

class MedicalSectionPage extends StatefulWidget {
  final Session session;
  final String requestId, code, label;

  /// Paso de esta sección, de 1 a 6.
  final int stepNumber;
  final Set<int> completedSteps;

  /// Avisa el estado que el backend calculó al guardar (`vacia`, `incompleta`
  /// o `completa`) para actualizar la ✓ del encabezado.
  final void Function(String code, String? state)? onSaved;
  final VoidCallback onNext, onBack;
  const MedicalSectionPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.code,
    required this.label,
    required this.stepNumber,
    required this.onNext,
    required this.onBack,
    this.completedSteps = const {},
    this.onSaved,
  });
  @override
  State<MedicalSectionPage> createState() => _MedicalSectionPageState();
}

class _MedicalSectionPageState extends State<MedicalSectionPage> {
  Map<String, dynamic> schema = {}, values = {}, catalogs = {};
  int version = 0;
  bool loading = true, saving = false, dirty = false;

  /// Tras el primer intento de guardar con errores, se marcan en vivo.
  bool attempted = false;
  String? error, state;
  List<String> pending = [];

  /// Lo que la familia escribió en los campos numéricos, para avisar si no es
  /// un número en lugar de descartarlo en silencio.
  final Map<String, String> numberText = {};
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final text = await rootBundle.loadString(
        'assets/esquemas/v1/${widget.code}.json',
      );
      final parsed = Map<String, dynamic>.from(jsonDecode(text) as Map);
      final section = await widget.session.api.get(
        '/solicitudes/${widget.requestId}/secciones/${widget.code}',
      );
      final props = Map<String, dynamic>.from(parsed['properties'] as Map);
      final types = <String>{};
      for (final prop in props.values) {
        if (prop is Map && prop['catalogo'] is String) {
          types.add(prop['catalogo'] as String);
        }
        if (prop is Map &&
            prop['items'] is Map &&
            (prop['items'] as Map)['catalogo'] is String) {
          types.add((prop['items'] as Map)['catalogo'].toString());
        }
      }
      final loaded = <String, dynamic>{};
      for (final type in types) {
        loaded[type] = await widget.session.api.get(
          '/catalogos/$type?idioma=${ContigoLanguage.current.value}',
        );
      }
      if (!mounted) return;
      setState(() {
        schema = parsed;
        values = Map<String, dynamic>.from(
          (section as Map)['datos'] as Map? ?? {},
        );
        version = (section['version'] as num?)?.toInt() ?? 0;
        state = section['estado']?.toString();
        pending = (section['pendientes'] as List? ?? [])
            .map((item) => item.toString())
            .toList();
        catalogs = loaded;
        dirty = false;
        loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = _errorText(e);
          loading = false;
        });
      }
    }
  }

  Map<String, dynamic> get _properties =>
      Map<String, dynamic>.from(schema['properties'] as Map? ?? {});

  /// Errores de formato de los campos visibles, por clave, en español.
  Map<String, String> _fieldErrors() {
    final errors = <String, String>{};
    for (final entry in _properties.entries) {
      if (!_visible(entry.key) || entry.value is! Map) continue;
      final spec = entry.value as Map;
      final type = spec['type']?.toString();
      final message = spec['format'] == 'fecha-aproximada'
          ? medicalDateError(values[entry.key]?.toString())
          : (type == 'integer' || type == 'number')
          ? medicalNumberError(
              numberText[entry.key] ?? values[entry.key]?.toString(),
              type: type,
              minimum: spec['minimum'] as num?,
            )
          : null;
      if (message != null) errors[entry.key] = message;
    }
    return errors;
  }

  /// Cambio de un campo: marca la sección como editada y quita el error
  /// anterior, que ya no corresponde a lo que se ve.
  void _change(String key, dynamic value) => setState(() {
    values[key] = value;
    dirty = true;
    error = null;
  });

  bool _visible(String key) {
    const conditions = <String, String>{
      'atencionSolicitadaOtra': 'atencionSolicitada',
      'medicamentosEmbarazoDetalle': 'medicamentosEmbarazo',
      'ucinDetalle': 'ucin',
      'antecedentesFamiliaresDetalle': 'antecedentesFamiliares',
      'cirugiasHospitalizacionesDetalle': 'cirugiasHospitalizaciones',
      'transfusionesDetalle': 'transfusiones',
      'problemasAnestesiaDetalle': 'problemasAnestesia',
      'medicamentos': 'usaMedicamentos',
      'alergiasTipo': 'alergias',
      'alergiasReaccion': 'alergias',
      'sentarseEdadMeses': 'sentarse',
      'caminarConAyudaEdadMeses': 'caminarConAyuda',
      'caminarSoloEdadMeses': 'caminarSolo',
      'condicionesOtra': 'condiciones',
      'ayudasTecnicasOtra': 'ayudasTecnicas',
      'terapiasOtra': 'terapias',
    };
    if (key == 'atencionSolicitadaOtra') {
      return values['atencionSolicitada'] == 'otra';
    }
    if (key == 'medicamentos') return values['usaMedicamentos'] == 'si';
    if (key.endsWith('EdadMeses')) return values[conditions[key]] == 'logrado';
    if ([
      'condicionesOtra',
      'ayudasTecnicasOtra',
      'terapiasOtra',
    ].contains(key)) {
      final choices = values[conditions[key]];
      return choices is List && choices.contains('otra');
    }
    if (conditions.containsKey(key)) return values[conditions[key]] == 'si';
    return true;
  }

  Future<void> _save({bool next = false}) async {
    if (saving || schema.isEmpty) return;
    // Sin cambios no hay nada que guardar: "Siguiente" solo avanza.
    if (next && !dirty) {
      widget.onNext();
      return;
    }
    if (_fieldErrors().isNotEmpty) {
      setState(() {
        attempted = true;
        error = 'Revisa los campos marcados en rojo.';
      });
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final clean = <String, dynamic>{};
      for (final entry in values.entries) {
        if (!_visible(entry.key) || entry.value == null) continue;
        if (entry.value is String && (entry.value as String).trim().isEmpty) {
          continue;
        }
        if (entry.value is List && (entry.value as List).isEmpty) continue;
        clean[entry.key] = entry.value;
      }
      final saved = await widget.session.api.put(
        '/solicitudes/${widget.requestId}/secciones/${widget.code}',
        // El idioma en que la familia llenó la sección.
        {'datos': clean, 'idioma': ContigoLanguage.current.value},
        headers: version > 0 ? {'If-Match': '"v$version"'} : null,
      );
      if (!mounted) return;
      setState(() {
        version = (saved['version'] as num?)?.toInt() ?? version;
        state = saved['estado']?.toString();
        pending = (saved['pendientes'] as List? ?? [])
            .map((item) => item.toString())
            .toList();
      });
      dirty = false;
      widget.onSaved?.call(widget.code, state);
      if (next) {
        if (pending.isNotEmpty) {
          _notify(
            context,
            'Avance guardado como borrador. Esta sección aún tiene campos pendientes.',
          );
        }
        widget.onNext();
      } else {
        _notify(context, 'Borrador guardado correctamente.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = _errorText(e);
          attempted = true;
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  /// Si el usuario vuelve con campos editados, permite guardar primero.
  Future<void> _backSafely() async {
    if (saving) return;
    if (!dirty) {
      widget.onBack();
      return;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const ContigoText('Cambios sin guardar'),
        content: const ContigoText(
          'Puedes guardar este borrador antes de regresar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'cancelar'),
            child: const ContigoText('Seguir editando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'descartar'),
            child: const ContigoText('Descartar cambios'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'guardar'),
            child: const ContigoText('Guardar y regresar'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'descartar') {
      setState(() => dirty = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onBack();
      });
    }
    if (action == 'guardar') {
      await _save();
      if (mounted && !dirty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onBack();
        });
      }
    }
  }

  /// Decoración de un campo. Una pregunta larga no cabe como etiqueta (se
  /// cortaba con "…"): se muestra arriba con [_question] y el campo queda sin
  /// etiqueta.
  InputDecoration _decoration(String key, String label, {String? hint}) {
    final base = label.length > _longLabel
        ? InputDecoration(hintText: hint == null ? null : _tr(hint))
        : fieldDecoration(label);
    final message = attempted ? _fieldErrors()[key] : null;
    return base.copyWith(
      errorText: message == null ? null : _tr(message),
      errorMaxLines: 3,
    );
  }

  Widget _question(String label, Widget field) => label.length <= _longLabel
      ? field
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ContigoText(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: ContigoColors.vinoOscuro,
              ),
            ),
            const SizedBox(height: 6),
            field,
          ],
        );

  Widget _catalogPicker(String key, String title, String catalogType) {
    final options = (catalogs[catalogType] as List?) ?? [];
    final selected = values[key]?.toString();
    final usable = options.whereType<Map>().toList();
    return _question(
      title,
      DropdownButtonFormField<String>(
        key: ValueKey('${widget.code}_$key'),
        initialValue: usable.any((o) => o['codigo'].toString() == selected)
            ? selected
            : null,
        isExpanded: true,
        decoration: _decoration(key, title, hint: 'Selecciona una opción'),
        items: usable
            .map(
              (o) => DropdownMenuItem<String>(
                value: o['codigo'].toString(),
                child: Text(
                  o['etiqueta'].toString(),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (v) => _change(key, v),
      ),
    );
  }

  Widget _buildField(String key, Map<String, dynamic> spec) {
    if (!_visible(key)) return const SizedBox.shrink();
    final label = fieldLabels[key] ?? key;
    final type = spec['type']?.toString();
    final options = spec['enum'] as List?;
    final catalog = spec['catalogo'];
    final isDate = spec['format'] == 'fecha-aproximada';
    Widget child;
    if (catalog is String) {
      child = _catalogPicker(key, label, catalog);
    } else if (options != null) {
      final current = values[key]?.toString();
      child = _question(
        label,
        DropdownButtonFormField<String>(
          key: ValueKey('${widget.code}_$key'),
          initialValue: options.contains(current) ? current : null,
          isExpanded: true,
          decoration: _decoration(key, label, hint: 'Selecciona una opción'),
          items: options
              .map(
                (v) => DropdownMenuItem<String>(
                  value: v.toString(),
                  child: ContigoText(friendlyChoice(v.toString())),
                ),
              )
              .toList(),
          onChanged: (v) => _change(key, v),
        ),
      );
    } else if (type == 'array') {
      child = _arrayField(key, label, spec);
    } else {
      final isNumber = type == 'integer' || type == 'number';
      child = _question(
        label,
        TextFormField(
          key: ValueKey('${widget.code}_${key}_$version'),
          initialValue: numberText[key] ?? values[key]?.toString() ?? '',
          keyboardType: isNumber
              ? TextInputType.numberWithOptions(decimal: type == 'number')
              : (isDate ? TextInputType.datetime : TextInputType.multiline),
          maxLines: isNumber || isDate
              ? 1
              : ([
                      'diagnostico',
                      'tratamientosPrevios',
                      'preocupaciones',
                      'actividadesIndependientes',
                    ].contains(key)
                    ? 3
                    : 1),
          maxLength: (spec['maxLength'] as num?)?.toInt(),
          decoration: _decoration(key, label, hint: isDate ? _dateHint : null),
          onChanged: (v) {
            if (isNumber) {
              numberText[key] = v;
              _change(
                key,
                v.trim().isEmpty ? null : parseMedicalFieldValue(v, type),
              );
            } else {
              _change(key, v);
            }
          },
        ),
      );
    }
    return Padding(padding: const EdgeInsets.only(bottom: 14), child: child);
  }

  Widget _arrayField(String key, String title, Map<String, dynamic> spec) {
    final list = List<dynamic>.from(values[key] as List? ?? []);
    final itemSpec = Map<String, dynamic>.from(spec['items'] as Map);
    if (itemSpec['catalogo'] is String) {
      final options = (catalogs[itemSpec['catalogo']] as List? ?? [])
          .whereType<Map>()
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ContigoText(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          ...options.map(
            (o) => CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(o['etiqueta'].toString()),
              value: list.contains(o['codigo']),
              onChanged: (v) => setState(() {
                dirty = true;
                final changed = List<dynamic>.from(values[key] as List? ?? []);
                if (v == true && !changed.contains(o['codigo'])) {
                  changed.add(o['codigo']);
                }
                if (v != true) changed.remove(o['codigo']);
                values[key] = changed;
              }),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ContigoText(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        ...list.asMap().entries.map(
          (entry) => Card(
            child: ListTile(
              title: Text(
                (entry.value as Map).values.join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() {
                  dirty = true;
                  final changed = List<dynamic>.from(
                    values[key] as List? ?? [],
                  );
                  changed.removeAt(entry.key);
                  values[key] = changed;
                }),
              ),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => _addArrayObject(key, itemSpec),
          icon: const Icon(Icons.add),
          label: Text('${_tr('Agregar')} ${_tr(title).toLowerCase()}'),
        ),
      ],
    );
  }

  Future<void> _addArrayObject(
    String key,
    Map<String, dynamic> itemSpec,
  ) async {
    final fields = Map<String, dynamic>.from(itemSpec['properties'] as Map);
    final entries = <String, TextEditingController>{};
    final enums = <String, String?>{};
    for (final entry in fields.entries) {
      if ((entry.value as Map)['enum'] is List) {
        enums[entry.key] = ((entry.value as Map)['enum'] as List).first
            .toString();
      } else {
        entries[entry.key] = TextEditingController();
      }
    }
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '${_tr('Agregar')} '
            '${(fieldLabels[key] != null ? _tr(fieldLabels[key]!) : _tr('Registro')).toLowerCase()}',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: fields.entries.map((e) {
                final choices = (e.value as Map)['enum'] as List?;
                if (choices != null) {
                  return DropdownButtonFormField<String>(
                    initialValue: enums[e.key],
                    decoration: fieldDecoration(fieldLabels[e.key] ?? e.key),
                    items: choices
                        .map(
                          (v) => DropdownMenuItem<String>(
                            value: v.toString(),
                            child: ContigoText(friendlyChoice(v.toString())),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setDialogState(() => enums[e.key] = v),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: entries[e.key],
                    decoration: fieldDecoration(fieldLabels[e.key] ?? e.key),
                  ),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const ContigoText('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final data = <String, dynamic>{};
                for (final e in entries.entries) {
                  final value = e.value.text.trim();
                  if (value.isEmpty) continue;
                  final spec = fields[e.key] as Map;
                  final converted = parseMedicalFieldValue(
                    value,
                    spec['type']?.toString(),
                  );
                  final dateError = spec['format'] == 'fecha-aproximada'
                      ? medicalDateError(value)
                      : null;
                  if (converted == null || dateError != null) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${_tr('Revisa el valor de')} ${_tr(fieldLabels[e.key] ?? e.key)}.'
                          '${dateError == null ? '' : ' ${_tr(dateError)}'}',
                        ),
                      ),
                    );
                    return;
                  }
                  data[e.key] = converted;
                }
                for (final e in enums.entries) {
                  if (e.value != null) data[e.key] = e.value;
                }
                Navigator.pop(ctx, data);
              },
              child: const ContigoText('Agregar'),
            ),
          ],
        ),
      ),
    );
    for (final controller in entries.values) {
      controller.dispose();
    }
    if (result != null && result.isNotEmpty && mounted) {
      setState(() {
        dirty = true;
        final changed = List<dynamic>.from(values[key] as List? ?? []);
        changed.add(result);
        values[key] = changed;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // El "atrás" del encabezado y del sistema retrocede un paso (y pregunta
    // si hay cambios sin guardar); nunca saca de todo el formulario.
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && !saving) _backSafely();
    },
    child: _localized(
      () => ContigoScaffold(
        title: 'Solicitud de atención',
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  MedicalPrototypeHeader(
                    step: widget.stepNumber,
                    completedSteps: widget.completedSteps,
                    title: widget.label,
                    description:
                        medicalDescriptions[widget.code] ??
                        _tr('Completa la información médica de tu hijo(a).'),
                    icon:
                        medicalIcons[widget.code] ??
                        Icons.medical_information_outlined,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_tr('Estado')}: ${state == null ? _tr('Sin guardar') : _tr(followupSectionStatus(state))}. '
                    '${_tr('Puedes guardar un borrador en cualquier momento.')}',
                    style: const TextStyle(color: ContigoColors.vinoOscuro),
                  ),
                  if (pending.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: ContigoPanel(
                        color: ContigoColors.amarillo,
                        child: Text(
                          '${_tr('Campos pendientes')}: ${pending.length}. '
                          '${_tr('Puedes continuar y completarlos después.')}',
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (schema.isEmpty && error != null) ...[
                    ErrorNotice(error!),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar carga'),
                    ),
                  ],
                  if (schema.isNotEmpty)
                    ...Map<String, dynamic>.from(
                      schema['properties'] as Map,
                    ).entries.map(
                      (e) => _buildField(
                        e.key,
                        Map<String, dynamic>.from(e.value as Map),
                      ),
                    ),
                  if (error != null && schema.isNotEmpty) ErrorNotice(error!),
                  if (saving) const LinearProgressIndicator(),
                  const SizedBox(height: 12),
                  // Dos botones por fila: con tres, "Siguiente" se partía.
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: saving ? null : _backSafely,
                          child: const ContigoText('Atrás'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: saving || schema.isEmpty
                              ? null
                              : () => _save(next: true),
                          child: const ContigoText('Siguiente'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton.icon(
                      onPressed: saving || schema.isEmpty || !dirty
                          ? null
                          : () => _save(),
                      icon: const Icon(Icons.save_outlined),
                      label: const ContigoText('Guardar borrador'),
                    ),
                  ),
                ],
              ),
      ),
    ),
  );
}

class ProfessionalPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final VoidCallback onNext, onBack;

  /// Envía el PUT aunque no haya cambios. Lo usa la corrección de
  /// `profesional_salud`: el backend la resuelve cuando la familia guarda.
  final bool alwaysSave;

  /// "Adjuntar certificación" abre Documentos encima. Quien abre esta página
  /// desde Documentos debe pasar `false`: entonces el botón regresa a la
  /// pantalla anterior en lugar de apilar otro Documentos (y otro resumen).
  final bool attachOpensDocuments;
  final Set<int> completedSteps;
  const ProfessionalPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.onNext,
    required this.onBack,
    this.alwaysSave = false,
    this.attachOpensDocuments = true,
    this.completedSteps = const {},
  });
  @override
  State<ProfessionalPage> createState() => _ProfessionalPageState();
}

class _ProfessionalPageState extends State<ProfessionalPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      phone = TextEditingController(),
      email = TextEditingController();
  String? speciality, error, certificationId;
  Map<String, dynamic>? saved;
  List<dynamic> options = [];
  bool saving = false, loading = true, attempted = false;
  String caseCode = '';
  @override
  void initState() {
    super.initState();
    _load();
  }

  /// `keepInput` conserva lo que la familia escribió (por ejemplo, al volver
  /// de adjuntar la certificación) y solo actualiza el vínculo del documento.
  Future<void> _load({bool keepInput = false}) async {
    setState(() {
      loading = !keepInput;
      error = null;
    });
    try {
      final results = await Future.wait([
        widget.session.api.get('/solicitudes/${widget.requestId}'),
        widget.session.api.get(
          '/catalogos/especialidad_medica?idioma=${ContigoLanguage.current.value}',
        ),
      ]);
      final detail = Map<String, dynamic>.from(results[0] as Map);
      final professional = detail['profesional'] is Map
          ? Map<String, dynamic>.from(detail['profesional'] as Map)
          : <String, dynamic>{};
      if (!keepInput) {
        name.text = professional['nombre']?.toString() ?? '';
        phone.text = professional['telefono']?.toString() ?? '';
        email.text = professional['correo']?.toString() ?? '';
      }
      if (mounted) {
        setState(() {
          saved = professional;
          certificationId = certificationDocumentIdFrom(detail);
          if (!keepInput) {
            speciality = professional['especialidad']?.toString();
          }
          options = results[1] as List;
          caseCode = detail['codigo']?.toString() ?? '';
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = professionalErrorText(e);
          loading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    if (saving) return;
    setState(() => attempted = true);
    final valid = form.currentState?.validate() ?? false;
    if (!valid ||
        !isProfessionalComplete(
          name: name.text,
          speciality: speciality,
          phone: phone.text,
          email: email.text,
        )) {
      setState(
        () => error = _tr(
          'Completa el nombre, la especialidad y el teléfono del profesional para continuar.',
        ),
      );
      return;
    }
    final payload = buildProfessionalPayload(
      name: name.text,
      speciality: speciality!,
      phone: phone.text,
      email: email.text,
      certificationDocumentId: certificationId,
    );
    if (!widget.alwaysSave && professionalPayloadUnchanged(saved, payload)) {
      widget.onNext();
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.session.api.put(
        '/solicitudes/${widget.requestId}/profesional-salud',
        payload,
      );
      saved = {...?saved, ...payload};
      if (mounted) widget.onNext();
    } catch (e) {
      if (mounted) setState(() => error = professionalErrorText(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String? _translated(String? message) =>
      message == null ? null : ContigoLanguage.translate(message);

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    email.dispose();
    super.dispose();
  }

  /// Un cambio en los datos deja sin efecto el aviso de campos faltantes.
  void _edited() {
    if (error != null) setState(() => error = null);
  }

  Future<void> _attachCertification() async {
    if (!widget.attachOpensDocuments) {
      widget.onBack();
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DocumentsFlowPage(
          session: widget.session,
          requestId: widget.requestId,
          caseCode: caseCode,
        ),
      ),
    );
    if (mounted) _load(keepInput: true);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !saving) widget.onBack();
    },
    child: _localized(
      () => ContigoScaffold(
        title: 'Solicitud de atención',
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  MedicalPrototypeHeader(
                    step: medicalProfessionalStep + 1,
                    completedSteps: widget.completedSteps,
                    title: ContigoLanguage.translate(
                      'Profesional de salud y certificación',
                    ),
                    description: ContigoLanguage.translate(
                      'Datos del médico que conoce el caso y certificación médica.',
                    ),
                    icon: Icons.medical_services_outlined,
                  ),
                  const SizedBox(height: 14),
                  const ContigoPanel(
                    color: ContigoColors.azul,
                    child: ContigoText(
                      'La certificación médica debe completarla o firmarla un profesional autorizado. '
                      'Se adjuntará como documento en la siguiente etapa; la familia no puede certificarla.',
                    ),
                  ),
                  const SizedBox(height: 10),
                  const ContigoText(
                    'El nombre, la especialidad y el teléfono del profesional son obligatorios. '
                    'El equipo los necesita para revisar tu solicitud.',
                    style: TextStyle(
                      color: ContigoColors.vinoOscuro,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Form(
                    key: form,
                    autovalidateMode: attempted
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      children: [
                        TextFormField(
                          key: const ValueKey('professional_name'),
                          controller: name,
                          maxLength: professionalNameMaxLength,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) => _edited(),
                          decoration: fieldDecoration(
                            'Nombre del profesional *',
                          ),
                          validator: (v) =>
                              _translated(validateProfessionalName(v)),
                        ),
                        const SizedBox(height: 4),
                        DropdownButtonFormField<String>(
                          key: const ValueKey('professional_speciality'),
                          initialValue:
                              options.any((o) => o['codigo'] == speciality)
                              ? speciality
                              : null,
                          isExpanded: true,
                          decoration: fieldDecoration('Especialidad *'),
                          items: options
                              .whereType<Map>()
                              .map(
                                (o) => DropdownMenuItem<String>(
                                  value: o['codigo'].toString(),
                                  child: Text(o['etiqueta'].toString()),
                                ),
                              )
                              .toList(),
                          validator: (v) =>
                              _translated(validateProfessionalSpeciality(v)),
                          onChanged: (v) => setState(() {
                            speciality = v;
                            error = null;
                          }),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('professional_phone'),
                          controller: phone,
                          keyboardType: TextInputType.phone,
                          onChanged: (_) => _edited(),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+\s().-]'),
                            ),
                          ],
                          decoration: fieldDecoration('Teléfono de contacto *')
                              .copyWith(
                                helperMaxLines: 2,
                                helperText: ContigoLanguage.translate(
                                  'Honduras: 8 dígitos. Otro país: + y el código del país.',
                                ),
                              ),
                          validator: (v) =>
                              _translated(validateProfessionalPhone(v)),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('professional_email'),
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          onChanged: (_) => _edited(),
                          decoration: fieldDecoration(
                            'Correo electrónico (opcional)',
                          ),
                          validator: (v) =>
                              _translated(validateProfessionalEmail(v)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // El backend deja al profesional "incompleto" hasta que se sube
                  // la certificación (completitud.js): se dice aquí qué falta.
                  if (certificationId == null) ...[
                    const ContigoPanel(
                      key: ValueKey('professional_certification_missing'),
                      color: ContigoColors.amarillo,
                      child: ContigoText(
                        'Falta la certificación médica. Esta parte quedará completa cuando la subas en Documentos; puedes hacerlo ahora o más tarde.',
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton.icon(
                    onPressed: saving || caseCode.isEmpty
                        ? null
                        : _attachCertification,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const ContigoText(
                      'Adjuntar certificación médica en documentos',
                    ),
                  ),
                  if (error != null) ErrorNotice(error!),
                  if (!loading && options.isEmpty)
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText(
                        'Reintentar carga de especialidades',
                      ),
                    ),
                  if (saving) const LinearProgressIndicator(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: widget.onBack,
                          child: const ContigoText('Atrás'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: saving || options.isEmpty
                              ? null
                              : () => _save(),
                          child: const ContigoText('Guardar y seguir'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    ),
  );
}

class ConsentsPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final VoidCallback onNext, onBack;
  final Set<int> completedSteps;
  const ConsentsPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.onNext,
    required this.onBack,
    this.completedSteps = const {},
  });
  @override
  State<ConsentsPage> createState() => _ConsentsPageState();
}

class _ConsentsPageState extends State<ConsentsPage> {
  List<dynamic> texts = [], saved = [];
  bool loading = true, saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await Future.wait([
        widget.session.api.get(
          '/consentimientos/textos?idioma=${ContigoLanguage.current.value}',
        ),
        widget.session.api.get('/solicitudes/${widget.requestId}'),
      ]);
      if (mounted) {
        setState(() {
          texts = response[0] as List;
          saved = ((response[1] as Map)['consentimientos'] as List? ?? []);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = _errorText(e);
          loading = false;
        });
      }
    }
  }

  Future<void> _openText(Map text) async {
    final id = text['id'].toString();
    final canDecide = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(text['titulo']?.toString() ?? _tr('Consentimiento')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: SelectableText(text['cuerpo']?.toString() ?? ''),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const ContigoText('Cerrar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const ContigoText('He leído el texto completo'),
          ),
        ],
      ),
    );
    if (canDecide != true) return;
    try {
      await widget.session.api.post('/consentimientos/textos/$id/abierto', {
        'solicitudId': widget.requestId,
      });
      if (!mounted) return;
      final decision = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const ContigoText('¿Cuál es tu decisión?'),
          content: const ContigoText(
            'Tu decisión se guardará. No se genera ninguna firma digital.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const ContigoText('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'no_acepta'),
              child: const ContigoText('No acepto'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, 'acepta'),
              child: const ContigoText('Acepto'),
            ),
          ],
        ),
      );
      if (decision == null) return;
      setState(() {
        saving = true;
        error = null;
      });
      await widget.session.api.put(
        '/solicitudes/${widget.requestId}/consentimientos/${text['tipo']}',
        {'decision': decision, 'textoId': id},
      );
      await _load();
    } catch (e) {
      if (mounted) setState(() => error = _errorText(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !saving) widget.onBack();
    },
    child: _localized(
      () => ContigoScaffold(
        title: 'Solicitud de atención',
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  MedicalPrototypeHeader(
                    step: medicalConsentsStep + 1,
                    completedSteps: widget.completedSteps,
                    title: 'Consentimientos',
                    description:
                        'Revisa y decide sobre las autorizaciones requeridas para la solicitud.',
                    icon: Icons.fact_check_outlined,
                  ),
                  const SizedBox(height: 10),
                  const ContigoPanel(
                    color: ContigoColors.amarillo,
                    child: ContigoText(
                      'Lee cada documento oficial antes de decidir. '
                      'Puedes rechazar el uso de imágenes para marketing sin afectar la evaluación médica. '
                      'Las firmas requeridas permanecen pendientes hasta que se validen los documentos firmados.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...texts.whereType<Map>().map((t) {
                    final current = saved.whereType<Map>().where(
                      (s) => s['tipo'] == t['tipo'],
                    );
                    final status = current.isNotEmpty
                        ? current.first
                        : <String, dynamic>{};
                    final decision = status['decision']?.toString();
                    return Card(
                      child: ListTile(
                        title: Text(
                          t['titulo']?.toString() ?? t['tipo'].toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          decision == null
                              ? _tr('Pendiente de decisión')
                              : '${decision == 'acepta' ? _tr('Aceptado') : _tr('No aceptado')} · '
                                    '${status['firmaPendiente'] == true ? _tr('Firma pendiente') : _tr('Decisión registrada')}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: saving ? null : () => _openText(t),
                      ),
                    );
                  }),
                  if (error != null) ErrorNotice(error!),
                  if (texts.isEmpty) ...[
                    const ContigoText(
                      'No se pudieron cargar los consentimientos oficiales.',
                    ),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar carga'),
                    ),
                  ],
                  if (saving) const LinearProgressIndicator(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: widget.onBack,
                          child: const ContigoText('Atrás'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: saving || texts.isEmpty
                              ? null
                              : widget.onNext,
                          child: const ContigoText('Ver resumen'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    ),
  );
}

class MedicalSummaryPage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode;
  final VoidCallback onBack;
  final ValueChanged<int> onEditStep;
  const MedicalSummaryPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.caseCode,
    required this.onBack,
    required this.onEditStep,
  });
  @override
  State<MedicalSummaryPage> createState() => _MedicalSummaryPageState();
}

class _MedicalSummaryPageState extends State<MedicalSummaryPage> {
  dynamic summary;
  String? error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      error = null;
    });
    try {
      final result = await widget.session.api.get(
        '/solicitudes/${widget.requestId}',
      );
      if (mounted) {
        setState(() {
          summary = result;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = _errorText(e));
    }
  }

  Widget _statusCard({
    required String title,
    required String subtitle,
    required bool complete,
    required VoidCallback onTap,
    IconData? icon,
  }) => Card(
    child: ListTile(
      leading: Icon(
        icon ?? (complete ? Icons.check_circle : Icons.info_outline),
        color: complete ? ContigoColors.verde : ContigoColors.vino,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final data = summary is Map
        ? Map<String, dynamic>.from(summary as Map)
        : null;
    final states = medicalStatesFrom(data);
    final professional = data?['profesional'] is Map
        ? Map<String, dynamic>.from(data!['profesional'] as Map)
        : <String, dynamic>{};
    final missing = followupObjects(data?['faltantes']);
    final decided = (data?['consentimientos'] as List? ?? [])
        .whereType<Map>()
        .where((c) => c['decision'] != null)
        .length;
    // `secciones` del backend también trae `profesional_salud` y
    // `consentimientos`; aquí solo van las 6 del formulario, cada una con su
    // paso. Las otras dos tienen tarjeta propia más abajo.
    final sections = followupObjects(
      data?['secciones'],
    ).where((s) => medicalSectionCodes.contains(s['codigo'])).toList();
    final professionalState = professional['estado']?.toString();
    final professionalSubtitle = professionalState == 'completa'
        ? _tr('Completa')
        : professionalDataComplete(data)
        ? _tr('Falta la certificación médica')
        : professionalState == null
        ? _tr('Pendiente')
        : _tr(followupSectionStatus(professionalState));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: _localized(
        () => ContigoScaffold(
          title: 'Solicitud de atención',
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const MedicalSummaryHeader(),
              const SizedBox(height: 12),
              if (data == null && error == null)
                const LinearProgressIndicator(),
              if (data != null) ...[
                ContigoPanel(
                  color: ContigoColors.rosa,
                  child: Text(
                    '${data['paciente']?['nombreCompleto'] ?? _tr('Paciente')} · '
                    '${_tr('Caso')}: ${data['codigo'] ?? widget.caseCode}',
                  ),
                ),
                const SizedBox(height: 14),
                for (final s in sections)
                  _statusCard(
                    title: _tr(
                      s['titulo']?.toString() ??
                          followupMissingItem({
                            'tipo': 'seccion',
                            'codigo': s['codigo'],
                          }, data).name,
                    ),
                    subtitle: s['estado'] == null
                        ? _tr('Pendiente')
                        : _tr(followupSectionStatus(s['estado'])),
                    complete: s['estado'] == 'completa',
                    onTap: () => widget.onEditStep(
                      medicalSectionCodes.indexOf(s['codigo'].toString()),
                    ),
                  ),
                _statusCard(
                  title: _tr('Profesional de salud'),
                  subtitle: professionalSubtitle,
                  complete: professionalState == 'completa',
                  onTap: () => widget.onEditStep(medicalProfessionalStep),
                ),
                _statusCard(
                  title: _tr('Consentimientos'),
                  subtitle: '${_tr('Decisiones registradas')}: $decided',
                  complete: states['consentimientos'] == 'completa',
                  icon: Icons.fact_check_outlined,
                  onTap: () => widget.onEditStep(medicalConsentsStep),
                ),
                const SizedBox(height: 10),
                if (missing.isEmpty)
                  const ContigoText('No hay requisitos pendientes.')
                else ...[
                  ContigoPanel(
                    color: ContigoColors.amarillo,
                    child: Text(
                      '${_tr('Requisitos pendientes')}: ${missing.length}. '
                      '${_tr('Puedes enviar tu solicitud con pendientes; el equipo podrá pedirte la información que falte.')}',
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final m in missing)
                    Builder(
                      builder: (_) {
                        final item = followupMissingItem(m, data);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            '• ${_tr(item.name)}: ${_tr(item.reason)}',
                          ),
                        );
                      },
                    ),
                ],
              ],
              if (error != null) ...[
                ErrorNotice(error!),
                OutlinedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: const ContigoText('Reintentar carga'),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => widget.onEditStep(0),
                child: const ContigoText('Editar información'),
              ),
              const SizedBox(height: 10),
              // Cada sección ya se guarda sola: aquí solo se sale.
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const ContigoText('Salir y continuar después'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _load,
                child: const ContigoText('Actualizar resumen'),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: data == null
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DocumentsFlowPage(
                            session: widget.session,
                            requestId: widget.requestId,
                            caseCode: widget.caseCode,
                          ),
                        ),
                      ),
                child: const ContigoText('Continuar a documentos'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
