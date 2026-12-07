import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'admin_config_values.dart';
import '../../core/i18n/contigo_language.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Mensaje de error sin el prefijo técnico, en el idioma elegido.
String _errorText(Object error) => switch (error) {
      StateError(:final message) => _tr(message),
      FormatException(:final message) => _tr(message),
      _ => error.toString(),
    };

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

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
                    title: Text(create ? _tr('Agregar ítem') : _tr('Editar ítem')),
                    content: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: kind,
                          enabled: create,
                          decoration: const InputDecoration(
                              label: ContigoText('Catálogo existente (tipo)'))),
                      const SizedBox(height: 12),
                      TextField(
                          controller: code,
                          enabled: create,
                          decoration:
                              const InputDecoration(label: ContigoText('Código'))),
                      const SizedBox(height: 12),
                      TextField(
                          controller: es,
                          decoration: const InputDecoration(
                              label: ContigoText('Etiqueta en español'))),
                      const SizedBox(height: 12),
                      TextField(
                          controller: en,
                          decoration: const InputDecoration(
                              label: ContigoText('Etiqueta en inglés'))),
                      const SizedBox(height: 12),
                      TextField(
                          controller: order,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(label: ContigoText('Orden'))),
                      const SizedBox(height: 12),
                      TextField(
                          controller: metadata,
                          maxLines: 3,
                          decoration: const InputDecoration(
                              label: ContigoText('Metadatos JSON'))),
                      if (!create)
                        SwitchListTile(
                            title: const ContigoText('Activo'),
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
                          child: const ContigoText('Cancelar')),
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
                                          context, _tr('Catálogo actualizado.'));
                                      _reload();
                                    }
                                  } catch (e) {
                                    if (dialog.mounted) {
                                      update(() => saving = false);
                                      ScaffoldMessenger.of(dialog).showSnackBar(
                                          SnackBar(
                                              content: Text(_errorText(e))));
                                    }
                                  }
                                },
                          child: const ContigoText('Guardar')),
                    ],
                  )));
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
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
                            label: ContigoText('Tipo de catálogo')),
                        items: [
                          const DropdownMenuItem(
                              value: '', child: ContigoText('Todos')),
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
                    tooltip: _tr('Actualizar'))
              ]),
              FilledButton.icon(
                  onPressed: () => _edit(),
                  icon: const Icon(Icons.add),
                  label: const ContigoText('Agregar ítem')),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      ErrorNotice(snapshot.error.toString()),
                      TextButton(
                          onPressed: _reload, child: const ContigoText('Reintentar'))
                    ]));
                  }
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
                                      ContigoText('No hay ítems para este catálogo.')),
                            ...rows.map((row) => Card(
                                child: ListTile(
                                    leading: const Icon(Icons.list_alt,
                                        color: ContigoColors.vino),
                                    title: Text(row[ContigoLanguage.current.value == 'en'
                                                ? 'etiquetaEn'
                                                : 'etiquetaEs']
                                            ?.toString() ??
                                        row['codigo']?.toString() ??
                                        _tr('Ítem')),
                                    subtitle: Text(
                                        '${_tr(_catalogTypeLabel('${row['tipo'] ?? ''}'))} · ${row['codigo']} · ${row['activo'] == false ? _tr('Inactivo') : _tr('Activo')}'),
                                    trailing: const Icon(Icons.edit_outlined),
                                    onTap: () => _edit(row)))),
                          ]));
                })),
      ])));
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
