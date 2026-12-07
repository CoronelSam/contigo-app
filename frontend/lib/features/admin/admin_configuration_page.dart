import 'package:material_ui/material_ui.dart';

import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'admin_config_values.dart';
import 'admin_route_payloads.dart';
import 'admin_ui_shared.dart';

/// Configuración del sistema: `GET /admin/configuracion` y
/// `PATCH /admin/configuracion/:clave` con `{ valor }`.
class AdminConfigurationPage extends StatefulWidget {
  final Session session;
  const AdminConfigurationPage({super.key, required this.session});
  @override
  State<AdminConfigurationPage> createState() => _AdminConfigurationPageState();
}

class _AdminConfigurationPageState extends State<AdminConfigurationPage> {
  late Future<dynamic> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.session.api.get('/admin/configuracion');
    if (mounted) setState(() {});
  }

  Future<void> _open(Map<String, dynamic> item) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AdminConfigEditorPage(session: widget.session, item: item),
      ),
    );
    if (saved == true && mounted) {
      showMessage(context, 'Configuración guardada');
      _load();
    }
  }

  Widget _card(Map<String, dynamic> item) {
    final clave = '${item['clave']}';
    final spec = adminConfigSpecFor(clave, item['valor']);
    final author = adminMap(item['actualizadoPor'])['nombre'];
    final date = adminDateTime(item['actualizadoEn']);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.tune, color: ContigoColors.vino),
        title: ContigoText(spec.etiqueta),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              clave,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
            const SizedBox(height: 2),
            Text(
              adminConfigPreview(spec, item['valor'], tr: adminTr),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (author != null)
              Text(
                '${adminTr('Último cambio')}: $author · $date',
                style: const TextStyle(fontSize: 11),
              ),
          ],
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => _open(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: adminTr('Configuración del sistema'),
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
        final items = adminRows(snap.data);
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
                title: adminTr('Configuración del sistema'),
                subtitle: adminTr(
                  'Reglas que la organización puede cambiar sin publicar una versión nueva. Cada cambio queda en la bitácora con el valor anterior.',
                ),
                icon: Icons.settings_outlined,
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const ContigoPanel(
                  color: ContigoColors.azul,
                  child: ContigoText(
                    'No hay claves de configuración disponibles.',
                  ),
                ),
              ...items.map(_card),
            ],
          ),
        );
      },
    ),
  );
}

/// Edita una clave según su tipo y valida antes de enviar.
class AdminConfigEditorPage extends StatefulWidget {
  final Session session;
  final Map<String, dynamic> item;
  const AdminConfigEditorPage({
    super.key,
    required this.session,
    required this.item,
  });
  @override
  State<AdminConfigEditorPage> createState() => _AdminConfigEditorPageState();
}

class _AdminConfigEditorPageState extends State<AdminConfigEditorPage> {
  late final AdminConfigSpec _spec;
  late final TextEditingController _text;
  late bool _flag;
  late Set<String> _selected;
  bool _saving = false;
  String? _error;
  String? _detail;

  String get _clave => '${widget.item['clave']}';
  dynamic get _current => widget.item['valor'];

  @override
  void initState() {
    super.initState();
    _spec = adminConfigSpecFor(_clave, _current);
    _text = TextEditingController(text: adminConfigToText(_spec, _current));
    _flag = _current == true;
    _selected = {
      ...(_current is List ? _current as List : const []).map((v) => '$v'),
    };
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  dynamic get _input {
    switch (_spec.kind) {
      case AdminConfigKind.booleano:
        return _flag;
      case AdminConfigKind.lista:
        return _spec.opciones == null ? _text.text : _selected.toList();
      default:
        return _text.text;
    }
  }

  void _format() {
    final result = adminParseConfigValue(_spec, _text.text);
    setState(() {
      _error = result.error;
      _detail = result.detalle;
      if (result.ok) _text.text = adminConfigToText(_spec, result.valor);
    });
  }

  Future<void> _save() async {
    final result = adminParseConfigValue(_spec, _input);
    setState(() {
      _error = result.error;
      _detail = result.detalle;
    });
    if (!result.ok) return;
    if (_current != null && adminSameJson(_current, result.valor)) {
      showMessage(context, 'No hay cambios para guardar');
      return;
    }
    if (!await adminConfirm(
      context,
      title: 'Guardar configuración',
      body:
          'El cambio se aplica de inmediato para todos los usuarios. ¿Guardar?',
      confirm: 'Guardar',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      await widget.session.api.patch(
        '/admin/configuracion/${Uri.encodeComponent(_clave)}',
        {'valor': result.valor},
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = adminErrorText(e);
          _detail = null;
        });
      }
    }
  }

  Widget _editor() {
    switch (_spec.kind) {
      case AdminConfigKind.booleano:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: ContigoText(_flag ? 'Activado' : 'Desactivado'),
          value: _flag,
          onChanged: _saving ? null : (v) => setState(() => _flag = v),
        );
      case AdminConfigKind.numero:
        return TextField(
          controller: _text,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: fieldDecoration('Valor numérico'),
        );
      case AdminConfigKind.texto:
        return TextField(
          controller: _text,
          enabled: !_saving,
          maxLines: null,
          decoration: fieldDecoration('Valor'),
        );
      case AdminConfigKind.lista:
        final options = _spec.opciones;
        if (options == null) {
          return TextField(
            controller: _text,
            enabled: !_saving,
            minLines: 4,
            maxLines: null,
            decoration: fieldDecoration('Un valor por línea'),
          );
        }
        return Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final option in options)
              FilterChip(
                label: ContigoText(adminCodeLabel(option)),
                selected: _selected.contains(option),
                onSelected: _saving
                    ? null
                    : (on) => setState(
                        () => on
                            ? _selected.add(option)
                            : _selected.remove(option),
                      ),
              ),
          ],
        );
      case AdminConfigKind.json:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            TextField(
              controller: _text,
              enabled: !_saving,
              minLines: 10,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: fieldDecoration('Valor en JSON'),
            ),
            TextButton.icon(
              onPressed: _saving ? null : _format,
              icon: const Icon(Icons.data_object),
              label: const ContigoText('Validar y dar formato'),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final description = widget.item['descripcion'];
    return ContigoScaffold(
      title: adminTr('Configuración del sistema'),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ContigoPanel(
            color: ContigoColors.rosa,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ContigoText(
                  _spec.etiqueta,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: ContigoColors.vinoOscuro,
                  ),
                ),
                Text(
                  _clave,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
                if (_spec.ayuda.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ContigoText(_spec.ayuda),
                ] else if (description != null) ...[
                  const SizedBox(height: 6),
                  Text('$description'),
                ],
              ],
            ),
          ),
          if (_current == null)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: ContigoPanel(
                color: ContigoColors.amarillo,
                child: ContigoText(
                  'Esta clave todavía no tiene valor. Al guardar se crea.',
                ),
              ),
            ),
          const SizedBox(height: 14),
          _editor(),
          if (_error != null) AdminInlineError(_error!, detail: _detail),
          const SizedBox(height: 14),
          if (_saving) const LinearProgressIndicator(),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: const ContigoText('Guardar'),
          ),
        ],
      ),
    );
  }
}
