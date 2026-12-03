import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';

Map<String, dynamic> _map(dynamic data) =>
    data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(dynamic data) => data is List
    ? data.whereType<Map>().map(_map).toList()
    : <Map<String, dynamic>>[];
String _date(dynamic value) {
  final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  return d == null
      ? 'Sin fecha'
      : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class VolunteerHomePage extends StatefulWidget {
  final Session session;
  const VolunteerHomePage({super.key, required this.session});
  @override
  State<VolunteerHomePage> createState() => _VolunteerHomePageState();
}

class _VolunteerHomePageState extends State<VolunteerHomePage> {
  late Future<dynamic> summary;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    summary = widget.session.api.get('/voluntario/resumen');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
        title: 'Voluntario',
        actions: [
          IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: widget.session.signOut)
        ],
        child: FutureBuilder<dynamic>(
            future: summary,
            builder: (context, snap) {
              final stats = _map(snap.data);
              return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await summary;
                  },
                  child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(18),
                      children: [
                        const FamilyStepHeader(
                            screen: 35,
                            title: 'Inicio del voluntario',
                            subtitle:
                                'Gestiona únicamente los casos que tienes asignados.',
                            icon: Icons.volunteer_activism_outlined),
                        const SizedBox(height: 14),
                        if (snap.connectionState != ConnectionState.done)
                          const LinearProgressIndicator(),
                        if (snap.hasError) ErrorNotice(snap.error.toString()),
                        Wrap(spacing: 10, runSpacing: 10, children: [
                          _stat('Asignados', stats['casosAsignados'],
                              ContigoColors.azul),
                          _stat('Por revisar', stats['pendientesRevision'],
                              ContigoColors.rosa),
                          _stat(
                              'Capturas pendientes',
                              stats['capturasPendientes'],
                              ContigoColors.amarillo),
                          _stat('Revisados', stats['revisados'],
                              ContigoColors.lila),
                        ]),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                            onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => VolunteerCasesPage(
                                        session: widget.session))),
                            icon: const Icon(Icons.folder_open_outlined),
                            label: const Text('Ver casos asignados')),
                        const SizedBox(height: 12),
                        const ContigoPanel(
                            color: ContigoColors.azul,
                            child: Text(
                                'El voluntario verifica el OCR y solicita nuevas capturas. La validación final del documento corresponde al coordinador.')),
                      ]));
            }),
      );
  Widget _stat(String label, dynamic count, Color color) => Container(
      width: 148,
      padding: const EdgeInsets.all(13),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${count ?? '—'}',
            style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: ContigoColors.vinoOscuro)),
        Text(label, style: const TextStyle(fontSize: 12)),
      ]));
}

class VolunteerCasesPage extends StatefulWidget {
  final Session session;
  const VolunteerCasesPage({super.key, required this.session});
  @override
  State<VolunteerCasesPage> createState() => _VolunteerCasesPageState();
}

