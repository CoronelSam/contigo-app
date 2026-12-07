import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'admin_config_values.dart';

/// Complemento de la pantalla 54: administra los ítems bilingües de los catálogos existentes.
class AdminCatalogItemsPage extends StatefulWidget {
  final Session session;
  const AdminCatalogItemsPage({super.key, required this.session});
  @override
  State<AdminCatalogItemsPage> createState() => _AdminCatalogItemsPageState();
}

class _AdminCatalogItemsPageState extends State<AdminCatalogItemsPage> {
  late Future<dynamic> future;
  String filter = '';

  /// Tipos de catálogo conocidos, tomados de la lista completa de ítems.
  /// La API no tiene una ruta propia para listarlos.
  List<String> types = const [];
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final request = widget.session.api.get(
        '/admin/catalogos${filter.isEmpty ? '' : '?tipo=${Uri.encodeQueryComponent(filter)}'}');
    future = request;
    if (filter.isEmpty) {
      request.then((data) {
        if (!mounted || data is! List) return;
        final found = data
            .whereType<Map>()
            .map((row) => row['tipo']?.toString() ?? '')
            .where((t) => t.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        setState(() => types = found);
      }, onError: (_) {});
    }
    if (mounted) setState(() {});
  }

  Future<void> _edit([Map<String, dynamic>? existing]) async {
    final create = existing == null;
    final kind =
        TextEditingController(text: existing?['tipo']?.toString() ?? filter);
    final code =
        TextEditingController(text: existing?['codigo']?.toString() ?? '');
    final es =
        TextEditingController(text: existing?['etiquetaEs']?.toString() ?? '');
    final en =
        TextEditingController(text: existing?['etiquetaEn']?.toString() ?? '');
    final order = TextEditingController(text: '${existing?['orden'] ?? 0}');
    final metadata = TextEditingController(
        text: jsonEncode(existing?['metadatos'] ?? <String, dynamic>{}));
    bool enabled = existing?['activo'] != false;
    bool saving = false;
    await showDialogDisposing<void>(
          context: context,
          controllers: [kind, code, es, en, order, metadata],
          builder: (dialog) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                    title: Text(create ? 'Agregar ítem' : 'Editar ítem'),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: kind,
                          enabled: create,
                          decoration: const InputDecoration(
                              labelText: 'Catálogo existente (tipo)')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: code,
                          enabled: create,
                          decoration:
                              const InputDecoration(labelText: 'Código')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: es,
                          decoration: const InputDecoration(
                              labelText: 'Etiqueta en español')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: en,
                          decoration: const InputDecoration(
                              labelText: 'Etiqueta en inglés')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: order,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Orden')),
                      const SizedBox(height: 12),
                      TextField(
                          controller: metadata,
                          maxLines: 3,
                          decoration: const InputDecoration(
                              labelText: 'Metadatos JSON')),
                      if (!create)
                        SwitchListTile(
                            title: const Text('Activo'),
                            value: enabled,
                            onChanged: saving
                                ? null
                                : (v) => update(() => enabled = v)),
                      if (saving) const LinearProgressIndicator(),
                    ])),
                    actions: [
                      TextButton(
                          onPressed:
                              saving ? null : () => Navigator.pop(dialog),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  try {
                                    final n = int.tryParse(order.text.trim());
                                    final meta =
                                        jsonDecode(metadata.text.trim());
                                    if (kind.text.trim().isEmpty ||
                                        code.text.trim().isEmpty ||
                                        es.text.trim().isEmpty ||
                                        en.text.trim().isEmpty ||
                                        n == null ||
                                        n < 0 ||
                                        n > 10000 ||
                                        meta is! Map) {
                                      throw const FormatException(
                                          'Completa las etiquetas, el orden y los metadatos válidos.');
                                    }
                                    update(() => saving = true);
                                    if (create) {
                                      await widget.session.api
                                          .post('/admin/catalogos', {
                                        'tipo': kind.text.trim(),
                                        'codigo': code.text.trim(),
                                        'etiquetaEs': es.text.trim(),
                                        'etiquetaEn': en.text.trim(),
                                        'orden': n,
                                        'metadatos': meta,
                                      });
                                    } else {
                                      await widget.session.api.patch(
                                          '/admin/catalogos/${existing['id']}',
                                          {
                                            'etiquetaEs': es.text.trim(),
                                            'etiquetaEn': en.text.trim(),
                                            'orden': n,
                                            'metadatos': meta,
                                            'activo': enabled,
                                          });
                                    }
                                    if (!dialog.mounted) return;
                                    Navigator.pop(dialog);
                                    if (mounted) {
                                      showMessage(
                                          context, 'Catálogo actualizado.');
                                      _reload();
                                    }
                                  } catch (e) {
                                    if (dialog.mounted) {
                                      update(() => saving = false);
                                      ScaffoldMessenger.of(dialog).showSnackBar(
                                          SnackBar(
                                              content: Text(e.toString())));
                                    }
                                  }
                                },
                          child: const Text('Guardar')),
                    ],
                  )));
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Ítems de catálogos',
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const FamilyStepHeader(
                  screen: 54,
                  title: 'Ítems de catálogos',
                  subtitle: 'Etiquetas bilingües y orden desde la API.',
                  icon: Icons.list_alt),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: DropdownButtonFormField<String>(
                        // Se reconstruye cuando llegan los tipos para mostrar la selección.
                        key: ValueKey(types.length),
                        initialValue: filter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Tipo de catálogo'),
                        items: [
                          const DropdownMenuItem(
                              value: '', child: Text('Todos')),
                          ...{...types, if (filter.isNotEmpty) filter}.map(
                              (t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(_catalogTypeLabel(t),
                                      overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (value) {
                          filter = value ?? '';
                          _reload();
                        })),
                IconButton(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Actualizar')
              ]),
              FilledButton.icon(
                  onPressed: () => _edit(),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar ítem')),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done)
                    return const Center(child: CircularProgressIndicator());
                  if (snapshot.hasError)
                    return Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      ErrorNotice(snapshot.error.toString()),
                      TextButton(
                          onPressed: _reload, child: const Text('Reintentar'))
                    ]));
                  final rows = snapshot.data is List
                      ? (snapshot.data as List)
                          .whereType<Map>()
                          .map((x) => Map<String, dynamic>.from(x))
                          .toList()
                      : <Map<String, dynamic>>[];
                  return RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                        await future;
                      },
                      child: ListView(
                          padding: const EdgeInsets.all(16),
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            if (rows.isEmpty)
                              const Padding(
                                  padding: EdgeInsets.all(18),
                                  child:
                                      Text('No hay ítems para este catálogo.')),
                            ...rows.map((row) => Card(
                                child: ListTile(
                                    leading: const Icon(Icons.list_alt,
                                        color: ContigoColors.vino),
                                    title: Text(row['etiquetaEs']?.toString() ??
                                        row['codigo']?.toString() ??
                                        'Ítem'),
                                    subtitle: Text(
                                        '${_catalogTypeLabel('${row['tipo'] ?? ''}')} · ${row['codigo']} · ${row['activo'] == false ? 'Inactivo' : 'Activo'}'),
                                    trailing: const Icon(Icons.edit_outlined),
                                    onTap: () => _edit(row)))),
                          ]));
                })),
      ]));
}

/// Nombre legible de los tipos de catálogo conocidos; los demás muestran su código.
String _catalogTypeLabel(String code) => switch (code) {
      'ayuda_tecnica' => 'Ayuda técnica',
      'condicion_medica' => 'Condición médica',
      'especialidad_medica' => 'Especialidad médica',
      'grado_escolar' => 'Grado escolar',
      'parentesco' => 'Parentesco',
      'terapia' => 'Terapia',
      'tipo_atencion' => 'Tipo de atención',
      _ => adminCodeLabel(code),
    };
