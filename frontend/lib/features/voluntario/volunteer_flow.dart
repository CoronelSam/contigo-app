import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import '../documentos/documents_flow.dart';
import 'volunteer_rules.dart';
import 'ocr_field_correction_page.dart';
import '../coordinador/coordinator_action_rules.dart';
import '../documentos/document_status.dart';
import '../seguimiento/followup_data.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

Map<String, dynamic> _map(dynamic data) =>
    data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
List<Map<String, dynamic>> _maps(dynamic data) => data is List
    ? data.whereType<Map>().map(_map).toList()
    : <Map<String, dynamic>>[];
String _date(dynamic value) {
  final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  return d == null
      ? _tr('Sin fecha')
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
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
        title: 'Voluntario',
        actions: [
          IconButton(
              tooltip: _tr('Cerrar sesión'),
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
                            label: const ContigoText('Ver casos asignados')),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => VolunteerCasesPage(
                                        session: widget.session,
                                        captureMode: true))),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const ContigoText('Captura en jornada')),
                        const SizedBox(height: 12),
                        const ContigoPanel(
                            color: ContigoColors.azul,
                            child: ContigoText(
                                'El voluntario verifica el OCR y solicita nuevas capturas. La validación final del documento corresponde al coordinador.')),
                      ]));
            }),
      ));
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
        ContigoText(label, style: const TextStyle(fontSize: 12)),
      ]));
}

class VolunteerCasesPage extends StatefulWidget {
  final Session session;
  final bool captureMode;
  const VolunteerCasesPage(
      {super.key, required this.session, this.captureMode = false});
  @override
  State<VolunteerCasesPage> createState() => _VolunteerCasesPageState();
}

