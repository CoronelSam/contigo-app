import 'admin_helpers.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import '../../core/i18n/contigo_language.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

Map<String, dynamic> _asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> _asList(dynamic value) => value is List
    ? value.whereType<Map>().map(_asMap).toList()
    : <Map<String, dynamic>>[];
String _display(dynamic v) => v == null ? '—' : v.toString();
String _activeUsers(dynamic count) {
  final n = (count as num?)?.toInt() ?? 0;
  return '${_tr('Usuarios activos')}: $n';
}

/// Rol y estado de una cuenta (`usuarios.rol`, `usuarios.estado`), en palabras.
String _roleLabel(dynamic role) => switch (role?.toString()) {
      'familia' => 'Familia',
      'voluntario' => 'Voluntario',
      'coordinador' => 'Coordinador',
      'administrador' => 'Administrador',
      final other => other ?? '—',
    };

String _accountStateLabel(dynamic state) => switch (state?.toString()) {
      'activo' => 'Activo',
      'invitado' => 'Invitado',
      'inactivo' => 'Inactivo',
      final other => other ?? '—',
    };

class RealAdminUsersPage extends StatefulWidget {
  final Session session;
  const RealAdminUsersPage({super.key, required this.session});
  @override
  State<RealAdminUsersPage> createState() => _RealAdminUsersPageState();
}