class _VolunteerCasesPageState extends State<VolunteerCasesPage> {
  String search = '';
  String state = '';
  late Future<dynamic> data;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final params = <String>[];
    if (search.trim().length >= 2)
      params.add('q=${Uri.encodeQueryComponent(search.trim())}');
    if (state.isNotEmpty)
      params.add('estado=${Uri.encodeQueryComponent(state)}');
    data = widget.session.api.get(
        '/voluntario/casos${params.isEmpty ? '' : '?${params.join('&')}'}');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Casos asignados',
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              const FamilyStepHeader(
                  screen: 36,
                  title: 'Mis casos',
                  subtitle: 'Busca por código o nombre del niño.',
                  icon: Icons.folder_shared_outlined),
              const SizedBox(height: 10),
              TextField(
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      labelText: 'Buscar caso (2 caracteres o más)'),
                  onChanged: (v) {
                    search = v;
                  },
                  onSubmitted: (_) => _reload()),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                    child: OutlinedButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.search),
                        label: const Text('Buscar'))),
                const SizedBox(width: 8),
                IconButton(
                    onPressed: () {
                      search = '';
                      state = '';
                      _reload();
                    },
                    tooltip: 'Volver a listar',
                    icon: const Icon(Icons.refresh))
              ]),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: data,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done)
                    return const Center(child: CircularProgressIndicator());
                  if (snap.hasError)
                    return ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          ErrorNotice(snap.error.toString()),
                          ElevatedButton(
                              onPressed: _reload,
                              child: const Text('Reintentar'))
                        ]);
                  final cases = _maps(_map(snap.data)['datos']);
                  return RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                        await data;
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(14),
                        children: [
                          if (cases.isEmpty)
                            const ContigoPanel(
                                color: ContigoColors.azul,
                                child: Text(
                                    'No hay casos asignados con estos filtros.')),
                          ...cases.map((c) {
                            final patient = _map(c['paciente']);
                            final pending = _map(c['pendientes']);
                            return Card(
                                child: ListTile(
                              leading: const CircleAvatar(
                                  backgroundColor: ContigoColors.rosa,
                                  child: Icon(Icons.folder_open,
                                      color: ContigoColors.vino)),
                              title: Text(
                                  '${c['codigo'] ?? ''} · ${patient['nombreCompleto'] ?? 'Paciente'}'),
                              subtitle: Text(
                                  'Asignación: ${c['estadoAsignacion'] ?? ''}\n'
                                  'Documentos pendientes: ${pending['documentos'] ?? 0} · OCR: ${pending['revisionesOcr'] ?? 0}'),
                              isThreeLine: true,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => VolunteerCasePage(
                                            session: widget.session,
                                            caseData: c)));
                                if (mounted) _reload();
                              },
                            ));
                          }),
                        ],
                      ));
                })),
      ]));
}

class VolunteerCasePage extends StatefulWidget {
  final Session session;
  final Map<String, dynamic> caseData;
  const VolunteerCasePage(
      {super.key, required this.session, required this.caseData});
  @override
  State<VolunteerCasePage> createState() => _VolunteerCasePageState();
}

class _VolunteerCasePageState extends State<VolunteerCasePage> {
  late Future<dynamic> docs;
  late Future<dynamic> corrections;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  String get requestId => widget.caseData['solicitudId'].toString();
  void _reload() {
    docs = widget.session.api.get('/solicitudes/$requestId/documentos');
    corrections =
        widget.session.api.get('/solicitudes/$requestId/correcciones');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
        title: 'Caso asignado',
        child: RefreshIndicator(
            onRefresh: () async {
              _reload();
              try {
                await Future.wait([docs, corrections]);
              } catch (_) {/* Se muestra en cada bloque */}
            },
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  FamilyStepHeader(
                      screen: 37,
                      title: 'Revisión de documentos',
                      subtitle:
                          'Caso ${widget.caseData['codigo'] ?? ''}. Verifica el expediente del paciente asignado.',
                      icon: Icons.fact_check_outlined),
                  const SizedBox(height: 10),
                  ContigoPanel(
                      color: ContigoColors.rosa,
                      child: Text(
                          '${_map(widget.caseData['paciente'])['nombreCompleto'] ?? 'Paciente'}\n'
                          'Estado de solicitud: ${widget.caseData['estadoSolicitud'] ?? ''}')),
                  const SizedBox(height: 10),
                  FutureBuilder<dynamic>(
                      future: docs,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done)
                          return const LinearProgressIndicator();
                        if (snap.hasError)
                          return ErrorNotice(snap.error.toString());
                        final items = _maps(_map(snap.data)['requisitos']);
                        return Column(children: [
                          if (items.isEmpty)
                            const ContigoPanel(
                                color: ContigoColors.azul,
                                child: Text(
                                    'Este caso todavía no tiene requisitos documentales activos.')),
                          ...items.map((r) {
                            final doc = _map(r['documento']);
                            final type = _map(r['tipoDocumento']);
                            final extraction = _map(doc['extraccion']);
                            return Card(
                                child: Column(children: [
                              ListTile(
                                title: Text(
                                    type['nombre']?.toString() ?? 'Documento'),
                                subtitle: Text(
                                    'Estado: ${r['estado'] ?? 'FALTA'} · '
                                    'Hojas: ${_maps(doc['paginas']).length} · OCR: ${extraction['estado'] ?? 'No iniciado'}'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: doc['id'] == null
                                    ? null
                                    : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                VolunteerDocumentPage(
                                                    session: widget.session,
                                                    documentId:
                                                        doc['id'].toString(),
                                                    requestId: requestId,
                                                    documentName: type['nombre']
                                                            ?.toString() ??
                                                        'Documento'))),
                              ),
                              if (doc['id'] != null && extraction['id'] != null)
                                Padding(
                                    padding: const EdgeInsets.only(
                                        left: 14, right: 14, bottom: 8),
                                    child: OutlinedButton.icon(
                                        onPressed: () async {
                                          await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                  builder: (_) => OcrReviewPage(
                                                      session: widget.session,
                                                      extractionId:
                                                          extraction['id']
                                                              .toString())));
                                          if (mounted) _reload();
                                        },
                                        icon: const Icon(
                                            Icons.document_scanner_outlined),
                                        label: const Text('Revisar OCR'))),
                            ]));
                          }),
                        ]);
                      }),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => VolunteerCorrectionsHistoryPage(
                                  session: widget.session,
                                  requestId: requestId))),
                      icon: const Icon(Icons.history),
                      label: const Text('40 · Abrir historial de acciones')),
                  Text('Correcciones recientes',
                      style: Theme.of(context).textTheme.titleMedium),
                  FutureBuilder<dynamic>(
                      future: corrections,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done)
                          return const LinearProgressIndicator();
                        if (snap.hasError)
                          return ErrorNotice(snap.error.toString());
                        final items = _maps(snap.data);
                        if (items.isEmpty)
                          return const Text(
                              'Aún no hay correcciones registradas.');
                        return Column(
                            children: items
                                .map((c) => Card(
                                        child: ListTile(
                                      leading: const Icon(Icons.history,
                                          color: ContigoColors.vino),
                                      title: Text(
                                          '${c['tipo'] ?? 'Corrección'} · ${c['estado'] ?? ''}'),
                                      subtitle: Text(
                                          '${c['motivo'] ?? ''}\n${c['observaciones'] ?? ''}\n${_date(c['creadaEn'])}'),
                                    )))
                                .toList());
                      }),
                ])),
      );
}

