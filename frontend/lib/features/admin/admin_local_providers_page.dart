import 'package:material_ui/material_ui.dart';

import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'admin_route_payloads.dart';
import 'admin_ui_shared.dart';

/// Especialidades activas del catálogo que valida el backend (`especialidad_medica`).
Future<List<Map<String, dynamic>>> _specialties(Session session) async =>
    adminRows(
      await session.api.get(
        '/catalogos/especialidad_medica?idioma=${adminEnglish ? 'en' : 'es'}',
      ),
    );

/// Proveedores locales en Honduras: `GET`/`POST /admin/proveedores-locales` y
/// `PATCH /admin/proveedores-locales/:id`. Nada se borra: se desactiva.
class AdminLocalProvidersPage extends StatefulWidget {
  final Session session;
  const AdminLocalProvidersPage({super.key, required this.session});
  @override
  State<AdminLocalProvidersPage> createState() =>
      _AdminLocalProvidersPageState();
}

class _AdminLocalProvidersPageState extends State<AdminLocalProvidersPage> {
  late Future<dynamic> _future;
  Map<String, String> _labels = {};
  bool? _active = true;

  @override
  void initState() {
    super.initState();
    _load();
    _loadLabels();
  }

  void _load() {
    _future = widget.session.api.get(
      '/admin/proveedores-locales${_active == null ? '' : '?activo=$_active'}',
    );
    if (mounted) setState(() {});
  }

  Future<void> _loadLabels() async {
    try {
      final items = await _specialties(widget.session);
      if (mounted) {
        setState(
          () => _labels = {
            for (final i in items) '${i['codigo']}': '${i['etiqueta']}',
          },
        );
      }
    } catch (_) {
      // Sin etiquetas se muestran los códigos; la lista sigue funcionando.
    }
  }

  Future<void> _open([Map<String, dynamic>? provider]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminLocalProviderFormPage(
          session: widget.session,
          provider: provider,
        ),
      ),
    );
    if (saved == true && mounted) {
      showMessage(context, 'Proveedor guardado');
      _load();
    }
  }

  Widget _card(Map<String, dynamic> p) {
    final active = p['activo'] != false;
    final place = [
      adminMap(p['municipio'])['nombre'],
      adminMap(p['departamento'])['nombre'],
    ].where((x) => x != null).join(', ');
    final specialties =
        (p['especialidades'] is List ? p['especialidades'] as List : const [])
            .map((c) => _labels['$c'] ?? '$c')
            .join(', ');
    final contact = adminMap(p['contacto']);
    return Card(
      child: ListTile(
        leading: Icon(
          active
              ? Icons.local_hospital_outlined
              : Icons.domain_disabled_outlined,
          color: ContigoColors.vino,
        ),
        title: Text('${p['nombre'] ?? ''}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${adminTr(adminProviderTypes['${p['tipo']}'] ?? '${p['tipo']}')} · $place',
            ),
            if (specialties.isNotEmpty) Text(specialties),
            if (contact.isNotEmpty)
              Text(
                [
                  contact['telefono'],
                  contact['correo'],
                ].where((x) => x != null).join(' · '),
                style: const TextStyle(fontSize: 12),
              ),
            if (!active)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: AdminBadge('Inactivo', color: ContigoColors.rosa),
              ),
          ],
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => _open(p),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: adminTr('Proveedores locales'),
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
        final rows = adminRows(snap.data);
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
                title: adminTr('Proveedores locales'),
                subtitle: adminTr(
                  'Hospitales, clínicas y jornadas en Honduras a los que el coordinador puede derivar un caso. Un proveedor inactivo no aparece para nuevas derivaciones.',
                ),
                icon: Icons.local_hospital_outlined,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in const [true, false, null])
                    ChoiceChip(
                      label: ContigoText(
                        option == true
                            ? 'Activos'
                            : option == false
                            ? 'Inactivos'
                            : 'Todos',
                      ),
                      selected: _active == option,
                      onSelected: (_) {
                        _active = option;
                        _load();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => _open(),
                icon: const Icon(Icons.add),
                label: const ContigoText('Agregar proveedor'),
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                const ContigoPanel(
                  color: ContigoColors.azul,
                  child: ContigoText('No hay proveedores con este filtro.'),
                ),
              ...rows.map(_card),
            ],
          ),
        );
      },
    ),
  );
}

/// Alta y edición de un proveedor local.
class AdminLocalProviderFormPage extends StatefulWidget {
  final Session session;
  final Map<String, dynamic>? provider;
  const AdminLocalProviderFormPage({
    super.key,
    required this.session,
    this.provider,
  });
  @override
  State<AdminLocalProviderFormPage> createState() =>
      _AdminLocalProviderFormPageState();
}