class _RealAdminUsersPageState extends State<RealAdminUsersPage> {
  late Future<dynamic> _future;
  final _query = TextEditingController();
  String _role = 'todos';
  String _status = 'todos';
  int _page = 1;
  static const _limit = 20;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final query = <String, String>{'page': '$_page', 'limit': '$_limit'};
    final q = _query.text.trim();
    if (q.isNotEmpty) query['q'] = q;
    if (_role != 'todos') query['rol'] = _role;
    if (_status != 'todos') query['estado'] = _status;
    _future = widget.session.api
        .get('/admin/usuarios?${Uri(queryParameters: query).query}');
    if (mounted) setState(() {});
  }

  void _applyFilters() {
    _page = 1;
    _load();
  }

  Future<void> _resend(Map<String, dynamic> user) async {
    final id = user['id']?.toString();
    if (id == null || user['estado'] != 'invitado') return;
    final yes = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: const ContigoText('Reenviar invitación'),
              content: Text(
                  '${_tr('¿Enviar un enlace nuevo a')} ${user['correo']}? ${_tr('El anterior quedará invalidado.')}'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const ContigoText('Cancelar')),
                FilledButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const ContigoText('Reenviar'))
              ],
            ));
    if (yes != true) return;
    try {
      await widget.session.api
          .patch('/admin/usuarios/$id', {'reenviarInvitacion': true});
      if (mounted) {
        showMessage(context, 'Invitación solicitada.');
        _load();
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _invite() async {
    final formKey = GlobalKey<FormState>();
    final first = TextEditingController();
    final last = TextEditingController();
    final email = TextEditingController();
    String role = 'voluntario';
    await showDialogDisposing<void>(
          context: context,
          controllers: [first, last, email],
          builder: (dialogContext) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                    title: const ContigoText('Invitar personal'),
                    content: SingleChildScrollView(
                        child: Form(
                            key: formKey,
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextFormField(
                                      controller: first,
                                      decoration: const InputDecoration(
                                          label: ContigoText('Nombres')),
                                      validator: (v) =>
                                          v == null || v.trim().isEmpty
                                              ? _tr('Obligatorio')
                                              : null),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                      controller: last,
                                      decoration: const InputDecoration(
                                          label: ContigoText('Apellidos')),
                                      validator: (v) =>
                                          v == null || v.trim().isEmpty
                                              ? _tr('Obligatorio')
                                              : null),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                      controller: email,
                                      keyboardType: TextInputType.emailAddress,
                                      decoration: const InputDecoration(
                                          label: ContigoText('Correo')),
                                      validator: (v) {
                                        final value = v?.trim() ?? '';
                                        if (value.isEmpty) return _tr('Obligatorio');
                                        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                                .hasMatch(value)
                                            ? null
                                            : _tr('Correo inválido');
                                      }),
                                  const SizedBox(height: 12),
                                  DropdownButtonFormField<String>(
                                      initialValue: role,
                                      decoration: const InputDecoration(
                                          label: ContigoText('Rol')),
                                      items: const [
                                        DropdownMenuItem(
                                            value: 'voluntario',
                                            child: ContigoText('Voluntario')),
                                        DropdownMenuItem(
                                            value: 'coordinador',
                                            child: ContigoText('Coordinador')),
                                        DropdownMenuItem(
                                            value: 'administrador',
                                            child: ContigoText('Administrador')),
                                      ],
                                      onChanged: (v) =>
                                          update(() => role = v ?? role)),
                                ]))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const ContigoText('Cancelar')),
                      FilledButton(
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;
                            try {
                              await widget.session.api.post('/admin/usuarios', {
                                'correo': email.text.trim().toLowerCase(),
                                'nombres': first.text.trim(),
                                'apellidos': last.text.trim(),
                                'rol': role,
                                'idioma': 'es',
                              });
                              if (!dialogContext.mounted) return;
                              Navigator.pop(dialogContext);
                              if (mounted) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                    const SnackBar(
                                        content: ContigoText(
                                            'Invitación registrada. Verifica el estado del correo.')));
                                _load();
                              }
                            } catch (e) {
                              if (dialogContext.mounted) {
                                ScaffoldMessenger.of(dialogContext)
                                    .showSnackBar(
                                        SnackBar(content: Text(e.toString())));
                              }
                            }
                          },
                          child: const ContigoText('Enviar invitación')),
                    ],
                  )));
  }

  Future<void> _editAccount(Map<String, dynamic> user) async {
    final id = user['id']?.toString();
    if (id == null || id.isEmpty) return;
    final currentRole = user['rol']?.toString() ?? 'familia';
    String newRole = currentRole;
    final oldState = user['estado']?.toString() ?? 'activo';
    String newState = oldState == 'inactivo' ? 'inactivo' : 'activo';
    final reason = TextEditingController();
    bool busy = false;
    await showDialogDisposing<void>(
          context: context,
          controllers: [reason],
          builder: (dialogContext) => StatefulBuilder(
              builder: (context, change) => AlertDialog(
                    title: const ContigoText('Editar cuenta'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                          '${user['nombres'] ?? ''} ${user['apellidos'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                          initialValue: newRole,
                          decoration: const InputDecoration(label: ContigoText('Rol')),
                          items: const [
                            DropdownMenuItem(
                                value: 'familia', child: ContigoText('Familia')),
                            DropdownMenuItem(
                                value: 'voluntario', child: ContigoText('Voluntario')),
                            DropdownMenuItem(
                                value: 'coordinador',
                                child: ContigoText('Coordinador')),
                            DropdownMenuItem(
                                value: 'administrador',
                                child: ContigoText('Administrador')),
                          ],
                          onChanged: busy
                              ? null
                              : (value) =>
                                  change(() => newRole = value ?? currentRole)),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                          initialValue: newState,
                          decoration:
                              const InputDecoration(label: ContigoText('Estado')),
                          items: const [
                            DropdownMenuItem(
                                value: 'activo', child: ContigoText('Activo')),
                            DropdownMenuItem(
                                value: 'inactivo', child: ContigoText('Inactivo')),
                          ],
                          onChanged: busy
                              ? null
                              : (value) =>
                                  change(() => newState = value ?? newState)),
                      const SizedBox(height: 12),
                      TextField(
                          controller: reason,
                          maxLength: 500,
                          decoration: const InputDecoration(
                              label: ContigoText('Motivo del cambio'),
                              helper: ContigoText('Obligatorio si cambias el rol'),
                              helperMaxLines: 2)),
                    ])),
                    actions: [
                      TextButton(
                          onPressed:
                              busy ? null : () => Navigator.pop(dialogContext),
                          child: const ContigoText('Cancelar')),
                      FilledButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final changes = <String, dynamic>{};
                                  if (newRole != currentRole) {
                                    if (reason.text.trim().isEmpty) {
                                      ScaffoldMessenger.of(dialogContext)
                                          .showSnackBar(const SnackBar(
                                              content: ContigoText(
                                                  'Indica el motivo del cambio de rol.')));
                                      return;
                                    }
                                    changes['rol'] = newRole;
                                    changes['motivo'] = reason.text.trim();
                                  }
                                  if (newState != oldState) {
                                    changes['estado'] = newState;
                                  }
                                  if (changes.isEmpty) {
                                    Navigator.pop(dialogContext);
                                    return;
                                  }
                                  final confirm = await showDialog<bool>(
                                      context: dialogContext,
                                      builder: (c) => AlertDialog(
                                            title:
                                                const ContigoText('Confirmar cambios'),
                                            content: const ContigoText(
                                                'Esta acción puede revocar sesiones y reasignar casos. ¿Continuar?'),
                                            actions: [
                                              TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(c, false),
                                                  child: const ContigoText('Volver')),
                                              FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(c, true),
                                                  child:
                                                      const ContigoText('Confirmar')),
                                            ],
                                          ));
                                  if (confirm != true || !dialogContext.mounted) {
                                    return;
                                  }
                                  change(() => busy = true);
                                  try {
                                    await widget.session.api
                                        .patch('/admin/usuarios/$id', changes);
                                    if (!dialogContext.mounted) return;
                                    Navigator.pop(dialogContext);
                                    if (mounted) {
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(const SnackBar(
                                              content:
                                                  ContigoText('Cuenta actualizada.')));
                                      _load();
                                    }
                                  } catch (e) {
                                    if (dialogContext.mounted) {
                                      ScaffoldMessenger.of(dialogContext)
                                          .showSnackBar(
                                              SnackBar(content: Text('$e')));
                                      change(() => busy = false);
                                    }
                                  }
                                },
                          child: const ContigoText('Guardar')),
                    ],
                  )));
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Usuarios',
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const FamilyStepHeader(
                  screen: 52,
                  title: 'Administración de usuarios',
                  subtitle: 'Cuentas y estados reales del servidor.',
                  icon: Icons.manage_accounts_outlined),
              const SizedBox(height: 12),
              TextField(
                  controller: _query,
                  decoration: const InputDecoration(
                      label: ContigoText('Buscar por nombre o correo'),
                      prefixIcon: Icon(Icons.search)),
                  onSubmitted: (_) => _applyFilters()),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: DropdownButtonFormField<String>(
                        initialValue: _role,
                        isExpanded: true,
                        decoration: const InputDecoration(label: ContigoText('Rol')),
                        items: const [
                          DropdownMenuItem(
                              value: 'todos', child: ContigoText('Todos')),
                          DropdownMenuItem(
                              value: 'familia', child: ContigoText('Familia')),
                          DropdownMenuItem(
                              value: 'voluntario', child: ContigoText('Voluntario')),
                          DropdownMenuItem(
                              value: 'coordinador', child: ContigoText('Coordinador')),
                          DropdownMenuItem(
                              value: 'administrador',
                              child: ContigoText('Administrador')),
                        ],
                        onChanged: (value) {
                          _role = value ?? 'todos';
                          _applyFilters();
                        })),
                const SizedBox(width: 8),
                Expanded(
                    child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        isExpanded: true,
                        decoration: const InputDecoration(label: ContigoText('Estado')),
                        items: const [
                          DropdownMenuItem(
                              value: 'todos', child: ContigoText('Todos')),
                          DropdownMenuItem(
                              value: 'activo', child: ContigoText('Activo')),
                          DropdownMenuItem(
                              value: 'invitado', child: ContigoText('Invitado')),
                          DropdownMenuItem(
                              value: 'inactivo', child: ContigoText('Inactivo')),
                        ],
                        onChanged: (value) {
                          _status = value ?? 'todos';
                          _applyFilters();
                        })),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: _applyFilters, child: const ContigoText('Buscar'))),
                const SizedBox(width: 8),
                Expanded(
                    child: ElevatedButton.icon(
                        onPressed: _invite,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const ContigoText('Invitar'))),
              ]),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(child: ErrorNotice(snap.error.toString()));
                  }
                  final result = _asMap(snap.data);
                  final items = _asList(result['datos']);
                  final paging = _asMap(result['paginacion']);
                  final total =
                      (paging['total'] as num?)?.toInt() ?? items.length;
                  final totalPages = adminPageCount(total, _limit);
                  return RefreshIndicator(
                      onRefresh: () async {
                        _load();
                        await _future;
                      },
                      child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(14),
                          children: [
                            if (items.isEmpty)
                              const ContigoText('Sin usuarios con estos filtros.'),
                            ...items.map((u) => Card(
                                    child: ListTile(
                                  leading: const CircleAvatar(
                                      backgroundColor: ContigoColors.rosa,
                                      child: Icon(Icons.person_outline,
                                          color: ContigoColors.vino)),
                                  title: Text(
                                      '${_display(u['nombres'])} ${_display(u['apellidos'])}'),
                                  subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(_display(u['correo']),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                        Text(
                                            '${_tr(_roleLabel(u['rol']))} · ${_tr(_accountStateLabel(u['estado']))}'),
                                      ]),
                                  isThreeLine: true,
                                  trailing: PopupMenuButton<String>(
                                      onSelected: (action) {
                                        if (action == 'edit') _editAccount(u);
                                        if (action == 'resend') _resend(u);
                                      },
                                      itemBuilder: (_) => [
                                            const PopupMenuItem(
                                                value: 'edit',
                                                child: ContigoText('Editar usuario')),
                                            if (u['estado'] == 'invitado')
                                              const PopupMenuItem(
                                                  value: 'resend',
                                                  child: ContigoText(
                                                      'Reenviar invitación')),
                                          ]),
                                  onTap: () => _editAccount(u),
                                ))),
                            const SizedBox(height: 12),
                            Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                      onPressed: _page > 1
                                          ? () {
                                              _page--;
                                              _load();
                                            }
                                          : null,
                                      icon: const Icon(Icons.chevron_left),
                                      tooltip: _tr('Página anterior')),
                                  Flexible(
                                      child: Text(
                                          '${_tr('Página')} $_page ${_tr('de')} $totalPages · '
                                          '${_tr('Usuarios')}: $total',
                                          textAlign: TextAlign.center)),
                                  IconButton(
                                      onPressed: _page < totalPages
                                          ? () {
                                              _page++;
                                              _load();
                                            }
                                          : null,
                                      icon: const Icon(Icons.chevron_right),
                                      tooltip: _tr('Página siguiente')),
                                ]),
                          ]));
                })),
      ])));
}