class _VolunteerCasesPageState extends State<VolunteerCasesPage> {
  String search = '';
  String state = '';
  int page = 1;
  final searchController = TextEditingController();
  late Future<dynamic> data;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload({bool resetPage = false}) {
    if (resetPage) page = 1;
    final params = <String>['page=$page', 'limit=20'];
    if (search.trim().length >= 2) {
      params.add('q=${Uri.encodeQueryComponent(search.trim())}');
    }
    if (state.isNotEmpty) {
      params.add('estado=${Uri.encodeQueryComponent(state)}');
    }
    data = widget.session.api.get(
        '/voluntario/casos${params.isEmpty ? '' : '?${params.join('&')}'}');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title:
          widget.captureMode ? 'Elegir caso para captura' : 'Casos asignados',
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              FamilyStepHeader(
                  screen: 36,
                  title:
                      widget.captureMode ? 'Captura en jornada' : 'Mis casos',
                  subtitle: 'Busca por código o nombre del niño.',
                  icon: Icons.folder_shared_outlined),
              const SizedBox(height: 10),
              TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      labelText: _tr('Buscar caso (2 caracteres o más)')),
                  onChanged: (v) {
                    search = v;
                  },
                  onSubmitted: (_) => _reload(resetPage: true)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey(state),
                initialValue: state,
                decoration: InputDecoration(
                    labelText: _tr('Estado de asignación'),
                    prefixIcon: const Icon(Icons.filter_alt_outlined)),
                items: volunteerCaseStates.entries
                    .map((e) =>
                        DropdownMenuItem(value: e.key, child: ContigoText(e.value)))
                    .toList(),
                onChanged: (value) {
                  setState(() => state = value ?? '');
                  _reload(resetPage: true);
                },
              ),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                    child: OutlinedButton.icon(
                        onPressed: () => _reload(resetPage: true),
                        icon: const Icon(Icons.search),
                        label: const ContigoText('Buscar'))),
                const SizedBox(width: 8),
                IconButton(
                    onPressed: () {
                      search = '';
                      searchController.clear();
                      state = '';
                      _reload(resetPage: true);
                    },
                    tooltip: _tr('Volver a listar'),
                    icon: const Icon(Icons.refresh))
              ]),
            ])),
        Expanded(
            child: FutureBuilder<dynamic>(
                future: data,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          ErrorNotice(snap.error.toString()),
                          ElevatedButton(
                              onPressed: _reload,
                              child: const ContigoText('Reintentar'))
                        ]);
                  }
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
                                child: ContigoText(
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
                                  '${c['codigo'] ?? ''} · ${patient['nombreCompleto'] ?? _tr('Paciente')}'),
                              subtitle: Text(
                                  '${_tr('Asignación')}: ${_tr(volunteerCaseStates[c['estadoAsignacion']] ?? '${c['estadoAsignacion'] ?? ''}')}\n'
                                  '${_tr('Documentos pendientes')}: ${pending['documentos'] ?? 0} · '
                                  '${_tr('Revisiones OCR')}: ${pending['revisionesOcr'] ?? 0}'),
                              isThreeLine: true,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => widget.captureMode
                                            ? VolunteerCapturePage(
                                                session: widget.session,
                                                requestId:
                                                    c['solicitudId'].toString(),
                                                caseCode:
                                                    c['codigo']?.toString() ??
                                                        '',
                                                patientName:
                                                    patient['nombreCompleto']
                                                            ?.toString() ??
                                                        _tr('Paciente'))
                                            : VolunteerCasePage(
                                                session: widget.session,
                                                caseData: c)));
                                if (mounted) _reload();
                              },
                            ));
                          }),
                          const SizedBox(height: 12),
                          Builder(builder: (context) {
                            final pagination =
                                _map(_map(snap.data)['paginacion']);
                            final total =
                                (pagination['total'] as num?)?.toInt() ??
                                    cases.length;
                            if (total <= 20) return const SizedBox.shrink();
                            return Row(children: [
                              IconButton(
                                  tooltip: _tr('Página anterior'),
                                  onPressed: page > 1
                                      ? () {
                                          page--;
                                          _reload();
                                        }
                                      : null,
                                  icon: const Icon(Icons.chevron_left)),
                              Expanded(
                                  child: Text(
                                      '${_tr('Página')} $page ${_tr('de')} ${(total + 19) ~/ 20}',
                                      textAlign: TextAlign.center)),
                              IconButton(
                                  tooltip: _tr('Página siguiente'),
                                  onPressed: page * 20 < total
                                      ? () {
                                          page++;
                                          _reload();
                                        }
                                      : null,
                                  icon: const Icon(Icons.chevron_right)),
                            ]);
                          }),
                        ],
                      ));
                })),
      ])));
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
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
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
                          '${_tr('Caso')} ${widget.caseData['codigo'] ?? ''}. '
                          '${_tr('Verifica el expediente del paciente asignado.')}',
                      icon: Icons.fact_check_outlined),
                  const SizedBox(height: 10),
                  ContigoPanel(
                      color: ContigoColors.rosa,
                      child: Text(
                          '${_map(widget.caseData['paciente'])['nombreCompleto'] ?? _tr('Paciente')}\n'
                          '${_tr('Estado de solicitud')}: ${_tr(coordinatorCaseStateLabel(widget.caseData['estadoSolicitud']?.toString()))}')),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VolunteerCapturePage(
                              session: widget.session,
                              requestId: requestId,
                              caseCode:
                                  widget.caseData['codigo']?.toString() ?? '',
                              patientName: _map(widget.caseData['paciente'])[
                                          'nombreCompleto']
                                      ?.toString() ??
                                  _tr('Paciente'),
                            ),
                          ));
                      if (mounted) _reload();
                    },
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const ContigoText('Captura en jornada'),
                  ),
                  const SizedBox(height: 10),
                  FutureBuilder<dynamic>(
                      future: docs,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return const LinearProgressIndicator();
                        }
                        if (snap.hasError) {
                          return ErrorNotice(snap.error.toString());
                        }
                        final items = _maps(_map(snap.data)['requisitos']);
                        return Column(children: [
                          if (items.isEmpty)
                            const ContigoPanel(
                                color: ContigoColors.azul,
                                child: ContigoText(
                                    'Este caso todavía no tiene requisitos documentales activos.')),
                          ...items.map((r) {
                            final doc = _map(r['documento']);
                            final type = _map(r['tipoDocumento']);
                            final extraction = _map(doc['extraccion']);
                            return Card(
                                child: Column(children: [
                              ListTile(
                                title: Text(
                                    type['nombre']?.toString() ?? _tr('Documento')),
                                subtitle: Text(
                                    '${_tr('Estado')}: ${_tr(documentStatusLabel(r['estado']?.toString()))} · '
                                    '${_tr('Hojas')}: ${_maps(doc['paginas']).length} · '
                                    '${_tr(ocrStatusText(extraction['estado']?.toString()))}'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: doc['id'] == null
                                    ? null
                                    : () async {
                                        await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (_) =>
                                                    VolunteerDocumentPage(
                                                        session: widget.session,
                                                        documentId: doc['id']
                                                            .toString(),
                                                        requestId: requestId,
                                                        documentName: type[
                                                                    'nombre']
                                                                ?.toString() ??
                                                            _tr('Documento'))));
                                        if (mounted) _reload();
                                      },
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
                                        label: const ContigoText('Revisar OCR'))),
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
                      label: const ContigoText('Historial de correcciones')),
                  ContigoText('Correcciones recientes',
                      style: Theme.of(context).textTheme.titleMedium),
                  FutureBuilder<dynamic>(
                      future: corrections,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return const LinearProgressIndicator();
                        }
                        if (snap.hasError) {
                          return ErrorNotice(snap.error.toString());
                        }
                        final items = _maps(snap.data);
                        if (items.isEmpty) {
                          return const ContigoText(
                              'Aún no hay correcciones registradas.');
                        }
                        return Column(
                            children: items
                                .map((c) => Card(
                                        child: ListTile(
                                      leading: const Icon(Icons.history,
                                          color: ContigoColors.vino),
                                      title: Text(
                                          '${_tr(followupMissingType(c['tipo']))} · ${_tr(volunteerCorrectionState(c['estado']?.toString()))}'),
                                      subtitle: Text(
                                          '${_tr(CoordinatorCorrectionRules.reasonLabel(c['motivo']?.toString()))}\n${c['observaciones'] ?? ''}\n${_date(c['creadaEn'])}'),
                                    )))
                                .toList());
                      }),
                ])),
      ));
}

