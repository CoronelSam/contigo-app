import 'dart:async';
import 'admin_helpers.dart';
import 'dart:convert';
import 'dart:io' show HandshakeException, SocketException;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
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

/// Pantalla 55. El PDF y el mapa son oficiales: no se generan datos de ejemplo.
class AdminTemplatesPage extends StatefulWidget {
  final Session session;
  const AdminTemplatesPage({super.key, required this.session});
  @override
  State<AdminTemplatesPage> createState() => _AdminTemplatesPageState();
}

class _AdminTemplatesPageState extends State<AdminTemplatesPage> {
  late Future<dynamic> _future;
  String filter = 'todos';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = widget.session.api
        .get('/admin/plantillas${filter == 'todos' ? '' : '?paquete=$filter'}');
    if (mounted) setState(() {});
  }

  Future<void> _openPdf(Map<String, dynamic> row) async {
    try {
      final id = row['archivoPdfId']?.toString();
      if (id == null || id.isEmpty) {
        throw StateError('La plantilla no tiene un archivo PDF.');
      }
      final payload = await widget.session.api.get('/archivos/$id/url');
      final data = payload is Map
          ? Map<String, dynamic>.from(payload)
          : <String, dynamic>{};
      final url = data['url']?.toString() ?? '';
      if (url.isEmpty ||
          !await launchUrl(Uri.parse(url),
              mode: LaunchMode.externalApplication)) {
        throw StateError('No se pudo abrir el documento.');
      }
    } catch (e) {
      if (mounted) showMessage(context, _errorText(e));
    }
  }

  Future<void> _edit(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    final name = TextEditingController(text: row['nombre']?.toString() ?? '');
    final order = TextEditingController(text: '${row['orden'] ?? 0}');
    var active = row['activa'] == true;
    try {
      final changed = await showDialogDisposing<bool>(
          context: context,
          controllers: [name, order],
          builder: (dialog) => StatefulBuilder(
                builder: (context, change) => AlertDialog(
                  title: const ContigoText('Editar plantilla oficial'),
                  content: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${row['codigo']} · ${_tr('Versión')} ${row['version']}'),
                    const SizedBox(height: 12),
                    TextField(
                        controller: name,
                        decoration: const InputDecoration(label: ContigoText('Nombre'))),
                    const SizedBox(height: 10),
                    TextField(
                        controller: order,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(label: ContigoText('Orden'))),
                    SwitchListTile(
                        title: const ContigoText('Versión activa'),
                        value: active,
                        onChanged: (value) => change(() => active = value)),
                  ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialog, false),
                        child: const ContigoText('Cancelar')),
                    FilledButton(
                        onPressed: () => Navigator.pop(dialog, true),
                        child: const ContigoText('Guardar')),
                  ],
                ),
              ));
      if (changed != true) return;
      final parsed = int.tryParse(order.text.trim());
      if (name.text.trim().length < 2 ||
          parsed == null ||
          parsed < 0 ||
          parsed > 1000) {
        if (mounted) {
          showMessage(context, _tr('Revisa el nombre y el orden (0–1000).'));
        }
        return;
      }
      setState(() => busy = true);
      await widget.session.api.patch('/admin/plantillas/$id', {
        'nombre': name.text.trim(),
        'orden': parsed,
        'activa': active,
      });
      if (mounted) {
        showMessage(context, _tr('Plantilla actualizada.'));
        _reload();
      }
    } catch (e) {
      if (mounted) showMessage(context, _errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _upload() async {
    final code = TextEditingController();
    final name = TextEditingController();
    final version = TextEditingController(text: '1');
    final order = TextEditingController(text: '0');
    final mappings = TextEditingController();
    final zones = TextEditingController();
    String packageType = 'INTERNACIONAL';
    String method = 'campo';
    PlatformFile? pdf;
    bool sending = false;
    await showDialogDisposing<void>(
          context: context,
          controllers: [code, name, version, order, mappings, zones],
          builder: (dialog) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                    title: const ContigoText('Registrar versión oficial'),
                    content: SizedBox(
                        width: 430,
                        child: SingleChildScrollView(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              const ContigoText(
                                  'Selecciona el PDF aprobado y su mapa de campos oficial. Una nueva versión activa reemplaza a la anterior.'),
                              const SizedBox(height: 12),
                              TextField(
                                  controller: code,
                                  decoration: const InputDecoration(
                                      label:
                                          ContigoText('Código (ej. solicitud_internacional)'))),
                              TextField(
                                  controller: name,
                                  decoration: const InputDecoration(
                                      label: ContigoText('Nombre oficial'))),
                              TextField(
                                  controller: version,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                      label: ContigoText('Versión'))),
                              TextField(
                                  controller: order,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                      label: ContigoText('Orden'))),
                              DropdownButtonFormField<String>(
                                  initialValue: packageType,
                                  decoration: const InputDecoration(
                                      label: ContigoText('Paquete')),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'INTERNACIONAL',
                                        child: ContigoText('Internacional')),
                                    DropdownMenuItem(
                                        value: 'MEXICO', child: ContigoText('México')),
                                  ],
                                  onChanged: sending
                                      ? null
                                      : (v) => update(() =>
                                          packageType = v ?? packageType)),
                              DropdownButtonFormField<String>(
                                  initialValue: method,
                                  decoration: const InputDecoration(
                                      label: ContigoText('Método del PDF')),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'campo',
                                        child: ContigoText('Campos del formulario')),
                                    DropdownMenuItem(
                                        value: 'coordenadas',
                                        child: ContigoText('Coordenadas')),
                                  ],
                                  onChanged: sending
                                      ? null
                                      : (v) =>
                                          update(() => method = v ?? method)),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                  onPressed: sending
                                      ? null
                                      : () async {
                                          final selected =
                                              await FilePicker.pickFile(
                                                  type: FileType.custom,
                                                  allowedExtensions: ['pdf']);
                                          if (selected != null) {
                                            update(() => pdf = selected);
                                          }
                                        },
                                  icon: const Icon(Icons.attach_file),
                                  label: Text(
                                      pdf?.name ?? _tr('Seleccionar PDF oficial'))),
                              TextField(
                                  controller: mappings,
                                  maxLines: 5,
                                  decoration: const InputDecoration(
                                      label:
                                          ContigoText('Mapa de campos (JSON, lista de objetos)'),
                                      hintText:
                                          '[{"origen":"paciente.nombres","tipo":"texto","destino":{"campoPdf":"Nombre"}}]')),
                              TextField(
                                  controller: zones,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                      label: ContigoText('Zonas OCR (JSON opcional)'))),
                              if (sending) const LinearProgressIndicator(),
                            ]))),
                    actions: [
                      TextButton(
                          onPressed:
                              sending ? null : () => Navigator.pop(dialog),
                          child: const ContigoText('Cancelar')),
                      FilledButton(
                          onPressed: sending
                              ? null
                              : () async {
                                  try {
                                    final v = int.parse(version.text.trim());
                                    final o = int.parse(order.text.trim());
                                    if (!RegExp(r'^[a-z][a-z0-9_]{1,59}$')
                                            .hasMatch(code.text.trim()) ||
                                        name.text.trim().length < 2 ||
                                        v < 1 ||
                                        v > 10000 ||
                                        o < 0 ||
                                        o > 1000) {
                                      throw const FormatException(
                                          'Revisa código, nombre, versión y orden.');
                                    }
                                    final map = jsonDecode(mappings.text);
                                    if (!adminHasTemplateMap(mappings.text)) {
                                      throw const FormatException(
                                          'El mapa debe contener campos con origen, tipo y destino válidos.');
                                    }
                                    if (zones.text.trim().isNotEmpty &&
                                        jsonDecode(zones.text) is! List) {
                                      throw const FormatException(
                                          'Las zonas OCR deben ser una lista JSON.');
                                    }
                                    final selectedPdf = pdf;
                                    if (selectedPdf == null) {
                                      throw const FormatException(
                                          'Selecciona un PDF válido.');
                                    }
                                    if (await selectedPdf.length() == 0) {
                                      throw const FormatException(
                                          'El PDF seleccionado está vacío.');
                                    }
                                    if (!selectedPdf.name
                                        .toLowerCase()
                                        .endsWith('.pdf')) {
                                      throw const FormatException(
                                          'El archivo debe ser PDF.');
                                    }
                                    update(() => sending = true);
                                    await _sendTemplate(selectedPdf, {
                                      'codigo': code.text.trim(),
                                      'nombre': name.text.trim(),
                                      'version': '$v',
                                      'orden': '$o',
                                      'paquete': packageType,
                                      'metodo': method,
                                      'mapaCampos': jsonEncode(map),
                                      if (zones.text.trim().isNotEmpty)
                                        'zonasOcr': zones.text.trim(),
                                    });
                                    if (!dialog.mounted) return;
                                    Navigator.pop(dialog);
                                    if (mounted) {
                                      showMessage(context,
                                          _tr('Plantilla oficial registrada.'));
                                      _reload();
                                    }
                                  } catch (e) {
                                    if (dialog.mounted) {
                                      update(() => sending = false);
                                      ScaffoldMessenger.of(dialog).showSnackBar(
                                          SnackBar(
                                              content: Text(_errorText(e))));
                                    }
                                  }
                                },
                          child: const ContigoText('Registrar')),
                    ],
                  )));
  }

  Future<void> _sendTemplate(PlatformFile pdf, Map<String, String> fields,
      {bool retry = true}) async {
    final pdfBytes = await pdf.readAsBytes();
    final request = http.MultipartRequest(
        'POST', widget.session.api.resolveUri('/admin/plantillas'));
    request.headers['Accept'] = 'application/json';
    if (widget.session.api.accessToken != null) {
      request.headers['Authorization'] =
          'Bearer ${widget.session.api.accessToken}';
    }
    request.fields.addAll(fields);
    request.files.add(http.MultipartFile.fromBytes('archivo', pdfBytes,
        filename: pdf.name, contentType: MediaType('application', 'pdf')));
    late http.Response response;
    try {
      response = await http.Response.fromStream(
          await request.send().timeout(const Duration(seconds: 90)));
    } on TimeoutException {
      throw const ApiException(
          'La carga del PDF oficial excedió el tiempo permitido.',
          0,
          'UPLOAD_TIMEOUT');
    } on SocketException {
      throw const ApiException(
          'No se pudo subir el PDF oficial. Revisa tu conexión.',
          0,
          'UPLOAD_NETWORK_ERROR');
    } on HandshakeException {
      throw const ApiException(
          'No se pudo establecer una conexión segura con la API.',
          0,
          'API_TLS_ERROR');
    } on http.ClientException {
      throw const ApiException(
          'No se pudo subir el PDF oficial. Revisa tu conexión.',
          0,
          'UPLOAD_NETWORK_ERROR');
    }
    if (response.statusCode == 401 &&
        retry &&
        await widget.session.refreshSession()) {
      await _sendTemplate(pdf, fields, retry: false);
      return;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      dynamic obj;
      try {
        obj = jsonDecode(response.body);
      } catch (_) {
        obj = null;
      }
      final m = obj is Map ? obj : <String, dynamic>{};
      throw ApiException(
          m['mensaje']?.toString() ??
              '${_tr('El servidor rechazó la plantilla')} (${response.statusCode})',
          response.statusCode,
          m['codigo']?.toString());
    }
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Plantillas oficiales',
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const FamilyStepHeader(
                  screen: 55,
                  title: 'Plantillas oficiales',
                  subtitle:
                      'Plantillas de formularios oficiales cargadas mediante la API.',
                  icon: Icons.picture_as_pdf_outlined),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: DropdownButtonFormField<String>(
                        initialValue: filter,
                        decoration: const InputDecoration(label: ContigoText('Paquete')),
                        items: const [
                          DropdownMenuItem(
                              value: 'todos', child: ContigoText('Todos')),
                          DropdownMenuItem(
                              value: 'INTERNACIONAL',
                              child: ContigoText('Internacional')),
                          DropdownMenuItem(
                              value: 'MEXICO', child: ContigoText('México')),
                        ],
                        onChanged: (v) {
                          filter = v ?? 'todos';
                          _reload();
                        })),
                const SizedBox(width: 8),
                IconButton(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    tooltip: _tr('Actualizar'))
              ]),
              FilledButton.icon(
                  onPressed: busy ? null : _upload,
                  icon: const Icon(Icons.upload_file),
                  label: const ContigoText('Registrar nueva versión')),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: _future,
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
                          onPressed: _reload, child: const ContigoText('Reintentar'))
                    ]));
                  }
                  final rows = snap.data is List
                      ? (snap.data as List)
                          .whereType<Map>()
                          .map((v) => Map<String, dynamic>.from(v))
                          .toList()
                      : <Map<String, dynamic>>[];
                  return RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                        await _future;
                      },
                      child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (rows.isEmpty)
                              const Padding(
                                  padding: EdgeInsets.all(20),
                                  child: ContigoText(
                                      'No hay plantillas para este filtro.')),
                            ...rows.map((row) => Card(
                                    child: ListTile(
                                  leading: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      color: ContigoColors.vino),
                                  title: Text(row['nombre']?.toString() ??
                                      row['codigo']?.toString() ??
                                      _tr('Plantilla')),
                                  subtitle: Text(
                                      '${_tr('Versión')} ${row['version']} · ${_tr(_packageLabel(row['paquete']))} · ${row['activa'] == true ? _tr('Activa') : _tr('Inactiva')}'),
                                  trailing: PopupMenuButton<String>(
                                      onSelected: (choice) {
                                        if (choice == 'abrir') _openPdf(row);
                                        if (choice == 'editar') _edit(row);
                                      },
                                      itemBuilder: (_) => const [
                                            PopupMenuItem(
                                                value: 'abrir',
                                                child: ContigoText('Ver PDF oficial')),
                                            PopupMenuItem(
                                                value: 'editar',
                                                child:
                                                    ContigoText('Editar / activar')),
                                          ]),
                                  onTap: () => _openPdf(row),
                                ))),
                          ]));
                })),
      ])));
}

/// Nombre legible del código de paquete que devuelve la API.
String _packageLabel(dynamic code) => switch (code?.toString()) {
      null || '' => 'Sin paquete',
      'MEXICO' => 'México',
      'INTERNACIONAL' => 'Internacional',
      'HONDURAS' => 'Honduras',
      final other => other,
    };