class RealAdminRolesPage extends StatelessWidget {
  final Session session;
  const RealAdminRolesPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Roles y permisos',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/admin/roles'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                ErrorNotice(snap.error.toString()),
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const ContigoText('Regresar'))
              ]));
            }
            final roles = _asList(snap.data);
            const styles = <String, (Color, IconData)>{
              'familia': (ContigoColors.rosa, Icons.groups_outlined),
              'voluntario': (ContigoColors.azul, Icons.camera_alt_outlined),
              'coordinador': (
                ContigoColors.amarillo,
                Icons.fact_check_outlined
              ),
              'administrador': (ContigoColors.lila, Icons.settings_outlined),
            };
            const descriptions = <String, String>{
              'familia':
                  'Registra al niño, llena formularios y da seguimiento.',
              'voluntario': 'Captura información y revisa el OCR.',
              'coordinador':
                  'Valida expedientes, confirma destino y gestiona respuestas.',
              'administrador':
                  'Administra usuarios, catálogos, plantillas y reportes.',
            };
            return ListView(padding: const EdgeInsets.all(16), children: [
              const FamilyStepHeader(
                  screen: 53,
                  title: 'Roles y permisos',
                  subtitle:
                      'Consulta los roles del sistema y sus principales permisos.',
                  icon: Icons.security_outlined),
              const SizedBox(height: 15),
              if (roles.isEmpty)
                const ContigoText('No se encontraron roles registrados.'),
              ...roles.map((role) {
                final code = role['codigo']?.toString() ?? '';
                final style =
                    styles[code] ?? (ContigoColors.rosa, Icons.shield_outlined);
                final perms = _asList(role['permisos']);
                final users = _asMap(role['usuarios']);
                const tileShape = RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)));
                return Card(
                    color: style.$1,
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      shape: tileShape,
                      collapsedShape: tileShape,
                      leading:
                          Icon(style.$2, color: ContigoColors.vino, size: 30),
                      title: Text(
                          _display(ContigoLanguage.current.value == 'en'
                              ? role['nombreEn'] ?? role['nombreEs']
                              : role['nombreEs']),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: ContigoColors.vino)),
                      subtitle: Text(
                          '${descriptions[code] == null ? '' : _tr(descriptions[code]!)}\n${_activeUsers(users['activo'])}'),
                      children: [
                        ...perms.map((permission) => ListTile(
                            dense: true,
                            title: Text(_display(permission['codigo'])),
                            subtitle: permission['descripcion'] == null
                                ? null
                                : Text(_display(permission['descripcion'])))),
                      ],
                    ));
              }),
              const ContigoPanel(
                  color: ContigoColors.azul,
                  child: ContigoText(
                      'Los cambios de rol se gestionan desde Administración de usuarios y requieren autorización administrativa.')),
            ]);
          })));
}