class VolunteerDocumentPage extends StatefulWidget {
  final Session session;
  final String documentId, requestId, documentName;
  const VolunteerDocumentPage(
      {super.key,
      required this.session,
      required this.documentId,
      required this.requestId,
      required this.documentName});
  @override
  State<VolunteerDocumentPage> createState() => _VolunteerDocumentPageState();
}

class _VolunteerDocumentPageState extends State<VolunteerDocumentPage> {
  late Future<dynamic> data;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    data = widget.session.api.get('/documentos/${widget.documentId}');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
        title: 'Documento',
        child: FutureBuilder<dynamic>(
            future: data,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const Center(child: CircularProgressIndicator());
              if (snap.hasError)
                return Center(child: ErrorNotice(snap.error.toString()));
              final doc = _map(snap.data);
              final pages = _maps(doc['paginas']);
              final extraction = _map(doc['extraccion']);
              return ListView(padding: const EdgeInsets.all(18), children: [
                FamilyStepHeader(
                    screen: 37,
                    title: widget.documentName,
                    subtitle:
                        'Comprueba que las páginas correspondan al paciente correcto y sean legibles.',
                    icon: Icons.description_outlined),
                const SizedBox(height: 14),
                ContigoPanel(
                    color: ContigoColors.azul,
                    child: Text('Estado: ${doc['estado'] ?? ''}\n'
                        'Versión: ${doc['version'] ?? ''}\nPáginas: ${pages.length}')),
                const SizedBox(height: 14),
                ...pages.map((p) => Card(
                        child: ListTile(
                      leading: const Icon(Icons.image_outlined,
                          color: ContigoColors.vino),
                      title: Text('Página ${p['orden'] ?? ''}'),
                      subtitle: Text(p['mime']?.toString() ?? ''),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: p['archivoId'] == null
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => VolunteerFilePage(
                                      session: widget.session,
                                      fileId: p['archivoId'].toString(),
                                      mime: p['mime']?.toString() ??
                                          'image/jpeg'))),
                    ))),
                if (extraction['id'] != null)
                  ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => OcrReviewPage(
                                  session: widget.session,
                                  extractionId: extraction['id'].toString()))),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Text('Revisar OCR')),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                    onPressed: () async {
                      final sent = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => RequestRecapturePage(
                                  session: widget.session,
                                  documentId: widget.documentId,
                                  title: widget.documentName)));
                      if (sent == true && context.mounted)
                        Navigator.pop(context);
                    },
                    icon: const Icon(Icons.camera_enhance_outlined),
                    label: const Text('41 · Solicitar nueva captura')),
                const SizedBox(height: 8),
                const Text(
                    'La validación o rechazo final de un documento corresponde al coordinador.'),
              ]);
            }),
      );
}

