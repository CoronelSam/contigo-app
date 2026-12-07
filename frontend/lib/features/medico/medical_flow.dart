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
import 'professional_rules.dart';
import '../seguimiento/followup_data.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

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
  const MedicalFlowPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.caseCode});
  @override
  State<MedicalFlowPage> createState() => _MedicalFlowPageState();
}

class _MedicalFlowPageState extends State<MedicalFlowPage> {
  int step = 0;
  void _next() => setState(() => step = (step + 1).clamp(0, 8));
  void _back() => step == 0 ? Navigator.pop(context) : setState(() => step--);
  @override
  Widget build(BuildContext context) {
    if (step < 6) {
      final section = medicalSections[step];
      return MedicalSectionPage(
          key: ValueKey('medical_$step'),
          session: widget.session,
          requestId: widget.requestId,
          code: section.$1,
          label: section.$2,
          screenNumber: 13 + step,
          onNext: _next,
          onBack: _back);
    }
    if (step == 6) {
      return ProfessionalPage(
          session: widget.session,
          requestId: widget.requestId,
          onNext: _next,
          onBack: _back);
    }
    if (step == 7) {
      return ConsentsPage(
          session: widget.session,
          requestId: widget.requestId,
          onNext: _next,
          onBack: _back);
    }
    return MedicalSummaryPage(
        session: widget.session,
        requestId: widget.requestId,
        caseCode: widget.caseCode,
        onBack: _back,
        onEditStep: (selectedStep) => setState(() => step = selectedStep));
  }
}

class MedicalSectionPage extends StatefulWidget {
  final Session session;
  final String requestId, code, label;
  final int screenNumber;
  final VoidCallback onNext, onBack;
  const MedicalSectionPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.code,
      required this.label,
      required this.screenNumber,
      required this.onNext,
      required this.onBack});
  @override
  State<MedicalSectionPage> createState() => _MedicalSectionPageState();
}

