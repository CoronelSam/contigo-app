import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'admin_document_type_template.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

class AdminDocumentTypesPage extends StatefulWidget {
  final Session session;
  const AdminDocumentTypesPage({super.key, required this.session});

  @override
  State<AdminDocumentTypesPage> createState() => _AdminDocumentTypesPageState();
}

class _AdminDocumentTypesPageState extends State<AdminDocumentTypesPage> {
  late Future<dynamic> _types;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _types = widget.session.api.get('/admin/tipos-documento');
    if (mounted) setState(() {});
  }

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final isNew = item == null;
    final code = TextEditingController(text: '${item?['codigo'] ?? ''}');
    final spanish = TextEditingController(text: '${item?['nombreEs'] ?? ''}');
    final english = TextEditingController(text: '${item?['nombreEn'] ?? ''}');
    final aboutEs =
        TextEditingController(text: '${item?['paraQueSirveEs'] ?? ''}');
    final aboutEn =
        TextEditingController(text: '${item?['paraQueSirveEn'] ?? ''}');
    String category = item?['categoria']?.toString() ?? 'otro';
    bool active = item?['activo'] != false;
    bool saving = false;
    final form = GlobalKey<FormState>();
    await showDialogDisposing<void>(
          context: context,
          controllers: [code, spanish, english, aboutEs, aboutEn],
          builder: (dialogContext) => StatefulBuilder(
              builder: (ctx, update) => AlertDialog(
                    title: Text(
                        isNew ? _tr('Nuevo tipo de documento') : _tr('Editar documento')),
                    content: SingleChildScrollView(
                        child: Form(
                            key: form,
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextFormField(
                                      controller: code,
                                      enabled: isNew,
                                      decoration:
                                          fieldDecoration('Código interno'),
                                      validator: (v) => RegExp(
                                                  r'^[a-z][a-z0-9_]{1,59}$')
                                              .hasMatch(v ?? '')
                                          ? null
                                          : _tr('Usa minúsculas y guiones bajos')),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                      controller: spanish,
                                      decoration:
                                          fieldDecoration('Nombre en español'),
                                      maxLength: 200,
                                      validator: (v) => (v ?? '').trim().isEmpty
                                          ? _tr('Obligatorio')
                                          : null),
                                  TextFormField(
                                      controller: english,
                                      decoration:
                                          fieldDecoration('Nombre en inglés'),
                                      maxLength: 200,
                                      validator: (v) => (v ?? '').trim().isEmpty
                                          ? _tr('Obligatorio')
                                          : null),
                                  DropdownButtonFormField<String>(
                                      initialValue: category,
                                      decoration: fieldDecoration('Categoría'),
                                      items: const [
                                        DropdownMenuItem(
                                            value: 'medico',
                                            child: ContigoText('Médico')),
                                        DropdownMenuItem(
                                            value: 'formulario',
                                            child: ContigoText('Formulario')),
                                        DropdownMenuItem(
                                            value: 'consentimiento_firmado',
                                            child:
                                                ContigoText('Consentimiento firmado')),
                                        DropdownMenuItem(
                                            value: 'identidad',
                                            child: ContigoText('Identidad')),
                                        DropdownMenuItem(
                                            value: 'financiero',
                                            child: ContigoText('Financiero')),
                                        DropdownMenuItem(
                                            value: 'otro', child: ContigoText('Otro')),
                                      ],
                                      onChanged: saving
                                          ? null
                                          : (v) => update(
                                              () => category = v ?? category)),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                      controller: aboutEs,
                                      maxLength: 2000,
                                      maxLines: 2,
                                      decoration: fieldDecoration(
                                          'Descripción en español (opcional)')),
                                  TextFormField(
                                      controller: aboutEn,
                                      maxLength: 2000,
                                      maxLines: 2,
                                      decoration: fieldDecoration(
                                          'Descripción en inglés (opcional)')),
                                  if (!isNew)
                                    SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: const ContigoText('Documento activo'),
                                        value: active,
                                        onChanged: saving
                                            ? null
                                            : (v) => update(() => active = v)),
                                ]))),
                    actions: [
                      TextButton(
                          onPressed: saving
                              ? null
                              : () => Navigator.pop(dialogContext),
                          child: const ContigoText('Cancelar')),
                      FilledButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  if (!form.currentState!.validate()) return;
                                  if (!isNew &&
                                      active != (item['activo'] != false)) {
                                    final okay = await showDialog<bool>(
                                        context: dialogContext,
                                        builder: (context) => AlertDialog(
                                              title: const ContigoText(
                                                  'Confirmar estado'),
                                              content: const ContigoText(
                                                  'Cambiar el estado puede afectar qué documentos se solicitan. ¿Continuar?'),
                                              actions: [
                                                TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            context, false),
                                                    child:
                                                        const ContigoText('Cancelar')),
                                                FilledButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            context, true),
                                                    child: const ContigoText(
                                                        'Confirmar')),
                                              ],
                                            ));
                                    if (okay != true) return;
                                  }
                                  if (!dialogContext.mounted) return;
                                  update(() => saving = true);
                                  final payload = <String, dynamic>{
                                    if (isNew) 'codigo': code.text.trim(),
                                    'nombreEs': spanish.text.trim(),
                                    'nombreEn': english.text.trim(),
                                    'categoria': category,
                                    'paraQueSirveEs':
                                        aboutEs.text.trim().isEmpty
                                            ? null
                                            : aboutEs.text.trim(),
                                    'paraQueSirveEn':
                                        aboutEn.text.trim().isEmpty
                                            ? null
                                            : aboutEn.text.trim(),
                                    if (!isNew) 'activo': active,
                                  };
                                  try {
                                    if (isNew) {
                                      await widget.session.api.post(
                                          '/admin/tipos-documento', payload);
                                    } else {
                                      await widget.session.api.patch(
                                          '/admin/tipos-documento/${item['id']}',
                                          payload);
                                    }
                                    if (!dialogContext.mounted) return;
                                    Navigator.pop(dialogContext);
                                    if (mounted) {
                                      _load();
                                      showMessage(
                                          context, _tr('Catálogo actualizado'));
                                    }
                                  } catch (e) {
                                    if (dialogContext.mounted) {
                                      ScaffoldMessenger.of(dialogContext)
                                          .showSnackBar(
                                              SnackBar(content: Text('$e')));
                                      update(() => saving = false);
                                    }
                                  }
                                },
                          child: const ContigoText('Guardar')),
                    ],
                  )));
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
        title: 'Catálogo de documentos',
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                const FamilyStepHeader(
                    screen: 54,
                    title: 'Catálogo de documentos',
                    subtitle: 'Administra los tipos de documento del sistema.',
                    icon: Icons.folder_copy_outlined),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                    onPressed: () => _edit(),
                    icon: const Icon(Icons.add),
                    label: const ContigoText('Agregar documento')),
              ])),
          Expanded(
              child: FutureBuilder<dynamic>(
                  future: _types,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                          child: ErrorNotice(snapshot.error.toString()));
                    }
                    final items = snapshot.data is List
                        ? (snapshot.data as List)
                            .whereType<Map>()
                            .map((m) => Map<String, dynamic>.from(m))
                            .toList()
                        : <Map<String, dynamic>>[];
                    return RefreshIndicator(
                        onRefresh: () async {
                          _load();
                          await _types;
                        },
                        child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            children: [
                              if (items.isEmpty)
                                const ContigoPanel(
                                    color: ContigoColors.rosa,
                                    child: ContigoText(
                                        'No hay tipos de documento registrados.')),
                              ...items.map((item) => Card(
                                      child: ListTile(
                                    leading: Icon(
                                        item['activo'] == false
                                            ? Icons.folder_off_outlined
                                            : Icons.description_outlined,
                                        color: ContigoColors.vino),
                                    title: Text(
                                        '${item[ContigoLanguage.current.value == 'en' ? 'nombreEn' : 'nombreEs'] ?? item['nombreEs'] ?? item['codigo'] ?? ''}'),
                                    subtitle: Text(
                                        '${item['codigo'] ?? ''} · ${item['categoria'] ?? ''} · '
                                        '${item['activo'] == false ? _tr('Inactivo') : _tr('Activo')}'),
                                    trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                              tooltip:
                                                  item['plantillaId'] == null
                                                  ? _tr('Sin plantilla: el OCR no corre')
                                                  : _tr('Plantilla para OCR vinculada'),
                                              icon: Icon(
                                                  item['plantillaId'] == null
                                                      ? Icons.link_off
                                                      : Icons.link,
                                                  color: ContigoColors.vino),
                                              onPressed: () async {
                                                if (await showAdminDocumentTypeTemplateDialog(
                                                    context,
                                                    widget.session,
                                                    item)) {
                                                  _load();
                                                }
                                              }),
                                          const Icon(Icons.edit_outlined),
                                        ]),
                                    onTap: () => _edit(item),
                                  ))),
                            ]));
                  })),
        ]),
      ));
}