class VolunteerFilePage extends StatefulWidget {
  final Session session;
  final String fileId, mime;
  const VolunteerFilePage(
      {super.key,
      required this.session,
      required this.fileId,
      required this.mime});
  @override
  State<VolunteerFilePage> createState() => _VolunteerFilePageState();
}

class _VolunteerFilePageState extends State<VolunteerFilePage> {
  late final Future<dynamic> url =
      widget.session.api.get('/archivos/${widget.fileId}/url');
  @override
  Widget build(BuildContext context) => ContigoScaffold(
        title: 'Ver página',
        child: FutureBuilder<dynamic>(
            future: url,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const Center(child: CircularProgressIndicator());
              if (snap.hasError)
                return Center(child: ErrorNotice(snap.error.toString()));
              final address = _map(snap.data)['url']?.toString() ?? '';
              if (address.isEmpty)
                return const Center(child: Text('No se encontró la página.'));
              if (widget.mime.toLowerCase().contains('pdf'))
                return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const ContigoPanel(
                          color: ContigoColors.amarillo,
                          child: Text(
                              'Este documento es un PDF; se abrirá con el visor disponible en el dispositivo.')),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                          onPressed: () async {
                            final opened = await launchUrl(Uri.parse(address),
                                mode: LaunchMode.externalApplication);
                            if (!opened && context.mounted) {
                              showMessage(context, 'No se pudo abrir el PDF.');
                            }
                          },
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Abrir PDF')),
                    ]));
              return InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 5,
                  child: Center(
                      child: Image.network(address,
                          errorBuilder: (_, error, stack) =>
                              ErrorNotice(error.toString()))));
            }),
      );
}

class OcrReviewPage extends StatefulWidget {
  final Session session;
  final String extractionId;
  const OcrReviewPage(
      {super.key, required this.session, required this.extractionId});
  @override
  State<OcrReviewPage> createState() => _OcrReviewPageState();
}