class _MedicalSectionPageState extends State<MedicalSectionPage> {
  Map<String, dynamic> schema = {}, values = {}, catalogs = {};
  int version = 0;
  bool loading = true, saving = false, dirty = false;
  String? error, state;
  List<String> pending = [];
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
      final text =
          await rootBundle.loadString('assets/esquemas/v1/${widget.code}.json');
      final parsed = Map<String, dynamic>.from(jsonDecode(text) as Map);
      final section = await widget.session.api
          .get('/solicitudes/${widget.requestId}/secciones/${widget.code}');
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
        loaded[type] =
            await widget.session.api.get(
                '/catalogos/$type?idioma=${ContigoLanguage.current.value}');
      }
      if (!mounted) return;
      setState(() {
        schema = parsed;
        values =
            Map<String, dynamic>.from((section as Map)['datos'] as Map? ?? {});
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
          error = e.toString();
          loading = false;
        });
      }
    }
  }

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
    if (['condicionesOtra', 'ayudasTecnicasOtra', 'terapiasOtra']
        .contains(key)) {
      final choices = values[conditions[key]];
      return choices is List && choices.contains('otra');
    }
    if (conditions.containsKey(key)) return values[conditions[key]] == 'si';
    return true;
  }

  Future<void> _save({bool next = false}) async {
    if (saving || schema.isEmpty) return;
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
      if (next) {
        if (pending.isNotEmpty) {
          showMessage(context,
              'Avance guardado como borrador. Esta sección aún tiene campos pendientes.');
        }
        widget.onNext();
      } else {
        showMessage(context, 'Borrador guardado correctamente.');
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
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
        content: const ContigoText('Puedes guardar este borrador antes de regresar.'),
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

  Widget _catalogPicker(String key, String title, String catalogType) {
    final options = (catalogs[catalogType] as List?) ?? [];
    final selected = values[key]?.toString();
    final usable = options.whereType<Map>().toList();
    return DropdownButtonFormField<String>(
      key: ValueKey('${widget.code}_$key'),
      initialValue: usable.any((o) => o['codigo'].toString() == selected)
          ? selected
          : null,
      isExpanded: true,
      decoration: fieldDecoration(title),
      items: usable
          .map((o) => DropdownMenuItem<String>(
              value: o['codigo'].toString(),
              child: Text(o['etiqueta'].toString(),
                  overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) => setState(() {
        values[key] = v;
        dirty = true;
      }),
    );
  }

  Widget _buildField(String key, Map<String, dynamic> spec) {
    if (!_visible(key)) return const SizedBox.shrink();
    final label = fieldLabels[key] ?? key;
    final type = spec['type']?.toString();
    final options = spec['enum'] as List?;
    final catalog = spec['catalogo'];
    Widget child;
    if (catalog is String) {
      child = _catalogPicker(key, label, catalog);
    } else if (options != null) {
      final current = values[key]?.toString();
      child = DropdownButtonFormField<String>(
          key: ValueKey('${widget.code}_$key'),
          initialValue: options.contains(current) ? current : null,
          isExpanded: true,
          decoration: fieldDecoration(label),
          items: options
              .map((v) => DropdownMenuItem<String>(
                  value: v.toString(),
                  child: ContigoText(friendlyChoice(v.toString()))))
              .toList(),
          onChanged: (v) => setState(() {
                values[key] = v;
                dirty = true;
              }));
    } else if (type == 'array') {
      child = _arrayField(key, label, spec);
    } else {
      final isNumber = type == 'integer' || type == 'number';
      child = TextFormField(
        key: ValueKey('${widget.code}_${key}_$version'),
        initialValue: values[key]?.toString() ?? '',
        keyboardType: isNumber
            ? const TextInputType.numberWithOptions(decimal: true)
            : (key.toLowerCase().contains('fecha')
                ? TextInputType.datetime
                : TextInputType.multiline),
        maxLines: isNumber || key.toLowerCase().contains('fecha')
            ? 1
            : ([
                'diagnostico',
                'tratamientosPrevios',
                'preocupaciones',
                'actividadesIndependientes'
              ].contains(key)
                ? 3
                : 1),
        maxLength: (spec['maxLength'] as num?)?.toInt(),
        decoration: fieldDecoration(label),
        onChanged: (v) => setState(() {
          dirty = true;
          values[key] = isNumber
              ? (v.isEmpty ? null : num.tryParse(v.replaceAll(',', '.')))
              : v;
        }),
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
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ContigoText(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        ...options.map((o) => CheckboxListTile(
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
            )),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ContigoText(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      ...list.asMap().entries.map((entry) => Card(
              child: ListTile(
            title: Text((entry.value as Map).values.join(' · '),
                maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() {
                      dirty = true;
                      final changed =
                          List<dynamic>.from(values[key] as List? ?? []);
                      changed.removeAt(entry.key);
                      values[key] = changed;
                    })),
          ))),
      OutlinedButton.icon(
          onPressed: () => _addArrayObject(key, itemSpec),
          icon: const Icon(Icons.add),
          label: Text('${_tr('Agregar')} ${_tr(title).toLowerCase()}')),
    ]);
  }

  Future<void> _addArrayObject(
      String key, Map<String, dynamic> itemSpec) async {
    final fields = Map<String, dynamic>.from(itemSpec['properties'] as Map);
    final entries = <String, TextEditingController>{};
    final enums = <String, String?>{};
    for (final entry in fields.entries) {
      if ((entry.value as Map)['enum'] is List) {
        enums[entry.key] =
            ((entry.value as Map)['enum'] as List).first.toString();
      } else {
        entries[entry.key] = TextEditingController();
      }
    }
    final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) => AlertDialog(
                  title: Text('${_tr('Agregar')} '
                      '${(fieldLabels[key] != null ? _tr(fieldLabels[key]!) : _tr('Registro')).toLowerCase()}'),
                  content: SingleChildScrollView(
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: fields.entries.map((e) {
                            final choices = (e.value as Map)['enum'] as List?;
                            if (choices != null) {
                              return DropdownButtonFormField<String>(
                                  initialValue: enums[e.key],
                                  decoration: fieldDecoration(
                                      fieldLabels[e.key] ?? e.key),
                                  items: choices
                                      .map((v) => DropdownMenuItem<String>(
                                          value: v.toString(),
                                          child: ContigoText(
                                              friendlyChoice(v.toString()))))
                                      .toList(),
                                  onChanged: (v) =>
                                      setDialogState(() => enums[e.key] = v));
                            }
                            return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TextField(
                                    controller: entries[e.key],
                                    decoration: fieldDecoration(
                                        fieldLabels[e.key] ?? e.key)));
                          }).toList())),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const ContigoText('Cancelar')),
                    FilledButton(
                        onPressed: () {
                          final data = <String, dynamic>{};
                          for (final e in entries.entries) {
                            final value = e.value.text.trim();
                            if (value.isEmpty) continue;
                            final spec = fields[e.key] as Map;
                            final converted = parseMedicalFieldValue(
                                value, spec['type']?.toString());
                            if (converted == null) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                content: Text(
                                    '${_tr('Revisa el valor de')} ${_tr(fieldLabels[e.key] ?? e.key)}.'),
                              ));
                              return;
                            }
                            data[e.key] = converted;
                          }
                          for (final e in enums.entries) {
                            if (e.value != null) data[e.key] = e.value;
                          }
                          Navigator.pop(ctx, data);
                        },
                        child: const ContigoText('Agregar'))
                  ],
                )));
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
      canPop: !dirty && !saving,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !saving) _backSafely();
      },
      child: _localized(() => ContigoScaffold(
          title: 'Solicitud de atención',
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    MedicalPrototypeHeader(
                      step: widget.screenNumber - 12,
                      title: widget.label,
                      description: medicalDescriptions[widget.code] ??
                          _tr('Completa la información médica de tu hijo(a).'),
                      icon: medicalIcons[widget.code] ??
                          Icons.medical_information_outlined,
                    ),
                    const SizedBox(height: 12),
                    Text(
                        '${_tr('Estado')}: ${state == null ? _tr('Sin guardar') : _tr(followupSectionStatus(state))}. '
                        '${_tr('Puedes guardar un borrador en cualquier momento.')}',
                        style:
                            const TextStyle(color: ContigoColors.vinoOscuro)),
                    if (pending.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: ContigoPanel(
                          color: ContigoColors.amarillo,
                          child: Text(
                              '${_tr('Campos pendientes')}: ${pending.length}. '
                              '${_tr('Puedes continuar y completarlos después.')}'),
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (schema.isEmpty && error != null) ...[
                      ErrorNotice(error!),
                      OutlinedButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: const ContigoText('Reintentar carga')),
                    ],
                    if (schema.isNotEmpty)
                      ...Map<String, dynamic>.from(schema['properties'] as Map)
                          .entries
                          .map((e) => _buildField(e.key,
                              Map<String, dynamic>.from(e.value as Map))),
                    if (error != null && schema.isNotEmpty) ErrorNotice(error!),
                    if (saving) const LinearProgressIndicator(),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(
                          child: OutlinedButton(
                              onPressed: saving ? null : _backSafely,
                              child: const ContigoText('Atrás'))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: OutlinedButton(
                              onPressed: saving || schema.isEmpty
                                  ? null
                                  : () => _save(),
                              child: const ContigoText('Guardar borrador'))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: ElevatedButton(
                              onPressed: saving || schema.isEmpty
                                  ? null
                                  : () => _save(next: true),
                              child: const ContigoText('Siguiente'))),
                    ]),
                  ],
                ))));
}

class ProfessionalPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final VoidCallback onNext, onBack;

  /// Envía el PUT aunque no haya cambios. Lo usa la corrección de
  /// `profesional_salud`: el backend la resuelve cuando la familia guarda.
  final bool alwaysSave;
  const ProfessionalPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.onNext,
      required this.onBack,
      this.alwaysSave = false});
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
            '/catalogos/especialidad_medica?idioma=${ContigoLanguage.current.value}')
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
            email: email.text)) {
      setState(() => error = _tr(
          'Completa el nombre, la especialidad y el teléfono del profesional para continuar.'));
      return;
    }
    final payload = buildProfessionalPayload(
        name: name.text,
        speciality: speciality!,
        phone: phone.text,
        email: email.text,
        certificationDocumentId: certificationId);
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
          '/solicitudes/${widget.requestId}/profesional-salud', payload);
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

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Solicitud médica',
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(18), children: [
              MedicalPrototypeHeader(
                  step: 6,
                  stageLabel: 'Validación médica',
                  title: ContigoLanguage.translate(
                      'Profesional de salud y certificación'),
                  description: ContigoLanguage.translate(
                      'Datos del médico que conoce el caso y certificación médica.'),
                  icon: Icons.medical_services_outlined),
              const SizedBox(height: 14),
              const ContigoPanel(
                  color: ContigoColors.azul,
                  child: ContigoText(
                      'La certificación médica debe completarla o firmarla un profesional autorizado. '
                      'Se adjuntará como documento en la siguiente etapa; la familia no puede certificarla.')),
              const SizedBox(height: 10),
              const ContigoText(
                  'El nombre, la especialidad y el teléfono del profesional son obligatorios. '
                  'El equipo los necesita para revisar tu solicitud.',
                  style: TextStyle(
                      color: ContigoColors.vinoOscuro,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Form(
                  key: form,
                  autovalidateMode: attempted
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: Column(children: [
                    TextFormField(
                        key: const ValueKey('professional_name'),
                        controller: name,
                        maxLength: professionalNameMaxLength,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            fieldDecoration('Nombre del profesional *'),
                        validator: (v) =>
                            _translated(validateProfessionalName(v))),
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
                            .map((o) => DropdownMenuItem<String>(
                                value: o['codigo'].toString(),
                                child: Text(o['etiqueta'].toString())))
                            .toList(),
                        validator: (v) =>
                            _translated(validateProfessionalSpeciality(v)),
                        onChanged: (v) => setState(() => speciality = v)),
                    const SizedBox(height: 12),
                    TextFormField(
                        key: const ValueKey('professional_phone'),
                        controller: phone,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+\s().-]'))
                        ],
                        decoration: fieldDecoration('Teléfono de contacto *')
                            .copyWith(
                                helperMaxLines: 2,
                                helperText: ContigoLanguage.translate(
                                    'Honduras: 8 dígitos. Otro país: + y el código del país.')),
                        validator: (v) =>
                            _translated(validateProfessionalPhone(v))),
                    const SizedBox(height: 12),
                    TextFormField(
                        key: const ValueKey('professional_email'),
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        decoration:
                            fieldDecoration('Correo electrónico (opcional)'),
                        validator: (v) =>
                            _translated(validateProfessionalEmail(v))),
                  ])),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: saving || caseCode.isEmpty
                    ? null
                    : () async {
                        await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => DocumentsFlowPage(
                                    session: widget.session,
                                    requestId: widget.requestId,
                                    caseCode: caseCode)));
                        if (mounted) _load(keepInput: true);
                      },
                icon: const Icon(Icons.upload_file_outlined),
                label: const ContigoText(
                    'Adjuntar certificación médica en documentos'),
              ),
              if (error != null) ErrorNotice(error!),
              if (!loading && options.isEmpty)
                OutlinedButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const ContigoText(
                        'Reintentar carga de especialidades')),
              if (saving) const LinearProgressIndicator(),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: widget.onBack,
                        child: const ContigoText('Atrás'))),
                const SizedBox(width: 10),
                Expanded(
                    child: ElevatedButton(
                        onPressed:
                            saving || options.isEmpty ? null : () => _save(),
                        child: const ContigoText('Guardar y seguir'))),
              ]),
            ])));
}

class ConsentsPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final VoidCallback onNext, onBack;
  const ConsentsPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.onNext,
      required this.onBack});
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
            '/consentimientos/textos?idioma=${ContigoLanguage.current.value}'),
        widget.session.api.get('/solicitudes/${widget.requestId}')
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
          error = e.toString();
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
                      child: SelectableText(text['cuerpo']?.toString() ?? ''))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const ContigoText('Cerrar')),
                ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const ContigoText('He leído el texto completo'))
              ],
            ));
    if (canDecide != true) return;
    try {
      await widget.session.api.post('/consentimientos/textos/$id/abierto',
          {'solicitudId': widget.requestId});
      if (!mounted) return;
      final decision = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: const ContigoText('¿Cuál es tu decisión?'),
                content: const ContigoText(
                    'Tu decisión se guardará. No se genera ninguna firma digital.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const ContigoText('Cancelar')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, 'no_acepta'),
                      child: const ContigoText('No acepto')),
                  ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, 'acepta'),
                      child: const ContigoText('Acepto')),
                ],
              ));
      if (decision == null) return;
      setState(() {
        saving = true;
        error = null;
      });
      await widget.session.api.put(
          '/solicitudes/${widget.requestId}/consentimientos/${text['tipo']}',
          {'decision': decision, 'textoId': id});
      await _load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Consentimientos',
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(18), children: [
              const MedicalPrototypeHeader(
                  step: 6,
                  stageLabel: 'Consentimientos',
                  title: 'Consentimientos',
                  description:
                      'Revisa y decide sobre las autorizaciones requeridas para la solicitud.',
                  icon: Icons.fact_check_outlined),
              const SizedBox(height: 10),
              const ContigoPanel(
                  color: ContigoColors.amarillo,
                  child: ContigoText('Lee cada documento oficial antes de decidir. '
                      'Puedes rechazar el uso de imágenes para marketing sin afectar la evaluación médica. '
                      'Las firmas requeridas permanecen pendientes hasta que se validen los documentos firmados.')),
              const SizedBox(height: 14),
              ...texts.whereType<Map>().map((t) {
                final current =
                    saved.whereType<Map>().where((s) => s['tipo'] == t['tipo']);
                final status =
                    current.isNotEmpty ? current.first : <String, dynamic>{};
                final decision = status['decision']?.toString();
                return Card(
                    child: ListTile(
                  title: Text(t['titulo']?.toString() ?? t['tipo'].toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(decision == null
                      ? _tr('Pendiente de decisión')
                      : '${decision == 'acepta' ? _tr('Aceptado') : _tr('No aceptado')} · '
                          '${status['firmaPendiente'] == true ? _tr('Firma pendiente') : _tr('Decisión registrada')}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: saving ? null : () => _openText(t),
                ));
              }),
              if (error != null) ErrorNotice(error!),
              if (texts.isEmpty) ...[
                const ContigoText(
                    'No se pudieron cargar los consentimientos oficiales.'),
                OutlinedButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const ContigoText('Reintentar carga')),
              ],
              if (saving) const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: widget.onBack, child: const ContigoText('Atrás'))),
                const SizedBox(width: 10),
                Expanded(
                    child: ElevatedButton(
                        onPressed:
                            saving || texts.isEmpty ? null : widget.onNext,
                        child: const ContigoText('Ver resumen'))),
              ]),
            ])));
}