class RealAdminReportsPage extends StatefulWidget {
  final Session session;
  const RealAdminReportsPage({super.key, required this.session});
  @override
  State<RealAdminReportsPage> createState() => _RealAdminReportsPageState();
}

class _RealAdminReportsPageState extends State<RealAdminReportsPage> {
  late Future<dynamic> future;
  DateTime? from;
  DateTime? to;
  @override
  void initState() {
    super.initState();
    _load();
  }

  static String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  void _load() {
    final params = <String, String>{};
    if (from != null) params['desde'] = _date(from!);
    if (to != null) params['hasta'] = _date(to!);
    future = widget.session.api.get(
        '/admin/reportes${params.isEmpty ? '' : '?${Uri(queryParameters: params).query}'}');
    if (mounted) setState(() {});
  }

  Future<void> _selectDate(bool start) async {
    final now = DateTime.now();
    final value = await showDatePicker(
        context: context,
        firstDate: DateTime(now.year - 5, 1, 1),
        lastDate: now,
        initialDate: start ? (from ?? DateTime(now.year, 1, 1)) : (to ?? now));
    if (value == null || !mounted) return;
    setState(() {
      if (start) {
        from = value;
      } else {
        to = value;
      }
    });
    if (from != null && to != null && from!.isAfter(to!)) {
      showMessage(context, 'La fecha inicial no puede superar la final.');
      return;
    }
    _load();
  }

