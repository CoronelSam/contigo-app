import 'package:flutter/material.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';

Map<String, dynamic> _asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> _asList(dynamic value) => value is List
    ? value.whereType<Map>().map(_asMap).toList()
    : <Map<String, dynamic>>[];
String _display(dynamic v) => v == null ? '—' : v.toString();

class RealAdminUsersPage extends StatefulWidget {
  final Session session;
  const RealAdminUsersPage({super.key, required this.session});
  @override
  State<RealAdminUsersPage> createState() => _RealAdminUsersPageState();
}

class _RealAdminUsersPageState extends State<RealAdminUsersPage> {
  late Future<dynamic> _future;
  final _query = TextEditingController();
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final q = _query.text.trim();
    _future = widget.session.api.get(
        '/admin/usuarios${q.isEmpty ? '' : '?q=${Uri.encodeQueryComponent(q)}'}');
    if (mounted) setState(() {});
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
    try {
      await showDialog<void>(
          context: context,
          builder: (dialogContext) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                    title: const Text('Invitar personal'),
                    content: SingleChildScrollView(
                        child: Form(
                            key: formKey,
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextFormField(
                                      controller: first,
                                      decoration: const InputDecoration(
                                          labelText: 'Nombres'),
                                      validator: (v) =>
                                          v == null || v.trim().isEmpty
                                              ? 'Obligatorio'
                                              : null),
                                  TextFormField(
                                      controller: last,
                                      decoration: const InputDecoration(
                                          labelText: 'Apellidos'),
                                      validator: (v) =>
                                          v == null || v.trim().isEmpty
                                              ? 'Obligatorio'
                                              : null),
                                  TextFormField(
                                      controller: email,
                                      keyboardType: TextInputType.emailAddress,
                                      decoration: const InputDecoration(
                                          labelText: 'Correo'),
                                      validator: (v) => v == null ||
                                              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                                  .hasMatch(v.trim())
                                          ? 'Correo inválido'
                                          : null),
                                  DropdownButtonFormField<String>(
                                      initialValue: role,
                                      decoration: const InputDecoration(
                                          labelText: 'Rol'),
                                      items: const [
                                        DropdownMenuItem(
                                            value: 'voluntario',
                                            child: Text('Voluntario')),
                                        DropdownMenuItem(
                                            value: 'coordinador',
                                            child: Text('Coordinador')),
                                        DropdownMenuItem(
                                            value: 'administrador',
                                            child: Text('Administrador')),
                                      ],
                                      onChanged: (v) =>
                                          update(() => role = v ?? role)),
                                ]))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Cancelar')),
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
                                        content: Text(
                                            'Invitación registrada. Verifica el estado del correo.')));
                                _load();
                              }
                            } catch (e) {
                              if (dialogContext.mounted)
                                ScaffoldMessenger.of(dialogContext)
                                    .showSnackBar(
                                        SnackBar(content: Text(e.toString())));
                            }
                          },
                          child: const Text('Enviar invitación')),
                    ],
                  )));
    } finally {
      first.dispose();
      last.dispose();
      email.dispose();
    }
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
    try {
      await showDialog<void>(
          context: context,
          builder: (dialogContext) => StatefulBuilder(
              builder: (context, change) => AlertDialog(
                    title: const Text('Editar cuenta'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                          '${user['nombres'] ?? ''} ${user['apellidos'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                          initialValue: newRole,
                          decoration: const InputDecoration(labelText: 'Rol'),
                          items: const [
                            DropdownMenuItem(
                                value: 'familia', child: Text('Familia')),
                            DropdownMenuItem(
                                value: 'voluntario', child: Text('Voluntario')),
                            DropdownMenuItem(
                                value: 'coordinador',
                                child: Text('Coordinador')),
                            DropdownMenuItem(
                                value: 'administrador',
                                child: Text('Administrador')),
                          ],
                          onChanged: busy
                              ? null
                              : (value) =>
                                  change(() => newRole = value ?? currentRole)),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                          initialValue: newState,
                          decoration:
                              const InputDecoration(labelText: 'Estado'),
                          items: const [
                            DropdownMenuItem(
                                value: 'activo', child: Text('Activo')),
                            DropdownMenuItem(
                                value: 'inactivo', child: Text('Inactivo')),
                          ],
                          onChanged: busy
                              ? null
                              : (value) =>
                                  change(() => newState = value ?? newState)),
                      const SizedBox(height: 10),
                      TextField(
                          controller: reason,
                          maxLength: 500,
                          decoration: const InputDecoration(
                              labelText: 'Motivo del cambio de rol')),
                    ])),
                    actions: [
                      TextButton(
                          onPressed:
                              busy ? null : () => Navigator.pop(dialogContext),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final changes = <String, dynamic>{};
                                  if (newRole != currentRole) {
                                    if (reason.text.trim().isEmpty) {
                                      ScaffoldMessenger.of(dialogContext)
                                          .showSnackBar(const SnackBar(
                                              content: Text(
                                                  'Indica el motivo del cambio de rol.')));
                                      return;
                                    }
                                    changes['rol'] = newRole;
                                    changes['motivo'] = reason.text.trim();
                                  }
                                  if (newState != oldState)
                                    changes['estado'] = newState;
                                  if (changes.isEmpty) {
                                    Navigator.pop(dialogContext);
                                    return;
                                  }
                                  final confirm = await showDialog<bool>(
                                      context: dialogContext,
                                      builder: (c) => AlertDialog(
                                            title:
                                                const Text('Confirmar cambios'),
                                            content: const Text(
                                                'Esta acción puede revocar sesiones y reasignar casos. ¿Continuar?'),
                                            actions: [
                                              TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(c, false),
                                                  child: const Text('Volver')),
                                              FilledButton(
                                                  onPressed: () =>
                                                      Navigator.pop(c, true),
                                                  child:
                                                      const Text('Confirmar')),
                                            ],
                                          ));
                                  if (confirm != true || !dialogContext.mounted)
                                    return;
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
                                                  Text('Cuenta actualizada.')));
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
                          child: const Text('Guardar')),
                    ],
                  )));
    } finally {
      reason.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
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
                      labelText: 'Buscar por nombre o correo',
                      prefixIcon: Icon(Icons.search)),
                  onSubmitted: (_) => _load()),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: _load, child: const Text('Buscar'))),
                const SizedBox(width: 8),
                Expanded(
                    child: ElevatedButton.icon(
                        onPressed: _invite,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Invitar'))),
              ]),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done)
                    return const Center(child: CircularProgressIndicator());
                  if (snap.hasError)
                    return Center(child: ErrorNotice(snap.error.toString()));
                  final items = _asList(_asMap(snap.data)['datos']);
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
                              const Text('Sin usuarios con estos filtros.'),
                            ...items.map((u) => Card(
                                    child: ListTile(
                                  leading: const Icon(Icons.person_outline,
                                      color: ContigoColors.vino),
                                  title: Text(
                                      '${_display(u['nombres'])} ${_display(u['apellidos'])}'),
                                  subtitle: Text(
                                      '${_display(u['correo'])}\n${_display(u['rol'])} · ${_display(u['estado'])}'),
                                  isThreeLine: true,
                                  trailing: const Icon(Icons.edit_outlined),
                                  onTap: () => _editAccount(u),
                                ))),
                          ]));
                })),
      ]));
}

