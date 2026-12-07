import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'admin_route_payloads.dart';
import 'admin_ui_shared.dart';

/// Reglas de ruta versionadas: `GET`/`POST /admin/reglas-ruta`,
/// `PATCH /admin/reglas-ruta/:id` y `POST /admin/reglas-ruta/versiones/:version/activar`.
/// Las reglas solo sugieren una ruta; una persona decide.
class AdminRouteRulesPage extends StatefulWidget {
  final Session session;
  const AdminRouteRulesPage({super.key, required this.session});
  @override
  State<AdminRouteRulesPage> createState() => _AdminRouteRulesPageState();
}

class _AdminRouteRulesPageState extends State<AdminRouteRulesPage> {
  late Future<dynamic> _future;
  int? _version;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load([int? version]) {
    if (version != null) _version = version;
    _future = widget.session.api.get(
      '/admin/reglas-ruta${_version == null ? '' : '?version=$_version'}',
    );
    if (mounted) setState(() {});
  }

  List<String> _facts(Map<String, dynamic> data) =>
      data['hechosDisponibles'] is List
      ? (data['hechosDisponibles'] as List).map((h) => '$h').toList()
      : adminDefaultRuleFacts;

  Future<void> _openRule(
    Map<String, dynamic> data, {
    Map<String, dynamic>? rule,
    int? version,
    bool readOnly = false,
  }) async {
    final saved = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminRouteRuleFormPage(
          session: widget.session,
          version: version ?? (rule?['version'] as num?)?.toInt() ?? 1,
          facts: _facts(data),
          rule: rule,
          readOnly: readOnly,
        ),
      ),
    );
    if (saved != null && mounted) {
      showMessage(context, 'Regla guardada');
      _load(saved);
    }
  }

  Future<void> _activate(int version, int? current) async {
    final ok = await adminConfirm(
      context,
      title: _versionLabel(version),
      body: [
        adminTr(
          'Las sugerencias de ruta nuevas usarán las reglas de esta versión.',
        ),
        if (current != null)
          '${adminTr('Deja de usarse la versión activa')}: $current.',
        adminTr('Las evaluaciones ya registradas no cambian. ¿Activar?'),
      ].join(' '),
      confirm: 'Activar',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final data = await widget.session.api.post(
        '/admin/reglas-ruta/versiones/$version/activar',
        {},
      );
      if (!mounted) return;
      _version = version;
      _future = Future.value(data);
      showMessage(context, 'Versión activada');
    } catch (e) {
      if (mounted) adminShowError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(Map<String, dynamic> data, int next) async {
    final rules = adminRows(data['reglas']);
    final ok = await adminConfirm(
      context,
      title: 'Copiar en una versión nueva',
      body:
          '${_versionLabel(next)} · ${adminTr('Reglas')}: ${rules.length}\n'
          '${adminTr('Se copian todas las reglas de esta versión. La versión nueva queda inactiva hasta que la actives. ¿Continuar?')}',
      confirm: 'Copiar',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    var copied = 0;
    try {
      for (final rule in rules) {
        await widget.session.api.post(
          '/admin/reglas-ruta',
          adminRuleCopyPayload(rule, next),
        );
        copied++;
      }
      if (mounted) showMessage(context, 'Versión copiada');
    } catch (e) {
      if (mounted) {
        adminShowError(context, e);
        showMessage(
          context,
          '${adminTr('Reglas copiadas')}: $copied / ${rules.length}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (copied > 0) _load(next);
      }
    }
  }

  String _versionLabel(int version) => '${adminTr('Versión')} $version';

  Widget _ruleCard(
    Map<String, dynamic> data,
    Map<String, dynamic> rule, {
    required bool locked,
  }) {
    final route = '${rule['rutaSugerida']}';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: ContigoColors.rosa,
          child: Text(
            '${rule['prioridad']}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: ContigoColors.vinoOscuro,
            ),
          ),
        ),
        title: Text('${rule['nombre']}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${adminTr('Sugiere')}: '
              '${adminTr(adminRouteLabels[route] ?? route)}',
            ),
            Text(
              '${adminEnglish ? rule['motivoEn'] : rule['motivoEs']}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              jsonEncode(rule['condicion']),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ],
        ),
        trailing: Icon(locked ? Icons.lock_outline : Icons.edit_outlined),
        onTap: () => _openRule(data, rule: rule, readOnly: locked),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: adminTr('Reglas de ruta'),
    actions: [
      IconButton(
        onPressed: _busy ? null : _load,
        tooltip: adminTr('Actualizar'),
        icon: const Icon(Icons.refresh),
      ),
    ],
    child: FutureBuilder<dynamic>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return AdminLoadError(snap.error!, _load);
        final data = adminMap(snap.data);
        final versions = adminRows(data['versiones']);
        final selected = (data['version'] as num?)?.toInt();
        final summary = versions.firstWhere(
          (v) => v['version'] == selected,
          orElse: () => <String, dynamic>{},
        );
        final used = summary['usada'] == true;
        final active = summary['activa'] == true;
        final rules = adminRows(data['reglas']);
        final next = adminNextRuleVersion(versions);
        final current = versions
            .where((v) => v['activa'] == true)
            .map((v) => (v['version'] as num).toInt())
            .firstOrNull;
        return RefreshIndicator(
          onRefresh: () async {
            _load();
            await _future;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              FamilyStepHeader(
                screen: 54,
                title: adminTr('Reglas de ruta'),
                subtitle: adminTr(
                  'Criterios que sugieren atender en Honduras o derivar al exterior. Las reglas solo sugieren: una persona decide la ruta.',
                ),
                icon: Icons.alt_route_outlined,
              ),
              const SizedBox(height: 12),
              if (versions.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final v in versions)
                      ChoiceChip(
                        avatar: Icon(
                          v['activa'] == true
                              ? Icons.check_circle
                              : v['usada'] == true
                              ? Icons.lock_outline
                              : Icons.edit_note,
                          size: 18,
                          color: ContigoColors.vino,
                        ),
                        label: Text(
                          _versionLabel((v['version'] as num).toInt()),
                        ),
                        selected: v['version'] == selected,
                        onSelected: _busy
                            ? null
                            : (_) => _load((v['version'] as num).toInt()),
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              if (selected == null)
                const ContigoPanel(
                  color: ContigoColors.azul,
                  child: ContigoText(
                    'Todavía no hay reglas. Sin reglas activas, todas las sugerencias quedan "Por evaluar".',
                  ),
                )
              else
                ContigoPanel(
                  color: used ? ContigoColors.amarillo : ContigoColors.azul,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        children: [
                          Text(
                            _versionLabel(selected),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          AdminBadge(
                            active ? 'Activa' : 'Inactiva',
                            color: active
                                ? const Color(0xFFEAF6E8)
                                : ContigoColors.rosa,
                          ),
                          if (used)
                            const AdminBadge(
                              'Usada en evaluaciones',
                              color: Colors.white,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ContigoText(
                        used
                            ? 'Esta versión ya se usó en evaluaciones y no se puede modificar. Para cambiar criterios, cópiala en una versión nueva, ajústala y actívala.'
                            : active
                            ? 'Las sugerencias nuevas usan esta versión. Puedes editarla mientras ninguna evaluación la use.'
                            : 'Esta versión no está activa: sus reglas no se usan hasta activarla.',
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (!used)
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _openRule(data, version: selected ?? 1),
                      icon: const Icon(Icons.add),
                      label: const ContigoText('Agregar regla'),
                    ),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _openRule(data, version: next),
                    icon: const Icon(Icons.post_add),
                    label: Text('${adminTr('Nueva versión')} ($next)'),
                  ),
                  if (rules.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _copy(data, next),
                      icon: const Icon(Icons.copy_all_outlined),
                      label: const ContigoText('Copiar en una versión nueva'),
                    ),
                  if (selected != null && !active && rules.isNotEmpty)
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _activate(selected, current),
                      icon: const Icon(Icons.play_circle_outline),
                      label: const ContigoText('Activar esta versión'),
                    ),
                ],
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
              const SizedBox(height: 8),
              if (selected != null && rules.isEmpty)
                const ContigoPanel(
                  color: ContigoColors.rosa,
                  child: ContigoText('Esta versión no tiene reglas.'),
                ),
              ...rules.map((r) => _ruleCard(data, r, locked: used)),
            ],
          ),
        );
      },
    ),
  );
}