  /// Botón de fecha en dos líneas ("Desde" arriba, el valor abajo) para que
  /// quepa en la mitad del ancho de un teléfono.
  static Widget _dateLabel(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ContigoText(label, style: const TextStyle(fontSize: 11)),
        // Con texto grande se reduce en lugar de cortarse ("Inicio de a…").
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                maxLines: 1,
                style: const TextStyle(fontWeight: FontWeight.w600))),
      ]));

  Widget _metric(String title, String value, IconData icon, Color background) =>
      Expanded(
          child: Card(
              color: background,
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
                  child: Column(children: [
                    Icon(icon, color: ContigoColors.vino),
                    const SizedBox(height: 7),
                    ContigoText(title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 4),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(value,
                            maxLines: 1,
                            style: const TextStyle(
                                fontSize: 23,
                                color: ContigoColors.vino,
                                fontWeight: FontWeight.bold))),
                  ]))));

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Reportes',
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              const FamilyStepHeader(
                  screen: 56,
                  title: 'Reportes y estadísticas',
                  subtitle: 'Indicadores generales del sistema.',
                  icon: Icons.bar_chart_outlined),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _selectDate(true),
                        child: _dateLabel(
                            'Desde', from == null ? _tr('Inicio de año') : _date(from!)))),
                const SizedBox(width: 6),
                Expanded(
                    child: OutlinedButton(
                        onPressed: () => _selectDate(false),
                        child: _dateLabel(
                            'Hasta', to == null ? _tr('Hoy') : _date(to!)))),
                IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    tooltip: _tr('Actualizar')),
              ]),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      ErrorNotice(snap.error.toString()),
                      TextButton(
                          onPressed: _load, child: const ContigoText('Reintentar'))
                    ]));
                  }
                  final report = _asMap(snap.data);
                  final months = _asList(report['casosPorMes']);
                  final ocr = _asMap(report['precisionOcr']);
                  final decision = _asMap(report['tiempoHastaDecision']);
                  final routes = _asMap(report['rutas']);
                  final created = months.fold<int>(
                      0,
                      (sum, row) =>
                          sum + ((row['creados'] as num?)?.toInt() ?? 0));
                  final closed = months.fold<int>(
                      0,
                      (sum, row) =>
                          sum + ((row['cerrados'] as num?)?.toInt() ?? 0));
                  final precision = adminOcrPrecision(ocr['precision']);
                  return RefreshIndicator(
                      onRefresh: () async {
                        _load();
                        await future;
                      },
                      child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(14),
                          children: [
                            Text(
                                '${_tr('Periodo')}: ${report['desde']} – ${report['hasta']}',
                                style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 10),
                            IntrinsicHeight(
                                child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                              _metric(
                                  'Casos del periodo',
                                  '$created',
                                  Icons.assignment_outlined,
                                  ContigoColors.rosa),
                              _metric(
                                  'Completados',
                                  '$closed',
                                  Icons.check_circle_outline,
                                  const Color(0xFFE7F5E8))
                            ])),
                            IntrinsicHeight(
                                child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                              _metric(
                                  'Tiempo hasta decisión',
                                  decision['promedioDias'] == null
                                      ? '—'
                                      : '${decision['promedioDias']} ${_tr('días')}',
                                  Icons.schedule,
                                  ContigoColors.azul),
                              _metric('Precisión del OCR', precision,
                                  Icons.track_changes, ContigoColors.amarillo)
                            ])),
                            const SizedBox(height: 10),
                            ContigoText('Casos por mes',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            if (months.isEmpty)
                              const ContigoText('No hay casos para este periodo.'),
                            if (months.isNotEmpty)
                              Card(
                                  child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: AdminMonthlyCasesChart(
                                          months: months))),
                            Card(
                                child: ListTile(
                                    title: const ContigoText('Rutas decididas'),
                                    subtitle: Text(
                                        '${_tr('Honduras')}: ${routes['honduras'] ?? 0} · '
                                        '${_tr('México')}: ${routes['mexico'] ?? 0} · '
                                        '${_tr('Internacional')}: ${routes['internacional'] ?? 0}'))),
                            const ContigoText(
                                'Los resultados provienen del servidor. Cuando no existen datos suficientes se muestra —; no se simulan estadísticas.'),
                          ]));
                })),
      ])));
}