/// Pantalla 37. La sesión y permisos son los del voluntario asignado;
/// la creación usa `origen: jornada` y reutiliza la captura de la familia.
class VolunteerCapturePage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode, patientName;
  const VolunteerCapturePage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.caseCode,
      required this.patientName});
  @override
  State<VolunteerCapturePage> createState() => _VolunteerCapturePageState();
}

class _VolunteerCapturePageState extends State<VolunteerCapturePage> {
  late Future<dynamic> requirements;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    requirements =
        widget.session.api.get('/solicitudes/${widget.requestId}/documentos');
    if (mounted) setState(() {});
  }

  Future<void> _capture(Map<String, dynamic> requirement) async {
    final type = _map(requirement['tipoDocumento']);
    final doc = _map(requirement['documento']);
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => DocumentCapturePage(
                  session: widget.session,
                  requestId: widget.requestId,
                  documentTypeId: type['id'].toString(),
                  documentTypeCode: type['codigo']?.toString() ?? '',
                  title: type['nombre']?.toString() ?? _tr('Documento'),
                  existingId:
                      doc['estado'] == 'FALTA' ? doc['id']?.toString() : null,
                  origin: 'jornada',
                )));
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
        title: 'Captura en jornada',
        child: FutureBuilder<dynamic>(
            future: requirements,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return ListView(padding: const EdgeInsets.all(18), children: [
                  ErrorNotice(snap.error.toString()),
                  OutlinedButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar')),
                ]);
              }
              final entries = _maps(_map(snap.data)['requisitos']);
              final options =
                  entries.where(volunteerMayCaptureRequirement).toList();
              return RefreshIndicator(
                  onRefresh: () async {
                    _refresh();
                    await requirements;
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(18),
                    children: [
                      const FamilyStepHeader(
                          screen: 37,
                          title: 'Captura en jornada',
                          subtitle:
                              'Fotografía los documentos del caso asignado.',
                          icon: Icons.camera_alt_outlined),
                      const SizedBox(height: 12),
                      ContigoPanel(
                          color: ContigoColors.rosa,
                          child: Text(
                              '${widget.patientName} · ${_tr('Caso')} ${widget.caseCode}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold))),
                      const SizedBox(height: 16),
                      ContigoText('Selecciona el tipo de documento',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      if (options.isEmpty)
                        const ContigoPanel(
                            color: ContigoColors.azul,
                            child: ContigoText(
                                'No hay documentos que se puedan capturar en esta etapa.')),
                      ...options.map((r) {
                        final type = _map(r['tipoDocumento']);
                        final status = r['estado']?.toString() ?? 'FALTA';
                        return Card(
                            child: ListTile(
                          leading: const Icon(Icons.description_outlined,
                              color: ContigoColors.vino),
                          title:
                              Text(type['nombre']?.toString() ?? _tr('Documento')),
                          subtitle: Text(
                              '${_tr('Estado')}: ${_tr(documentStatusLabel(status))}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _capture(r),
                        ));
                      }),
                      const SizedBox(height: 16),
                      const ContigoPanel(
                          color: ContigoColors.azul,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ContigoText('Toma una fotografía del documento',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              SizedBox(height: 8),
                              ContigoText('✓ Buena iluminación'),
                              ContigoText('✓ Toda la hoja visible'),
                              ContigoText('✓ Evita sombras y reflejos'),
                            ],
                          )),
                    ],
                  ));
            }),
      ));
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
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
        title: 'Documento',
        child: FutureBuilder<dynamic>(
            future: data,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(child: ErrorNotice(snap.error.toString()));
              }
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
                    child: Text(
                        '${_tr('Estado')}: ${_tr(documentStatusLabel(doc['estado']?.toString()))}\n'
                        '${_tr('Versión')}: ${doc['version'] ?? ''}\n'
                        '${_tr('Páginas')}: ${pages.length}')),
                const SizedBox(height: 14),
                ...pages.map((p) => Card(
                        child: ListTile(
                      leading: const Icon(Icons.image_outlined,
                          color: ContigoColors.vino),
                      title: Text('${_tr('Página')} ${p['orden'] ?? ''}'),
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
                      label: const ContigoText('Revisar OCR')),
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
                      if (sent == true && context.mounted) {
                        showMessage(
                            context, 'Nueva captura solicitada a la familia.');
                        Navigator.pop(context, true);
                      }
                    },
                    icon: const Icon(Icons.camera_enhance_outlined),
                    label: const ContigoText('Solicitar nueva captura')),
                const SizedBox(height: 8),
                const ContigoText(
                    'La validación o rechazo final de un documento corresponde al coordinador.'),
              ]);
            }),
      ));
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
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
        title: 'Ver página',
        child: FutureBuilder<dynamic>(
            future: url,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(child: ErrorNotice(snap.error.toString()));
              }
              final address = _map(snap.data)['url']?.toString() ?? '';
              if (address.isEmpty) {
                return const Center(child: ContigoText('No se encontró la página.'));
              }
              if (widget.mime.toLowerCase().contains('pdf')) {
                return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const ContigoPanel(
                          color: ContigoColors.amarillo,
                          child: ContigoText(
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
                          label: const ContigoText('Abrir PDF')),
                    ]));
              }
              return InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 5,
                  child: Center(
                      child: Image.network(address,
                          errorBuilder: (_, error, stack) =>
                              ErrorNotice(error.toString()))));
            }),
      ));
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
    if (saving) return;
    final updated = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => OcrFieldCorrectionPage(
            session: widget.session,
            extractionId: widget.extractionId,
            field: field,
          ),
        ));
    if (updated == true && mounted) {
      showMessage(context, 'Campo corregido');
      _reload();
    }
  }

  Future<void> _finishReview(int fieldsCount) async {
    if (saving) return;
    final completed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => VolunteerReviewConfirmationPage(
                  session: widget.session,
                  extractionId: widget.extractionId,
                  fieldsCount: fieldsCount,
                )));
    if (completed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
        title: 'Revisar OCR',
        child: FutureBuilder<dynamic>(
            future: data,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(
                    child: Padding(
                        padding: const EdgeInsets.all(18),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          ErrorNotice(snap.error.toString()),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                              onPressed: _reload,
                              icon: const Icon(Icons.refresh),
                              label: const ContigoText('Reintentar')),
                        ])));
              }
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
                    child: Text(
                        '${_tr(ocrStatusText(info['estado']?.toString()))}\n'
                        '${_tr('Procesamiento')}: ${info['progreso'] ?? 0}% · '
                        '${_tr('Campos')}: ${fields.length}')),
                if (error != null) ErrorNotice(error!),
                const SizedBox(height: 12),
                ...fields.map((f) {
                  final reviewed =
                      f['estado'] == 'confirmado' || f['estado'] == 'corregido';
                  final suspicious = f['dudoso'] == true;
                  final doubt = reviewed
                      ? null
                      : ocrDoubtReason(f['motivoDudoso']?.toString());
                  return Card(
                      child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                    child: Text(
                                        f['campo']?.toString() ?? _tr('Campo'),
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
                              Text(
                                  '${_tr('Leído')}: ${f['valorLeido'] ?? _tr('(vacío)')}'),
                              if (f['valorFinal'] != null)
                                Text('${_tr('Revisado')}: ${f['valorFinal']}'),
                              Text(
                                  '${_tr('Estado')}: ${_tr(ocrFieldState(f['estado']?.toString()))}'
                                  '${suspicious ? ' · ${_tr('requiere comprobación')}' : ''}'),
                              if (doubt != null)
                                ContigoText(doubt,
                                    style: TextStyle(
                                        color: Colors.deepOrange.shade900,
                                        fontWeight: FontWeight.w600)),
                              if (!reviewed && !finished)
                                Wrap(spacing: 8, children: [
                                  OutlinedButton(
                                      onPressed: saving
                                          ? null
                                          : () => _act(
                                              () => widget.session.api.patch(
                                                  '/extracciones/${widget.extractionId}/campos/${f['id']}',
                                                  {'confirmar': true}),
                                              _tr('Campo confirmado')),
                                      child: const ContigoText('Confirmar')),
                                  TextButton(
                                      onPressed:
                                          saving ? null : () => _correct(f),
                                      child: const ContigoText('Corregir')),
                                ]),
                            ],
                          )));
                }),
                const SizedBox(height: 12),
                if (!finished && fields.isNotEmpty)
                  ElevatedButton.icon(
                      onPressed: saving || !ocrReviewComplete(fields)
                          ? null
                          : () => _finishReview(fields.length),
                      icon: const Icon(Icons.verified_outlined),
                      label: const ContigoText('Confirmar revisión completa')),
                if (!finished &&
                    fields.isNotEmpty &&
                    !ocrReviewComplete(fields))
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: ContigoText(
                        'Confirma o corrige todos los campos antes de finalizar la revisión.'),
                  ),
                if (finished)
                  OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => VolunteerReviewConfirmationPage(
                                  session: widget.session,
                                  extractionId: widget.extractionId,
                                  fieldsCount: fields.length,
                                  alreadyConfirmed: true))),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const ContigoText('Ver confirmación')),
                const SizedBox(height: 10),
                const ContigoPanel(
                    color: ContigoColors.amarillo,
                    child: ContigoText(
                        'La confianza automática no equivale a verificación humana. Cada campo debe revisarse.')),
              ]);
            }),
      ));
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
              title: const ContigoText('¿Enviar solicitud de nueva captura?'),
              content: const ContigoText(
                  'Se notificará a la familia y se abrirá una corrección para este documento.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const ContigoText('Cancelar')),
                ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const ContigoText('Enviar'))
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
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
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
          const ContigoText('Motivo de la solicitud',
              style: TextStyle(fontWeight: FontWeight.bold)),
          RadioGroup<String>(
              groupValue: reason,
              onChanged: (v) {
                if (!sending && v != null) setState(() => reason = v);
              },
              child: Column(
                  children: reasons.entries
                      .map((entry) => RadioListTile<String>(
                          title: ContigoText(entry.value),
                          value: entry.key,
                          enabled: !sending))
                      .toList())),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            maxLines: 4,
            maxLength: 1000,
            decoration: InputDecoration(
                labelText: _tr('Instrucciones para la familia (opcional)')),
          ),
          if (error != null) ErrorNotice(error!),
          const SizedBox(height: 8),
          ElevatedButton.icon(
              onPressed: sending ? null : _send,
              icon: const Icon(Icons.send_outlined),
              label: Text(sending ? _tr('Enviando…') : _tr('Enviar solicitud'))),
          const SizedBox(height: 10),
          const ContigoPanel(
              color: ContigoColors.azul,
              child: ContigoText(
                  'Solicitar una nueva captura no significa rechazar la atención médica.')),
        ],
      )));
}

