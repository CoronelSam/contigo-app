import 'package:material_ui/material_ui.dart';

import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'admin_config_values.dart';
import 'admin_route_payloads.dart';
import 'admin_ui_shared.dart';

/// Pantalla 54 · Requisitos por ruta: qué documentos pide cada etapa o ruta.
/// `GET`/`POST /admin/requisitos-ruta` y `PATCH /admin/requisitos-ruta/:id`.
class AdminRouteRequirementsPage extends StatefulWidget {
  final Session session;
  const AdminRouteRequirementsPage({super.key, required this.session});
  @override
  State<AdminRouteRequirementsPage> createState() =>
      _AdminRouteRequirementsPageState();
}

class _AdminRouteRequirementsPageState
    extends State<AdminRouteRequirementsPage> {
  late Future<dynamic> _future;
  String? _route;
  bool _showInactive = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.session.api.get('/admin/requisitos-ruta');
    if (mounted) setState(() {});
  }

  Future<void> _open([Map<String, dynamic>? requirement]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _RequirementDialog(
        session: widget.session,
        requirement: requirement,
        initialRoute: _route,
      ),
    );
    if (saved == true && mounted) {
      showMessage(context, 'Requisitos actualizados');
      _load();
    }
  }

  String _documentName(Map<String, dynamic> row) {
    final type = adminMap(row['tipoDocumento']);
    return '${(adminEnglish ? type['nombreEn'] : type['nombreEs']) ?? type['codigo'] ?? ''}';
  }

  Widget _card(Map<String, dynamic> row) {
    final active = row['activo'] != false;
    final typeActive = adminMap(row['tipoDocumento'])['activo'] != false;
    final sections =
        (row['cubiertoPorSecciones'] is List
                ? row['cubiertoPorSecciones'] as List
                : const [])
            .map((s) => adminTr(adminCodeLabel('$s')))
            .join(', ');
    return Card(
      child: ListTile(
        leading: Icon(
          active ? Icons.description_outlined : Icons.block_outlined,
          color: ContigoColors.vino,
        ),
        title: Text(_documentName(row)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${adminTr(row['obligatorio'] == false ? 'Opcional' : 'Obligatorio')}'
              ' · ${adminTr('Orden')} ${row['orden'] ?? 0}',
            ),
            if (sections.isNotEmpty)
              Text('${adminTr('Cubierto por las secciones')}: $sections'),
            if (!active || !typeActive)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 6,
                  children: [
                    if (!active)
                      const AdminBadge('Inactivo', color: ContigoColors.rosa),
                    if (!typeActive)
                      const AdminBadge(
                        'Tipo de documento inactivo',
                        color: ContigoColors.amarillo,
                      ),
                  ],
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => _open(row),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: adminTr('Requisitos por ruta'),
    actions: [
      IconButton(
        onPressed: _load,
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
        final rows = adminRows(
          snap.data,
        ).where((r) => _showInactive || r['activo'] != false).toList();
        final routes = _route == null
            ? adminRequirementRoutes
            : <String>[_route!];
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
                title: adminTr('Requisitos por ruta'),
                subtitle: adminTr(
                  'Documentos que se piden en la evaluación y en cada ruta. Desactivar un requisito no cambia los documentos ya capturados.',
                ),
                icon: Icons.checklist_outlined,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: const ContigoText('Todas'),
                    selected: _route == null,
                    onSelected: (_) => setState(() => _route = null),
                  ),
                  for (final r in adminRequirementRoutes)
                    ChoiceChip(
                      label: ContigoText(adminRouteLabels[r] ?? r),
                      selected: _route == r,
                      onSelected: (_) => setState(() => _route = r),
                    ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const ContigoText('Mostrar inactivos'),
                value: _showInactive,
                onChanged: (v) => setState(() => _showInactive = v),
              ),
              FilledButton.icon(
                onPressed: () => _open(),
                icon: const Icon(Icons.add),
                label: const ContigoText('Agregar requisito'),
              ),
              const SizedBox(height: 8),
              for (final route in routes) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 4),
                  child: ContigoText(
                    adminRouteLabels[route] ?? route,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: ContigoColors.vino,
                    ),
                  ),
                ),
                if (!rows.any((r) => r['ruta'] == route))
                  const ContigoPanel(
                    color: ContigoColors.azul,
                    child: ContigoText(
                      'Esta ruta no pide documentos por ahora.',
                    ),
                  ),
                ...rows.where((r) => r['ruta'] == route).map(_card),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _RequirementDialog extends StatefulWidget {
  final Session session;
  final Map<String, dynamic>? requirement;
  final String? initialRoute;
  const _RequirementDialog({
    required this.session,
    this.requirement,
    this.initialRoute,
  });
  @override
  State<_RequirementDialog> createState() => _RequirementDialogState();
}

class _RequirementDialogState extends State<_RequirementDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _order;
  late String _route;
  String? _typeId;
  late bool _mandatory;
  late bool _active;
  late Set<String> _sections;
  Future<dynamic>? _types;
  bool _saving = false;
  String? _error;

  bool get _isNew => widget.requirement == null;

  @override
  void initState() {
    super.initState();
    final r = widget.requirement ?? const <String, dynamic>{};
    _order = TextEditingController(text: '${r['orden'] ?? 0}');
    _route =
        '${r['ruta'] ?? widget.initialRoute ?? adminRequirementRoutes.first}';
    _mandatory = r['obligatorio'] != false;
    _active = r['activo'] != false;
    _sections = {
      ...(r['cubiertoPorSecciones'] is List
              ? r['cubiertoPorSecciones'] as List
              : const [])
          .map((s) => '$s'),
    };
    if (_isNew) {
      _types = widget.session.api.get('/admin/tipos-documento?activo=true');
    }
  }

  @override
  void dispose() {
    _order.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final order = adminParseInt(_order.text, 0, 1000)!;
    final sections = adminNormalizeSections(_sections, adminFormSections);
    setState(() => _error = null);
    try {
      if (_isNew) {
        if (_typeId == null) return;
        setState(() => _saving = true);
        await widget.session.api.post(
          '/admin/requisitos-ruta',
          adminRequirementCreatePayload(
            ruta: _route,
            tipoDocumentoId: _typeId!,
            obligatorio: _mandatory,
            orden: order,
            secciones: sections,
          ),
        );
      } else {
        final original = widget.requirement!;
        final payload = adminRequirementPatchPayload(
          original,
          obligatorio: _mandatory,
          orden: order,
          secciones: sections,
          activo: _active,
        );
        if (payload.isEmpty) {
          Navigator.pop(context, false);
          return;
        }
        if (payload['activo'] == false &&
            !await adminConfirm(
              context,
              title: 'Desactivar requisito',
              body:
                  'Desde ahora este documento no se pedirá en esta ruta. Los documentos ya capturados no cambian. ¿Continuar?',
              confirm: 'Desactivar',
            )) {
          return;
        }
        if (!mounted) return;
        setState(() => _saving = true);
        await widget.session.api.patch(
          '/admin/requisitos-ruta/${original['id']}',
          payload,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = adminErrorText(e);
        });
      }
    }
  }

  Widget _typeField() => FutureBuilder<dynamic>(
    future: _types,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      if (snap.hasError) return ErrorNotice(adminErrorText(snap.error!));
      final types = adminRows(snap.data);
      return DropdownButtonFormField<String>(
        initialValue: _typeId,
        isExpanded: true,
        decoration: fieldDecoration('Tipo de documento'),
        items: [
          for (final t in types)
            DropdownMenuItem(
              value: '${t['id']}',
              child: Text(
                '${(adminEnglish ? t['nombreEn'] : t['nombreEs']) ?? t['codigo']}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        validator: (v) => v == null ? adminTr('Elige un tipo') : null,
        onChanged: _saving ? null : (v) => setState(() => _typeId = v),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final r = widget.requirement;
    final type = adminMap(r?['tipoDocumento']);
    return AlertDialog(
      title: ContigoText(_isNew ? 'Agregar requisito' : 'Editar requisito'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isNew) ...[
                DropdownButtonFormField<String>(
                  initialValue: _route,
                  isExpanded: true,
                  decoration: fieldDecoration('Ruta o etapa'),
                  items: [
                    for (final route in adminRequirementRoutes)
                      DropdownMenuItem(
                        value: route,
                        child: ContigoText(adminRouteLabels[route] ?? route),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _route = v ?? _route),
                ),
                const SizedBox(height: 8),
                _typeField(),
              ] else ...[
                Text(
                  '${(adminEnglish ? type['nombreEn'] : type['nombreEs']) ?? type['codigo'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  adminTr(adminRouteLabels['${r?['ruta']}'] ?? '${r?['ruta']}'),
                ),
                const SizedBox(height: 4),
                const ContigoText(
                  'La ruta y el tipo de documento no cambian. Para otro documento, agrega un requisito nuevo.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const ContigoText('Obligatorio'),
                value: _mandatory,
                onChanged: _saving
                    ? null
                    : (v) => setState(() => _mandatory = v),
              ),
              TextFormField(
                controller: _order,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                decoration: fieldDecoration('Orden en la lista'),
                validator: (v) => adminParseInt(v ?? '', 0, 1000) == null
                    ? adminTr('Escribe un número de 0 a 1000')
                    : null,
              ),
              const SizedBox(height: 12),
              const ContigoText(
                'Secciones que cubren este documento',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const ContigoText(
                'Si la familia completa estas secciones en la app, el documento cuenta como entregado.',
                style: TextStyle(fontSize: 12),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final s in adminFormSections)
                    FilterChip(
                      label: ContigoText(adminCodeLabel(s)),
                      selected: _sections.contains(s),
                      onSelected: _saving
                          ? null
                          : (on) => setState(
                              () => on ? _sections.add(s) : _sections.remove(s),
                            ),
                    ),
                ],
              ),
              if (!_isNew)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const ContigoText('Requisito activo'),
                  value: _active,
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _active = v),
                ),
              if (_error != null) ErrorNotice(_error!),
              if (_saving) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const ContigoText('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const ContigoText('Guardar'),
        ),
      ],
    );
  }
}