/// Barras de "Casos por mes". Si los meses caben, se reparten el ancho; si no,
/// la gráfica se desliza y arranca mostrando los meses más recientes.
class AdminMonthlyCasesChart extends StatefulWidget {
  final List<Map<String, dynamic>> months;
  const AdminMonthlyCasesChart({super.key, required this.months});
  @override
  State<AdminMonthlyCasesChart> createState() => _AdminMonthlyCasesChartState();
}

class _AdminMonthlyCasesChartState extends State<AdminMonthlyCasesChart> {
  static const _minBarWidth = 24.0;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollToEnd();
  }

  @override
  void didUpdateWidget(covariant AdminMonthlyCasesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.months != widget.months) _scrollToEnd();
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final months = widget.months;
    final years = months
        .map((row) => row['mes']?.toString() ?? '')
        .where((m) => m.length >= 4)
        .map((m) => m.substring(0, 4))
        .toSet();
    final showYear = years.length > 1;
    final maxValue = months.fold<int>(1, (best, row) {
      final v = (row['creados'] as num?)?.toInt() ?? 0;
      return v > best ? v : best;
    });
    return LayoutBuilder(builder: (context, constraints) {
      final fits = constraints.maxWidth / months.length >= _minBarWidth;
      final barWidth = fits
          ? constraints.maxWidth / months.length
          : (showYear ? 46.0 : 40.0);
      final bars = Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: months.map((row) {
            final value = (row['creados'] as num?)?.toInt() ?? 0;
            return SizedBox(
                width: barWidth,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$value', style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Container(
                      width: (barWidth * 0.6).clamp(12.0, 31.0),
                      height: 8 + 125 * (value / maxValue),
                      decoration: BoxDecoration(
                          color: const Color(0xFFE5A2B0),
                          borderRadius: BorderRadius.circular(5))),
                  const SizedBox(height: 8),
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_label(row['mes']?.toString(), showYear),
                          maxLines: 1, style: const TextStyle(fontSize: 12))),
                ]));
          }).toList());
      if (fits) return bars;
      return SingleChildScrollView(
          controller: _scroll, scrollDirection: Axis.horizontal, child: bars);
    });
  }

  /// "2026-12" → "12", o "12/26" cuando el periodo abarca más de un año.
  static String _label(String? month, bool showYear) {
    if (month == null || month.length < 7) return month ?? '';
    final mm = month.substring(5, 7);
    return showYear ? '$mm/${month.substring(2, 4)}' : mm;
  }
}