/// Crear, editar o ver una regla. Devuelve la versión de la regla guardada.
class AdminRouteRuleFormPage extends StatefulWidget {
  final Session session;
  final int version;
  final List<String> facts;
  final Map<String, dynamic>? rule;
  final bool readOnly;
  const AdminRouteRuleFormPage({
    super.key,
    required this.session,
    required this.version,
    required this.facts,
    this.rule,
    this.readOnly = false,
  });
  @override
  State<AdminRouteRuleFormPage> createState() => _AdminRouteRuleFormPageState();
}

class _AdminRouteRuleFormPageState extends State<AdminRouteRuleFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _priority, _motiveEs, _motiveEn;
  late final TextEditingController _condition;
  late String _route;
  bool _saving = false;
  String? _conditionError;
  String? _conditionDetail;
  String? _error;

  Map<String, dynamic>? get _original => widget.rule;
  bool get _isNew => _original == null;
  bool get _locked => widget.readOnly || _saving;

  @override
  void initState() {
    super.initState();
    final r = _original ?? const <String, dynamic>{};
    _name = TextEditingController(text: '${r['nombre'] ?? ''}');
    _priority = TextEditingController(text: '${r['prioridad'] ?? 100}');
    _motiveEs = TextEditingController(text: '${r['motivoEs'] ?? ''}');
    _motiveEn = TextEditingController(text: '${r['motivoEn'] ?? ''}');
    _condition = TextEditingController(
      text: r['condicion'] == null
          ? '{\n  ">": [{"var": "proveedoresLocalesEnDepartamento"}, 0]\n}'
          : adminPrettyCondition(r['condicion']),
    );
    _route = adminSuggestedRoutes.contains(r['rutaSugerida'])
        ? '${r['rutaSugerida']}'
        : 'POR_EVALUAR';
  }

  @override
  void dispose() {
    for (final c in [_name, _priority, _motiveEs, _motiveEn, _condition]) {
      c.dispose();
    }
    super.dispose();
  }

  AdminConditionResult _checkCondition({bool format = false}) {
    final result = adminParseRuleCondition(_condition.text, widget.facts);
    setState(() {
      _conditionError = result.error;
      _conditionDetail = result.detalle;
      if (format && result.ok) {
        _condition.text = adminPrettyCondition(result.condicion);
      }
    });
    return result;
  }

  /// Inserta `{"var": "hecho"}` donde está el cursor.
  void _insertFact(String fact) {
    final snippet = '{"var": "$fact"}';
    final text = _condition.text;
    final sel = _condition.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    _condition.value = TextEditingValue(
      text: text.replaceRange(start, end, snippet),
      selection: TextSelection.collapsed(offset: start + snippet.length),
    );
  }

  Future<void> _save() async {
    setState(() => _error = null);
    final fieldsOk = _form.currentState!.validate();
    final condition = _checkCondition();
    if (!fieldsOk || !condition.ok) return;
    final body = adminRuleCreatePayload(
      version: widget.version,
      nombre: _name.text,
      prioridad: adminParseInt(_priority.text, 0, 10000)!,
      condicion: condition.condicion!,
      rutaSugerida: _route,
      motivoEs: _motiveEs.text,
      motivoEn: _motiveEn.text,
    );
    setState(() => _saving = true);
    try {
      if (_isNew) {
        await widget.session.api.post('/admin/reglas-ruta', body);
      } else {
        final payload = adminRulePatchPayload(_original!, body);
        if (payload.isEmpty) {
          setState(() => _saving = false);
          showMessage(context, 'No hay cambios para guardar');
          return;
        }
        await widget.session.api.patch(
          '/admin/reglas-ruta/${_original!['id']}',
          payload,
        );
      }
      if (mounted) Navigator.pop(context, widget.version);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = adminErrorText(e);
        });
      }
    }
  }

  String? _tr(String? message) => message == null ? null : adminTr(message);

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: adminTr(
      widget.readOnly
          ? 'Ver regla'
          : _isNew
          ? 'Nueva regla'
          : 'Editar regla',
    ),
    child: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ContigoPanel(
            color: widget.readOnly
                ? ContigoColors.amarillo
                : ContigoColors.azul,
            child: Text(
              widget.readOnly
                  ? '${adminTr('Versión')} ${widget.version} · ${adminTr('Usada en evaluaciones: solo lectura.')}'
                  : '${adminTr('Versión')} ${widget.version} · ${adminTr('La regla solo sugiere una ruta; una persona decide.')}',
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _name,
            enabled: !_locked,
            decoration: fieldDecoration('Nombre interno'),
            validator: (v) => _tr(adminValidateRuleName(v)),
          ),
          TextFormField(
            controller: _priority,
            enabled: !_locked,
            keyboardType: TextInputType.number,
            decoration: fieldDecoration('Prioridad (menor se evalúa primero)'),
            validator: (v) => _tr(adminValidateRulePriority(v)),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _route,
            isExpanded: true,
            decoration: fieldDecoration('Ruta sugerida'),
            items: [
              for (final r in adminSuggestedRoutes)
                DropdownMenuItem(
                  value: r,
                  child: ContigoText(adminRouteLabels[r] ?? r),
                ),
            ],
            onChanged: _locked
                ? null
                : (v) => setState(() => _route = v ?? _route),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _motiveEs,
            enabled: !_locked,
            maxLines: 2,
            maxLength: 1000,
            decoration: fieldDecoration('Motivo en español'),
            validator: (v) => _tr(adminValidateRuleMotive(v)),
          ),
          TextFormField(
            controller: _motiveEn,
            enabled: !_locked,
            maxLines: 2,
            maxLength: 1000,
            decoration: fieldDecoration('Motivo en inglés'),
            validator: (v) => _tr(adminValidateRuleMotive(v)),
          ),
          const SizedBox(height: 6),
          const ContigoText(
            'Condición (JSON Logic)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const ContigoText(
            'Solo puede usar los hechos disponibles, nunca texto clínico libre. Ejemplo: {"in": ["pie_zambo", {"var": "tiposAtencion"}]}',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _condition,
            enabled: !_locked,
            minLines: 6,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          if (_conditionError != null)
            AdminInlineError(_conditionError!, detail: _conditionDetail),
          if (!widget.readOnly) ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _saving ? null : () => _checkCondition(format: true),
                icon: const Icon(Icons.data_object),
                label: const ContigoText('Validar y dar formato'),
              ),
            ),
            const ContigoText(
              'Hechos disponibles (toca para insertar)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final fact in widget.facts)
                  ActionChip(
                    label: Text(
                      fact,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                    onPressed: _saving ? null : () => _insertFact(fact),
                  ),
              ],
            ),
          ],
          if (_error != null) ErrorNotice(_error!),
          const SizedBox(height: 12),
          if (_saving) const LinearProgressIndicator(),
          if (!widget.readOnly)
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: const ContigoText('Guardar'),
            ),
        ],
      ),
    ),
  );
}