class _AdminLocalProviderFormPageState
    extends State<AdminLocalProviderFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _phone, _email, _address, _notes;
  late String _type;
  String? _department;
  String? _municipality;
  late Set<String> _selected;
  late bool _active;
  List<Map<String, dynamic>> _departments = [];
  List<Map<String, dynamic>> _municipalities = [];
  List<Map<String, dynamic>> _catalog = [];
  bool _loading = true;
  bool _loadingMunicipalities = false;
  bool _saving = false;
  String? _error;

  Map<String, dynamic>? get _original => widget.provider;
  bool get _isNew => _original == null;

  @override
  void initState() {
    super.initState();
    final p = _original ?? const <String, dynamic>{};
    final contact = adminMap(p['contacto']);
    _name = TextEditingController(text: '${p['nombre'] ?? ''}');
    _phone = TextEditingController(text: '${contact['telefono'] ?? ''}');
    _email = TextEditingController(text: '${contact['correo'] ?? ''}');
    _address = TextEditingController(text: '${contact['direccion'] ?? ''}');
    _notes = TextEditingController(text: '${p['notas'] ?? ''}');
    _type = adminProviderTypes.containsKey(p['tipo'])
        ? '${p['tipo']}'
        : adminProviderTypes.keys.first;
    _department = adminMap(p['departamento'])['codigo']?.toString();
    _municipality = adminMap(p['municipio'])['codigo']?.toString();
    _selected = {
      ...(p['especialidades'] is List ? p['especialidades'] as List : const [])
          .map((c) => '$c'),
    };
    _active = p['activo'] != false;
    _loadCatalogs();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCatalogs() async {
    try {
      final departments = adminRows(
        await widget.session.api.get('/catalogos/departamentos'),
      );
      final catalog = await _specialties(widget.session);
      if (!mounted) return;
      setState(() {
        _departments = departments;
        _catalog = catalog;
        _loading = false;
      });
      if (_department != null) await _loadMunicipalities(_department!);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = adminErrorText(e);
        });
      }
    }
  }

  Future<void> _loadMunicipalities(String department) async {
    setState(() => _loadingMunicipalities = true);
    try {
      final rows = adminRows(
        await widget.session.api.get(
          '/catalogos/departamentos/$department/municipios',
        ),
      );
      if (!mounted || _department != department) return;
      setState(() {
        _municipalities = rows;
        _loadingMunicipalities = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingMunicipalities = false;
          _error = adminErrorText(e);
        });
      }
    }
  }

  void _changeDepartment(String? code) {
    if (code == null || code == _department) return;
    setState(() {
      _department = code;
      _municipality = null;
      _municipalities = [];
    });
    _loadMunicipalities(code);
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (_department == null) {
      setState(() => _error = adminTr('Elige el departamento'));
      return;
    }
    if (_selected.isEmpty || _selected.length > 30) {
      setState(() => _error = adminTr('Elige de 1 a 30 especialidades'));
      return;
    }
    final order = _catalog.map((i) => '${i['codigo']}').toList();
    final specialties = [
      ...order.where(_selected.contains),
      ..._selected.where((c) => !order.contains(c)),
    ];
    final body = adminProviderCreatePayload(
      nombre: _name.text,
      tipo: _type,
      departamentoCodigo: _department!,
      municipioCodigo: _municipality,
      especialidades: specialties,
      contacto: adminProviderContact(
        telefono: _phone.text,
        correo: _email.text,
        direccion: _address.text,
      ),
      notas: _notes.text,
    );
    try {
      if (_isNew) {
        setState(() => _saving = true);
        await widget.session.api.post('/admin/proveedores-locales', body);
      } else {
        final payload = adminProviderPatchPayload(
          _original!,
          body,
          activo: _active,
        );
        if (payload.isEmpty) {
          showMessage(context, 'No hay cambios para guardar');
          return;
        }
        if (payload['activo'] == false &&
            !await adminConfirm(
              context,
              title: 'Desactivar proveedor',
              body:
                  'El proveedor dejará de aparecer para nuevas derivaciones. Las citas ya registradas no cambian. ¿Continuar?',
              confirm: 'Desactivar',
            )) {
          return;
        }
        if (!mounted) return;
        setState(() => _saving = true);
        await widget.session.api.patch(
          '/admin/proveedores-locales/${_original!['id']}',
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

  String? _tr(String? message) => message == null ? null : adminTr(message);

  @override
  Widget build(BuildContext context) {
    final known = _catalog.map((i) => '${i['codigo']}').toSet();
    return ContigoScaffold(
      title: adminTr(_isNew ? 'Agregar proveedor' : 'Editar proveedor'),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: 200,
                    decoration: fieldDecoration(
                      'Nombre del proveedor',
                      icon: Icons.local_hospital_outlined,
                    ),
                    validator: (v) => _tr(adminValidateProviderName(v)),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    isExpanded: true,
                    decoration: fieldDecoration('Tipo de proveedor'),
                    items: [
                      for (final e in adminProviderTypes.entries)
                        DropdownMenuItem(
                          value: e.key,
                          child: ContigoText(e.value),
                        ),
                    ],
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _type = v ?? _type),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _department,
                    isExpanded: true,
                    decoration: fieldDecoration('Departamento'),
                    items: [
                      for (final d in _departments)
                        DropdownMenuItem(
                          value: '${d['codigo']}',
                          child: Text('${d['nombre']}'),
                        ),
                    ],
                    validator: (v) =>
                        v == null ? adminTr('Elige el departamento') : null,
                    onChanged: _saving ? null : _changeDepartment,
                  ),
                  const SizedBox(height: 10),
                  if (_loadingMunicipalities)
                    const LinearProgressIndicator()
                  else
                    DropdownButtonFormField<String?>(
                      key: ValueKey('municipio-$_department'),
                      initialValue:
                          _municipalities.any(
                            (m) => '${m['codigo']}' == _municipality,
                          )
                          ? _municipality
                          : null,
                      isExpanded: true,
                      decoration: fieldDecoration('Municipio (opcional)'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: ContigoText('Sin municipio'),
                        ),
                        for (final m in _municipalities)
                          DropdownMenuItem<String?>(
                            value: '${m['codigo']}',
                            child: Text('${m['nombre']}'),
                          ),
                      ],
                      onChanged: _saving || _department == null
                          ? null
                          : (v) => setState(() => _municipality = v),
                    ),
                  const SizedBox(height: 14),
                  const ContigoText(
                    'Especialidades que atiende',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const ContigoText(
                    'Del catálogo de especialidades médicas. El coordinador solo puede derivar a la especialidad que el proveedor atiende.',
                    style: TextStyle(fontSize: 12),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final item in _catalog)
                        FilterChip(
                          label: Text('${item['etiqueta']}'),
                          selected: _selected.contains('${item['codigo']}'),
                          onSelected: _saving
                              ? null
                              : (on) => setState(
                                  () => on
                                      ? _selected.add('${item['codigo']}')
                                      : _selected.remove('${item['codigo']}'),
                                ),
                        ),
                      // Códigos guardados que ya no están activos en el catálogo.
                      for (final code in _selected.where(
                        (c) => !known.contains(c),
                      ))
                        FilterChip(
                          label: Text(
                            '$code (${adminTr('fuera del catálogo')})',
                          ),
                          selected: true,
                          onSelected: _saving
                              ? null
                              : (_) => setState(() => _selected.remove(code)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const ContigoText(
                    'Contacto (opcional)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextFormField(
                    controller: _phone,
                    enabled: !_saving,
                    keyboardType: TextInputType.phone,
                    decoration: fieldDecoration(
                      'Teléfono',
                      icon: Icons.phone_outlined,
                    ),
                    validator: (v) => _tr(adminValidateProviderPhone(v)),
                  ),
                  TextFormField(
                    controller: _email,
                    enabled: !_saving,
                    keyboardType: TextInputType.emailAddress,
                    decoration: fieldDecoration(
                      'Correo',
                      icon: Icons.email_outlined,
                    ),
                    validator: (v) => _tr(adminValidateProviderEmail(v)),
                  ),
                  TextFormField(
                    controller: _address,
                    enabled: !_saving,
                    maxLines: 2,
                    decoration: fieldDecoration(
                      'Dirección',
                      icon: Icons.place_outlined,
                    ),
                    validator: (v) => _tr(adminValidateProviderAddress(v)),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _notes,
                    enabled: !_saving,
                    maxLines: 3,
                    maxLength: 2000,
                    decoration: fieldDecoration('Notas internas (opcional)'),
                    validator: (v) => _tr(adminValidateProviderNotes(v)),
                  ),
                  if (!_isNew)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const ContigoText('Proveedor activo'),
                      value: _active,
                      onChanged: _saving
                          ? null
                          : (v) => setState(() => _active = v),
                    ),
                  if (_error != null) ErrorNotice(_error!),
                  const SizedBox(height: 8),
                  if (_saving) const LinearProgressIndicator(),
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
}