/// Pantalla 40: el botón del prototipo es quien confirma ante el backend.
class VolunteerReviewConfirmationPage extends StatefulWidget {
  final Session session;
  final String extractionId;
  final int fieldsCount;
  final bool alreadyConfirmed;
  const VolunteerReviewConfirmationPage(
      {super.key,
      required this.session,
      required this.extractionId,
      required this.fieldsCount,
      this.alreadyConfirmed = false});

  @override
  State<VolunteerReviewConfirmationPage> createState() =>
      _VolunteerReviewConfirmationPageState();
}

class _VolunteerReviewConfirmationPageState
    extends State<VolunteerReviewConfirmationPage> {
  late bool confirmed = widget.alreadyConfirmed;
  bool saving = false;
  String? error;

  Future<void> _confirm() async {
    if (saving || confirmed) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.session.api
          .post('/extracciones/${widget.extractionId}/confirmar', {});
      if (mounted) setState(() => confirmed = true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Confirmar revisión',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        const FamilyStepHeader(
            screen: 40,
            title: 'Confirmar revisión',
            subtitle: 'Revisa el resultado antes de marcarlo como revisado.',
            icon: Icons.verified_outlined),
        const SizedBox(height: 16),
        ContigoPanel(
            color: confirmed ? ContigoColors.verdeClaro : ContigoColors.rosa,
            child: Column(children: [
              Icon(
                  confirmed
                      ? Icons.check_circle_rounded
                      : Icons.fact_check_outlined,
                  color: confirmed ? Colors.green : ContigoColors.vino,
                  size: 52),
              const SizedBox(height: 8),
              Text(
                  confirmed
                      ? _tr('Revisión finalizada')
                      : _tr('Revisión preparada'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 8),
              Text('${_tr('Campos revisados')}: ${widget.fieldsCount}'),
            ])),
        const SizedBox(height: 14),
        const ContigoText('Esta operación confirma los valores OCR revisados. '
            'La validación final del documento corresponde al coordinador.'),
        if (error != null) ...[
          const SizedBox(height: 12),
          ErrorNotice(error!),
        ],
        const SizedBox(height: 16),
        if (saving) const LinearProgressIndicator(),
        FilledButton.icon(
          onPressed: saving
              ? null
              : confirmed
                  ? () => Navigator.pop(context, true)
                  : _confirm,
          icon: Icon(confirmed ? Icons.arrow_back : Icons.check_circle_outline),
          label:
              Text(confirmed
                  ? _tr('Volver al expediente')
                  : _tr('Marcar como revisado')),
        ),
      ])));
}

class VolunteerCorrectionsHistoryPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const VolunteerCorrectionsHistoryPage(
      {super.key, required this.session, required this.requestId});
  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Historial de acciones',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/solicitudes/$requestId/correcciones'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(child: ErrorNotice(snap.error.toString()));
            }
            final history = _maps(snap.data);
            return ListView(padding: const EdgeInsets.all(18), children: [
              const FamilyStepHeader(
                  screen: 40,
                  title: 'Historial de correcciones',
                  subtitle: 'Revisa las correcciones solicitadas.',
                  icon: Icons.history_outlined),
              const SizedBox(height: 14),
              if (history.isEmpty)
                const ContigoPanel(
                    color: ContigoColors.azul,
                    child: ContigoText(
                        'No hay correcciones registradas para este expediente.')),
              ...history.map((c) => Card(
                  child: ListTile(
                      leading: const Icon(Icons.checklist_outlined,
                          color: ContigoColors.vino),
                      title: Text(
                          '${_tr(followupMissingType(c['tipo']))} · ${_tr(volunteerCorrectionState(c['estado']?.toString()))}'),
                      subtitle: Text(
                          '${_tr(CoordinatorCorrectionRules.reasonLabel(c['motivo']?.toString()))}\n${_date(c['creadaEn'])}')))),
            ]);
          })));
}