class _OcrReviewPageState extends State<OcrReviewPage> {
  late Future<dynamic> data;
  bool saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    data = widget.session.api.get('/extracciones/${widget.extractionId}');
    if (mounted) setState(() {});
  }

  Future<void> _act(Future<dynamic> Function() action, String message) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await action();
      if (!mounted) return;
      showMessage(context, message);
      _reload();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _correct(Map<String, dynamic> field) async {
    final text = TextEditingController(
        text: field['valorFinal']?.toString() ??
            field['valorLeido']?.toString() ??
            '');
    final type = field['tipo']?.toString() ?? 'texto';
    final value = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text('Corregir ${field['campo'] ?? 'campo'}'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                if (type == 'casilla')
                  const Text('Para casillas escribe true o false.'),
                if (type == 'opcion' && field['opciones'] is List)
                  Text('Opciones: ${(field['opciones'] as List).join(', ')}'),
                TextField(
                    controller: text,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Valor correcto')),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar')),
                ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, text.text),
                    child: const Text('Guardar'))
              ],
            ));
    text.dispose();
    if (value == null) return;
    dynamic typed = value.trim();
    if (type == 'numero') typed = num.tryParse(value.trim()) ?? value.trim();
    if (type == 'casilla') {
      if (value.trim() == 'true') typed = true;
      if (value.trim() == 'false') typed = false;
    }
    await _act(
        () => widget.session.api.patch(
            '/extracciones/${widget.extractionId}/campos/${field['id']}',
            {'valor': typed}),
        'Campo corregido');
  }

  Future<void> _finishReview(int fieldsCount) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.session.api
          .post('/extracciones/${widget.extractionId}/confirmar', {});
      if (!mounted) return;
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  VolunteerReviewConfirmationPage(fieldsCount: fieldsCount)));
      if (mounted) _reload();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
        title: 'Revisar OCR',
        child: FutureBuilder<dynamic>(
            future: data,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const Center(child: CircularProgressIndicator());
              if (snap.hasError)
                return Center(
                    child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: ErrorNotice(snap.error.toString())));
              final info = _map(snap.data);
              final fields = _maps(info['campos']);
              final finished = info['estado'] == 'confirmada';
              return ListView(padding: const EdgeInsets.all(18), children: [
                FamilyStepHeader(
                    screen: 38,
                    title: 'Revisar texto extraído',
                    subtitle:
                        'Verifica cada dato propuesto por el OCR antes de confirmarlo.',
                    icon: Icons.document_scanner_outlined),
                const SizedBox(height: 12),
                ContigoPanel(
                    color: ContigoColors.azul,
                    child: Text('Estado: ${info['estado'] ?? ''}\n'
                        'Procesamiento: ${info['progreso'] ?? 0}% · Campos: ${fields.length}')),
                if (error != null) ErrorNotice(error!),
                const SizedBox(height: 12),
                ...fields.map((f) {
                  final reviewed =
                      f['estado'] == 'confirmado' || f['estado'] == 'corregido';
                  final suspicious = f['dudoso'] == true;
                  return Card(
                      child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                    child: Text(
                                        f['campo']?.toString() ?? 'Campo',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold))),
                                Icon(
                                    reviewed
                                        ? Icons.check_circle
                                        : suspicious
                                            ? Icons.error_outline
                                            : Icons.info_outline,
                                    color: reviewed
                                        ? ContigoColors.verde
                                        : suspicious
                                            ? Colors.orange
                                            : ContigoColors.vino)
                              ]),
                              Text('Leído: ${f['valorLeido'] ?? '(vacío)'}'),
                              if (f['valorFinal'] != null)
                                Text('Revisado: ${f['valorFinal']}'),
                              Text(
                                  'Estado: ${f['estado'] ?? 'propuesto'}${suspicious ? ' · requiere comprobación' : ''}'),
                              if (!reviewed && !finished)
                                Wrap(spacing: 8, children: [
                                  OutlinedButton(
                                      onPressed: saving
                                          ? null
                                          : () => _act(
                                              () => widget.session.api.patch(
                                                  '/extracciones/${widget.extractionId}/campos/${f['id']}',
                                                  {'confirmar': true}),
                                              'Campo confirmado'),
                                      child: const Text('Confirmar')),
                                  TextButton(
                                      onPressed:
                                          saving ? null : () => _correct(f),
                                      child: const Text('Corregir')),
                                ]),
                            ],
                          )));
                }),
                const SizedBox(height: 12),
                if (!finished && fields.isNotEmpty)
                  ElevatedButton.icon(
                      onPressed:
                          saving ? null : () => _finishReview(fields.length),
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text('39 · Confirmar revisión completa')),
                if (finished)
                  OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => VolunteerReviewConfirmationPage(
                                  fieldsCount: fields.length))),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('39 · Ver confirmación')),
                const SizedBox(height: 10),
                const ContigoPanel(
                    color: ContigoColors.amarillo,
                    child: Text(
                        'La confianza automática no equivale a verificación humana. Cada campo debe revisarse.')),
              ]);
            }),
      );
}

class RequestRecapturePage extends StatefulWidget {
  final Session session;
  final String documentId, title;
  const RequestRecapturePage(
      {super.key,
      required this.session,
      required this.documentId,
      required this.title});
  @override
  State<RequestRecapturePage> createState() => _RequestRecapturePageState();
}