class RealAdminRolesPage extends StatelessWidget {
  final Session session;
  const RealAdminRolesPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Roles y permisos',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/admin/roles'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return Center(child: ErrorNotice(snap.error.toString()));
            final roles = _asList(snap.data);
            return ListView(padding: const EdgeInsets.all(18), children: [
              const FamilyStepHeader(
                  screen: 53,
                  title: 'Roles y permisos',
                  subtitle: 'Información de permisos, solo lectura.',
                  icon: Icons.security_outlined),
              const SizedBox(height: 12),
              ...roles.map((role) {
                final users = _asMap(role['usuarios']);
                final permissions = _asList(role['permisos']);
                return Card(
                    child: ExpansionTile(
                  title: Text(_display(role['nombreEs'])),
                  subtitle: Text(
                      'Activos: ${users['activo'] ?? 0} · Invitados: ${users['invitado'] ?? 0}'),
                  children: permissions
                      .map((p) => ListTile(
                          dense: true,
                          title: Text(_display(p['codigo'])),
                          subtitle: p['descripcion'] == null
                              ? null
                              : Text(_display(p['descripcion']))))
                      .toList(),
                ));
              }),
            ]);
          }));
}

class RealAdminReportsPage extends StatelessWidget {
  final Session session;
  const RealAdminReportsPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Reportes',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/admin/reportes'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return Center(child: ErrorNotice(snap.error.toString()));
            final report = _asMap(snap.data);
            final months = _asList(report['casosPorMes']);
            final ocr = _asMap(report['precisionOcr']);
            final routes = _asMap(report['rutas']);
            final precision = ocr['precision'] is num
                ? '${((ocr['precision'] as num) * 100).toStringAsFixed(1)}%'
                : 'Sin datos';
            return ListView(padding: const EdgeInsets.all(18), children: [
              const FamilyStepHeader(
                  screen: 56,
                  title: 'Reportes y estadísticas',
                  subtitle:
                      'Indicadores agregados, sin información clínica personal.',
                  icon: Icons.bar_chart_outlined),
              const SizedBox(height: 12),
              Text(
                  'Periodo: ${_display(report['desde'])} – ${_display(report['hasta'])}'),
              const SizedBox(height: 12),
              Card(
                  child: ListTile(
                      leading: const Icon(Icons.document_scanner_outlined),
                      title: const Text('Precisión OCR'),
                      subtitle: Text(precision))),
              Card(
                  child: ListTile(
                      leading: const Icon(Icons.alt_route),
                      title: const Text('Rutas registradas'),
                      subtitle: Text(
                          'Honduras: ${routes['honduras'] ?? 0} · México: ${routes['mexico'] ?? 0} · Internacional: ${routes['internacional'] ?? 0}'))),
              const SizedBox(height: 16),
              Text('Solicitudes por mes',
                  style: Theme.of(context).textTheme.titleMedium),
              if (months.isEmpty) const Text('No hay datos en este periodo.'),
              ...months.map((m) => Card(
                      child: ListTile(
                    title: Text(_display(m['mes'])),
                    subtitle: Text(
                        'Creados: ${m['creados'] ?? 0} · Cerrados: ${m['cerrados'] ?? 0}'),
                  ))),
            ]);
          }));
}