class MedicalSummaryPage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode;
  final VoidCallback onBack;
  final ValueChanged<int> onEditStep;
  const MedicalSummaryPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.caseCode,
      required this.onBack,
      required this.onEditStep});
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
      final result =
          await widget.session.api.get('/solicitudes/${widget.requestId}');
      if (mounted) {
        setState(() {
          summary = result;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = summary as Map?;
    return _localized(() => ContigoScaffold(
        title: 'Resumen médico',
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const MedicalSummaryHeader(),
            const SizedBox(height: 12),
            if (data == null && error == null) const LinearProgressIndicator(),
            if (data != null) ...[
              ContigoPanel(
                  color: ContigoColors.rosa,
                  child: Text(
                      '${data['paciente']?['nombreCompleto'] ?? _tr('Paciente')} · '
                      '${_tr('Caso')}: ${data['codigo'] ?? widget.caseCode}')),
              const SizedBox(height: 14),
              ...(data['secciones'] as List? ?? []).whereType<Map>().map((s) =>
                  Card(
                      child: ListTile(
                          leading: Icon(
                              s['estado'] == 'completa'
                                  ? Icons.check_circle
                                  : Icons.info_outline,
                              color: s['estado'] == 'completa'
                                  ? ContigoColors.verde
                                  : ContigoColors.vino),
                          title: Text(s['titulo']?.toString() ??
                              s['codigo'].toString()),
                          subtitle: Text(s['estado'] == null
                              ? _tr('Pendiente')
                              : _tr(followupSectionStatus(s['estado']))),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            final index = medicalSections.indexWhere(
                                (item) => item.$1 == s['codigo']?.toString());
                            if (index >= 0) widget.onEditStep(index);
                          }))),
              Card(
                  child: ListTile(
                leading: Icon(
                    data['profesional']?['estado'] == 'completa'
                        ? Icons.check_circle
                        : Icons.info_outline,
                    color: data['profesional']?['estado'] == 'completa'
                        ? ContigoColors.verde
                        : ContigoColors.vino),
                title: const ContigoText('Profesional de salud'),
                subtitle: Text(data['profesional']?['estado'] == null
                    ? _tr('Pendiente')
                    : _tr(followupSectionStatus(data['profesional']?['estado']))),
                onTap: () => widget.onEditStep(6),
              )),
              Card(
                  child: ListTile(
                leading: const Icon(Icons.fact_check_outlined,
                    color: ContigoColors.vino),
                title: const ContigoText('Consentimientos'),
                subtitle: Text(
                    '${_tr('Decisiones registradas')}: '
                    '${(data['consentimientos'] as List? ?? []).whereType<Map>().where((c) => c['decision'] != null).length}'),
                onTap: () => widget.onEditStep(7),
              )),
              const SizedBox(height: 10),
              Text(
                  '${_tr('Requisitos pendientes')}: ${(data['faltantes'] as List? ?? []).length}'),
            ],
            if (error != null) ...[
              ErrorNotice(error!),
              OutlinedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: const ContigoText('Reintentar carga')),
            ],
            const SizedBox(height: 16),
            OutlinedButton(
                onPressed: () => widget.onEditStep(0),
                child: const ContigoText('Editar información')),
            const SizedBox(height: 10),
            OutlinedButton(
                onPressed: () => showMessage(context,
                    'Los borradores se guardan en cada sección. Puedes continuar después.'),
                child: const ContigoText('Guardar borrador')),
            const SizedBox(height: 10),
            OutlinedButton(
                onPressed: _load, child: const ContigoText('Actualizar resumen')),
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
                                caseCode: widget.caseCode))),
                child: const ContigoText('Continuar a documentos')),
          ],
        )));
  }
}