class _RequestRecapturePageState extends State<RequestRecapturePage> {
  String reason = 'imagen_borrosa';
  final notes = TextEditingController();
  bool sending = false;
  String? error;
  static const reasons = <String, String>{
    'imagen_borrosa': 'Imagen borrosa',
    'pagina_incompleta': 'Página incompleta',
    'texto_ilegible': 'Texto ilegible',
    'documento_incorrecto': 'Documento incorrecto',
  };
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (sending) return;
    final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('¿Enviar solicitud de nueva captura?'),
              content: const Text(
                  'Se notificará a la familia y se abrirá una corrección para este documento.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancelar')),
                ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Enviar'))
              ],
            ));
    if (confirm != true || !mounted) return;
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await widget.session.api
          .post('/documentos/${widget.documentId}/correcciones', {
        'motivo': reason,
        if (notes.text.trim().isNotEmpty) 'observaciones': notes.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Nueva captura',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const FamilyStepHeader(
              screen: 41,
              title: 'Solicitar nueva captura',
              subtitle:
                  'Indica a la familia por qué debe volver a fotografiar el documento.',
              icon: Icons.camera_enhance_outlined),
          const SizedBox(height: 14),
          ContigoPanel(
              color: ContigoColors.rosa,
              child: Text(widget.title,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
          const SizedBox(height: 15),
          const Text('Motivo de la solicitud',
              style: TextStyle(fontWeight: FontWeight.bold)),
          ...reasons.entries.map((entry) => RadioListTile<String>(
              title: Text(entry.value),
              value: entry.key,
              groupValue: reason,
              onChanged: sending
                  ? null
                  : (v) {
                      if (v != null) setState(() => reason = v);
                    })),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            maxLines: 4,
            maxLength: 1000,
            decoration: const InputDecoration(
                labelText: 'Instrucciones para la familia (opcional)'),
          ),
          if (error != null) ErrorNotice(error!),
          const SizedBox(height: 8),
          ElevatedButton.icon(
              onPressed: sending ? null : _send,
              icon: const Icon(Icons.send_outlined),
              label: Text(sending ? 'Enviando…' : 'Enviar solicitud')),
          const SizedBox(height: 10),
          const ContigoPanel(
              color: ContigoColors.azul,
              child: Text(
                  'Solicitar una nueva captura no significa rechazar la atención médica.')),
        ],
      ));
}

class VolunteerReviewConfirmationPage extends StatelessWidget {
  final int fieldsCount;
  const VolunteerReviewConfirmationPage({super.key, required this.fieldsCount});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Revisión confirmada',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        const FamilyStepHeader(
            screen: 39,
            title: 'Confirmar revisión',
            subtitle: 'Los campos OCR revisados quedaron registrados.',
            icon: Icons.verified_outlined),
        const SizedBox(height: 16),
        ContigoPanel(
            color: ContigoColors.verde,
            child: Text(
                'Revisión confirmada. Campos del resultado: $fieldsCount.')),
        const SizedBox(height: 14),
        const Text(
            'La confirmación de OCR no valida el documento. La validación final corresponde al coordinador.'),
        const SizedBox(height: 14),
        ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver al expediente')),
      ]));
}

class VolunteerCorrectionsHistoryPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const VolunteerCorrectionsHistoryPage(
      {super.key, required this.session, required this.requestId});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Historial de acciones',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/solicitudes/$requestId/correcciones'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError)
              return Center(child: ErrorNotice(snap.error.toString()));
            final history = _maps(snap.data);
            return ListView(padding: const EdgeInsets.all(18), children: [
              const FamilyStepHeader(
                  screen: 40,
                  title: 'Historial de acciones',
                  subtitle: 'Revisa las correcciones solicitadas.',
                  icon: Icons.history_outlined),
              const SizedBox(height: 14),
              if (history.isEmpty)
                const ContigoPanel(
                    color: ContigoColors.azul,
                    child: Text(
                        'No hay correcciones registradas para este expediente.')),
              ...history.map((c) => Card(
                  child: ListTile(
                      leading: const Icon(Icons.checklist_outlined,
                          color: ContigoColors.vino),
                      title: Text(
                          '${c['tipo'] ?? 'Corrección'} · ${c['estado'] ?? ''}'),
                      subtitle: Text(
                          '${c['motivo'] ?? ''}\n${_date(c['creadaEn'])}')))),
            ]);
          }));
}
