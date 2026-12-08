import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import 'followup_data.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/i18n/family_status.dart';
import '../../core/i18n/followup_labels.dart';
import '../pacientes/patient_portrait.dart';
import '../familia/widgets/family_prototype_shell.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import '../documentos/document_status.dart';
import '../documentos/documents_flow.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

Map<String, dynamic> followupMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

String followupDate(dynamic value) {
  if (value == null) return 'Sin fecha registrada';
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return value.toString();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String followupLabel(String code) {
  const names = <String, String>{
    'SOLICITUD_CREADA': 'Solicitud creada',
    'CAPTURA': 'Captura de información',
    'EN_REVISION': 'En revisión del expediente',
    'EVALUACION_RUTA': 'Evaluación de la ruta de atención',
    'SIGUIENTE_PASO_SEGUN_RUTA': 'Próximos pasos',
    'DERIVADA_HN': 'Derivación en Honduras',
    'ATENDIDA_HN': 'Atención en Honduras',
    'PAQUETE_EXTERIOR': 'Preparación de documentos para el exterior',
    'COMPLETA': 'Expediente completo',
    'ENVIADA': 'Documentación enviada',
    'RESPUESTA': 'Respuesta registrada',
  };
  return names[code] ?? code.replaceAll('_', ' ');
}

class FamilyCasesPage extends StatefulWidget {
  final Session session;
  const FamilyCasesPage({super.key, required this.session});
  @override
  State<FamilyCasesPage> createState() => _FamilyCasesPageState();
}

class _FamilyCasesPageState extends State<FamilyCasesPage> {
  late Future<dynamic> data;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    data = widget.session.api.get('/me/resumen');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
        title: 'Mis solicitudes',
        child: FutureBuilder<dynamic>(
            future: data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ListView(padding: const EdgeInsets.all(18), children: [
                  ErrorNotice(snapshot.error.toString()),
                  ElevatedButton(
                      onPressed: _reload, child: const ContigoText('Reintentar')),
                ]);
              }
              final info = followupMap(snapshot.data);
              final children = (info['ninos'] as List? ?? [])
                  .whereType<Map>()
                  .map(followupMap)
                  .toList();
              final cases =
                  children.where((c) => c['ultimaSolicitud'] is Map).toList();
              return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await data;
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(18),
                    children: [
                      const FamilyStepHeader(
                          screen: 30,
                          title: 'Seguimiento de solicitudes',
                          subtitle:
                              'Consulta el estado real del expediente de cada niño.',
                          icon: Icons.timeline_rounded),
                      const SizedBox(height: 14),
                      if (cases.isEmpty)
                        const ContigoPanel(
                            color: ContigoColors.azul,
                            child: ContigoText(
                                'Todavía no hay solicitudes registradas para consultar.')),
                      ...cases.map((c) {
                        final request = followupMap(c['ultimaSolicitud']);
                        return Card(
                            child: ListTile(
                          leading: FamilyPatientPortrait(
                              session: widget.session,
                              photoId: c['fotoArchivoId']?.toString()),
                          title:
                              Text(c['nombreCompleto']?.toString() ?? _tr('Niño')),
                          subtitle: Text(
                              '${_tr('Caso')} ${request['codigo'] ?? ''}\n${_tr('Estado')}: ${familyStatusLabel(request['estadoFamilia'], internalCode: request['estado'])}'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => CaseFollowupPage(
                                      session: widget.session,
                                      requestId: request['id'].toString(),
                                      caseCode:
                                          request['codigo']?.toString() ?? '',
                                      childName:
                                          c['nombreCompleto']?.toString() ??
                                              _tr('Niño')))),
                        ));
                      }),
                    ],
                  ));
            }),
      ));
}

class CaseFollowupPage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode, childName;
  const CaseFollowupPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.caseCode,
      required this.childName});
  @override
  State<CaseFollowupPage> createState() => _CaseFollowupPageState();
}

class _CaseFollowupPageState extends State<CaseFollowupPage> {
  late Future<dynamic> data;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    data =
        widget.session.api.get('/solicitudes/${widget.requestId}/seguimiento');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
        title: 'Seguimiento',
        child: FutureBuilder<dynamic>(
            future: data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ListView(padding: const EdgeInsets.all(18), children: [
                  ErrorNotice(snapshot.error.toString()),
                  ElevatedButton(
                      onPressed: _reload, child: const ContigoText('Reintentar')),
                ]);
              }
              final info = followupMap(snapshot.data);
              final steps = (info['pasos'] as List? ?? [])
                  .whereType<Map>()
                  .map(followupMap)
                  .toList();
              return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await data;
                  },
                  child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(18),
                      children: [
                        const FamilyStepHeader(
                            screen: 30,
                            title: 'Seguimiento del caso',
                            subtitle:
                                'Revisa el avance de la solicitud y los próximos pasos.',
                            icon: Icons.route_outlined),
                        const SizedBox(height: 12),
                        ContigoPanel(
                            color: ContigoColors.rosa,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.childName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 17)),
                                  Text(
                                      '${_tr('Caso')} ${widget.caseCode} · ${familyStatusLabel(info['estadoFamilia'], internalCode: info['estado'])}'),
                                  Text('${_tr('Ruta')}: ${info['ruta'] ?? _tr('Por definir')}')
                                ])),
                        const SizedBox(height: 14),
                        ...steps.map((s) {
                          final status = s['estado']?.toString() ?? 'pendiente';
                          final finished = status == 'completado';
                          final active = status == 'actual';
                          final events = (s['eventos'] as List? ?? [])
                              .whereType<Map>()
                              .toList();
                          return Card(
                              color: active ? ContigoColors.rosa : Colors.white,
                              child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                          finished
                                              ? Icons.check_circle
                                              : active
                                                  ? Icons.radio_button_checked
                                                  : Icons
                                                      .radio_button_unchecked,
                                          color: finished
                                              ? ContigoColors.verde
                                              : active
                                                  ? ContigoColors.vino
                                                  : Colors.grey),
                                      const SizedBox(width: 12),
                                      Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                            Text(
                                                _tr(followupLabel(
                                                    s['codigo']?.toString() ??
                                                        '')),
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15)),
                                            Text(finished
                                                ? '${_tr('Completado')} · ${_tr(followupDate(s['fecha']))}'
                                                : active
                                                    ? _tr('En curso')
                                                    : _tr('Pendiente')),
                                            if (s['cita'] is Map)
                                              Text(
                                                  '${_tr('Cita')}: ${followupMap(s['cita'])['fecha']} · ${followupMap(s['cita'])['hora'] ?? _tr('Hora por confirmar')}'),
                                            if (s['resultado'] != null)
                                              Text(
                                                  '${_tr('Resultado')}: ${s['resultado']}'),
                                            ...events.map((e) => Text(
                                                '${_tr('Información adicional solicitada')} · ${_tr(followupDate(e['fecha']))}',
                                                style: const TextStyle(
                                                    color:
                                                        ContigoColors.vino))),
                                          ])),
                                    ],
                                  )));
                        }),
                        const SizedBox(height: 14),
                        _action(
                            'Mensajes',
                            Icons.chat_bubble_outline,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => FamilyCommunicationsPage(
                                        session: widget.session,
                                        requestId: widget.requestId,
                                        caseCode: widget.caseCode)))),
                        _action(
                            'Notificaciones',
                            Icons.notifications_outlined,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => FamilyNotificationsPage(
                                        session: widget.session,
                                        caseCode: widget.caseCode)))),
                        _action(
                            'Ayuda y recursos',
                            Icons.help_outline,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => FamilyHelpPage(
                                        session: widget.session)))),
                        _action(
                            'Corrección de documento',
                            Icons.camera_alt_outlined,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        FamilyDocumentCorrectionPage(
                                            session: widget.session,
                                            requestId: widget.requestId)))),
                        _action(
                            'Detalle del caso',
                            Icons.assignment_outlined,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => FamilyCaseDetailPage(
                                        session: widget.session,
                                        requestId: widget.requestId)))),
                        _action(
                            'Citas y observaciones',
                            Icons.event_note_outlined,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        CaseAppointmentsPage(steps: steps)))),
                      ]));
            }),
      ));

  Widget _action(String title, IconData icon, VoidCallback action) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
          child: ListTile(
              leading: Icon(icon, color: ContigoColors.vino),
              title: ContigoText(title),
              trailing: const Icon(Icons.chevron_right),
              onTap: action)));
}

class FamilyCommunicationsPage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode;
  const FamilyCommunicationsPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.caseCode});
  @override
  State<FamilyCommunicationsPage> createState() =>
      _FamilyCommunicationsPageState();
}

class _FamilyCommunicationsPageState extends State<FamilyCommunicationsPage> {
  final _message = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>> _items = [];
  String? _nextCursor, _error;
  bool _loading = true, _more = false, _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool older = false}) async {
    if (older) {
      if (_more || _nextCursor == null) return;
      setState(() => _more = true);
    } else {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final url = '/solicitudes/${widget.requestId}/mensajes?limit=30'
          '${older ? '&antesDe=$_nextCursor' : ''}';
      final data = followupObject(await widget.session.api.get(url));
      final page = followupObjects(data['datos']);
      if (!mounted) return;
      setState(() {
        _items = older ? followupAppendUnique(_items, page) : page;
        _nextCursor = data['siguiente']?.toString();
        _error = null;
      });
      // Solo los mensajes realmente recibidos; una falla de lectura no oculta la conversación.
      final unread = page.where(followupIsUnread).toList();
      if (unread.isNotEmpty && !older) {
        try {
          await widget.session.api.post(
              '/solicitudes/${widget.requestId}/mensajes/leidos',
              {'hastaId': unread.first['id'].toString()});
          if (mounted) {
            setState(() {
              for (final item in _items) {
                if (followupIsUnread(item)) {
                  item['leidoEn'] = DateTime.now().toIso8601String();
                }
              }
            });
          }
        } catch (_) {/* Se puede leer aunque el acuse de lectura falle. */}
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _more = false;
        });
      }
    }
  }

  Future<void> _send() async {
    final body = _message.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.session.api
          .post('/solicitudes/${widget.requestId}/mensajes', {'cuerpo': body});
      if (mounted) _message.clear();
      // El mensaje aparece en la conversación; un aviso tapaba el campo de texto.
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, '${_tr('No se envió el mensaje')}: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _attach() async {
    if (_sending) return;
    try {
      final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const ['png', 'jpg', 'jpeg', 'pdf']);
      if (file == null) return;
      // length() da null si no puede leer el tamaño; entonces se mide al leer.
      const maxBytes = 10 * 1024 * 1024;
      final size = await file.length();
      if (size != null && size > maxBytes) {
        if (mounted) showMessage(context, 'El archivo supera los 10 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (size == null && bytes.length > maxBytes) {
        if (mounted) showMessage(context, 'El archivo supera los 10 MB.');
        return;
      }
      if (bytes.isEmpty) {
        if (mounted) showMessage(context, 'No se pudo leer el archivo.');
        return;
      }
      if (bytes.length > 10 * 1024 * 1024) {
        if (mounted) showMessage(context, 'El archivo supera los 10 MB.');
        return;
      }
      final ext = file.extension?.toLowerCase();
      final mime = ext == 'pdf'
          ? 'application/pdf'
          : ext == 'png'
              ? 'image/png'
              : 'image/jpeg';
      if (!mounted) return;
      setState(() => _sending = true);
      await widget.session.api.uploadPage(
          '/solicitudes/${widget.requestId}/mensajes',
          bytes,
          file.name,
          mime,
          const Uuid().v4());
      await _load();
      if (mounted) showMessage(context, 'Archivo enviado');
    } catch (e) {
      if (mounted) showMessage(context, '${_tr('No se pudo adjuntar')}: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openAttachment(String id) async {
    try {
      final data =
          followupObject(await widget.session.api.get('/archivos/$id/url'));
      final url = Uri.tryParse(followupString(data['url']));
      if (url == null || !['http', 'https'].contains(url.scheme)) {
        if (mounted) {
          showMessage(context, 'No hay una URL autorizada para este archivo.');
        }
        return;
      }
      final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        showMessage(context, 'No se pudo abrir el adjunto.');
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  @override
  void dispose() {
    _message.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
        title: 'Mensajes',
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(children: [
                const FamilyStepHeader(
                    screen: 31,
                    title: 'Mensajes',
                    subtitle: 'Conversa con tu coordinador de caso.',
                    icon: Icons.chat_bubble_outline),
                const SizedBox(height: 8),
                ContigoPanel(
                    color: ContigoColors.rosa,
                    child: Row(children: [
                      const CircleAvatar(
                          backgroundColor: ContigoColors.vino,
                          child:
                              Icon(Icons.person_outline, color: Colors.white)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            const ContigoText('Coordinador del caso',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: ContigoColors.vinoOscuro)),
                            Text('${_tr('Equipo CONTIGO')} · ${_tr('Caso')} ${widget.caseCode}'),
                          ])),
                    ])),
              ])),
          Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _items.isEmpty
                      ? Center(
                          child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ErrorNotice(_error!),
                                    OutlinedButton.icon(
                                        onPressed: _load,
                                        icon: const Icon(Icons.refresh),
                                        label: const ContigoText('Reintentar')),
                                  ])))
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView(
                            controller: _scroll,
                            reverse: true,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            children: [
                              if (_items.isEmpty)
                                const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: ContigoText(
                                        'Todavía no hay mensajes. Escribe al coordinador de tu caso.',
                                        textAlign: TextAlign.center)),
                              for (final item in _items) _bubble(item),
                              if (_nextCursor != null)
                                Center(
                                    child: TextButton.icon(
                                        onPressed: _more
                                            ? null
                                            : () => _load(older: true),
                                        icon: _more
                                            ? const SizedBox(
                                                height: 16,
                                                width: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                        strokeWidth: 2))
                                            : const Icon(Icons.history),
                                        label: const ContigoText(
                                            'Ver mensajes anteriores'))),
                              if (_error != null) ErrorNotice(_error!),
                            ],
                          ))),
          SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child:
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  IconButton(
                      onPressed: _sending ? null : _attach,
                      icon: const Icon(Icons.attach_file_rounded),
                      tooltip: _tr('Adjuntar imagen o PDF'),
                      color: ContigoColors.vino),
                  Expanded(
                      child: TextField(
                          controller: _message,
                          enabled: !_sending,
                          maxLines: 4,
                          minLines: 1,
                          maxLength: 4000,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                              hintText: _tr('Escribe un mensaje...'),
                              counterText: ''))),
                  const SizedBox(width: 6),
                  CircleAvatar(
                      backgroundColor: ContigoColors.vino,
                      child: IconButton(
                          onPressed: _sending ? null : _send,
                          tooltip: _tr('Enviar mensaje'),
                          icon: _sending
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.send_rounded,
                                  color: Colors.white))),
                ]),
              )),
        ]),
      ));

  Widget _bubble(Map<String, dynamic> item) {
    final mine = item['esMio'] == true;
    final author = followupObject(item['autor']);
    final file = followupObject(item['archivo']);
    final body = followupString(item['cuerpo']);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
              color: mine ? ContigoColors.rosa : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF0D9DF))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                mine
                    ? _tr('Tú')
                    : followupString(
                            author['etiqueta'], _tr('Coordinador del caso'))
                        .replaceAll('Vanguardia', 'CONTIGO'),
                style: const TextStyle(
                    color: ContigoColors.vinoOscuro,
                    fontWeight: FontWeight.w800)),
            if (body.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 8), child: Text(body)),
            if (file['id'] != null)
              TextButton.icon(
                  onPressed: () => _openAttachment(file['id'].toString()),
                  icon: const Icon(Icons.attach_file),
                  label: const ContigoText('Abrir archivo adjunto')),
            const SizedBox(height: 5),
            Text(
                '${followupDateTime(item['creadoEn'])}${mine && item['leidoEn'] != null ? ' · ${_tr('Leído')}' : ''}',
                style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ]),
        ),
      ),
    );
  }
}

class FamilyCaseDetailPage extends StatefulWidget {
  final Session session;
  final String requestId;
  const FamilyCaseDetailPage(
      {super.key, required this.session, required this.requestId});
  @override
  State<FamilyCaseDetailPage> createState() => _FamilyCaseDetailPageState();
}

class _FamilyCaseDetailPageState extends State<FamilyCaseDetailPage> {
  late final Future<dynamic> data =
      widget.session.api.get('/solicitudes/${widget.requestId}');
  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
        title: 'Detalle del caso',
        child: FutureBuilder<dynamic>(
            future: data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                    child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: ErrorNotice(snapshot.error.toString())));
              }
              final info = followupMap(snapshot.data);
              final sections =
                  (info['secciones'] as List? ?? []).whereType<Map>().toList();
              final documents =
                  (info['documentos'] as List? ?? []).whereType<Map>().toList();
              final missing =
                  (info['faltantes'] as List? ?? []).whereType<Map>().toList();
              return ListView(padding: const EdgeInsets.all(18), children: [
                const FamilyStepHeader(
                    screen: 30,
                    title: 'Detalle del caso',
                    subtitle: 'Información registrada y requisitos pendientes.',
                    icon: Icons.description_outlined),
                const SizedBox(height: 12),
                ContigoPanel(
                    color: ContigoColors.rosa,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${_tr('Caso')} ${info['codigo'] ?? ''}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                              '${_tr('Estado')}: ${familyStatusLabel(info['estadoFamilia'], internalCode: info['estado'])}'),
                          Text(
                              '${_tr('Modalidad')}: ${_tr(followupModality(info['modalidad']))}')
                        ])),
                const SizedBox(height: 14),
                Text('${_tr('Formulario médico')} (${sections.length})',
                    style: Theme.of(context).textTheme.titleMedium),
                ...sections.map((s) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.medical_information_outlined,
                        color: ContigoColors.vino),
                    title:
                        Text(s['titulo']?.toString() ?? s['codigo'].toString()),
                    trailing: Text(_tr(followupSectionStatus(s['estado']))))),
                Text('${_tr('Documentos')} (${documents.length})',
                    style: Theme.of(context).textTheme.titleMedium),
                ...documents.map((d) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(d['nombre']?.toString() ?? _tr('Documento')),
                    trailing: Text(_tr(documentStatusLabel(d['estado']?.toString()))))),
                const SizedBox(height: 8),
                Text('${_tr('Pendientes')} (${missing.length})',
                    style: Theme.of(context).textTheme.titleMedium),
                if (missing.isEmpty)
                  const ContigoText('No hay faltantes reportados por el servidor.'),
                ...missing.map((m) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.info_outline,
                        color: ContigoColors.vino),
                    title: Text(
                        familyPendingLabel(m, sections: sections, documents: documents)),
                    subtitle: Text(familyPendingReason(m,
                        professional: info['profesional'] as Map?)))),
              ]);
            }),
      ));
}

class CaseAppointmentsPage extends StatelessWidget {
  final List<Map<String, dynamic>> steps;
  const CaseAppointmentsPage({super.key, required this.steps});
  @override
  Widget build(BuildContext context) {
    final appointments = steps.where((p) => p['cita'] is Map).toList();
    return _localized(() => FamilyPrototypeShell(
        title: 'Citas y observaciones',
        child: ListView(padding: const EdgeInsets.all(18), children: [
          const FamilyStepHeader(
              screen: 30,
              title: 'Citas y observaciones',
              subtitle:
                  'Únicamente se muestran citas registradas oficialmente.',
              icon: Icons.calendar_month_outlined),
          const SizedBox(height: 16),
          if (appointments.isEmpty)
            const ContigoPanel(
                color: ContigoColors.amarillo,
                child: ContigoText(
                    'Por ahora no hay citas registradas. No significa que tu solicitud haya sido rechazada.')),
          ...appointments.map((s) {
            final appointment = followupMap(s['cita']);
            return Card(
                child: ListTile(
                    leading: const Icon(Icons.event_available,
                        color: ContigoColors.verde),
                    title: Text(_tr(followupLabel(s['codigo']?.toString() ?? ''))),
                    subtitle: Text(
                        '${_tr('Fecha')}: ${appointment['fecha']}\n${_tr('Hora')}: ${appointment['hora'] ?? _tr('Por confirmar')}')));
          }),
          const SizedBox(height: 12),
          const ContigoText(
              'Las observaciones o solicitudes de información adicional se reflejan en el seguimiento del expediente.'),
        ])));
  }
}

class CaseClosurePage extends StatelessWidget {
  final String caseCode, state;
  const CaseClosurePage(
      {super.key, required this.caseCode, required this.state});
  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
      title: 'Cierre del caso',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const FamilyStepHeader(
              screen: 30,
              title: 'Estado final del caso',
              subtitle: 'Consulta si el proceso ha terminado.',
              icon: Icons.fact_check_outlined),
          const SizedBox(height: 14),
          ContigoPanel(
              color: ContigoColors.rosa,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_tr('Caso')} $caseCode',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${_tr('Estado actual')}: ${_tr(state)}')
                  ])),
          const SizedBox(height: 14),
          const ContigoPanel(
              color: ContigoColors.azul,
              child: ContigoText(
                  'El cierre del caso lo gestiona el equipo autorizado conforme al proceso de atención. Esta pantalla solo informa: no permite cambiar el estado desde la cuenta familiar.')),
        ],
      )));
}

// Pantalla 32: bandeja real, filtros, paginación y navegación al expediente.
class FamilyNotificationsPage extends StatefulWidget {
  final Session session;
  final String caseCode;
  const FamilyNotificationsPage(
      {super.key, required this.session, required this.caseCode});
  @override
  State<FamilyNotificationsPage> createState() =>
      _FamilyNotificationsPageState();
}

class _FamilyNotificationsPageState extends State<FamilyNotificationsPage> {
  List<Map<String, dynamic>> _items = [];
  String _filter = 'todas';
  bool _loading = true, _loadingMore = false, _working = false;
  String? _error;
  int _page = 1, _total = 0, _unread = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    if (more) {
      if (_loadingMore || _items.length >= _total) return;
      setState(() => _loadingMore = true);
    } else {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final page = more ? _page + 1 : 1;
      final response = followupObject(await widget.session.api
          .get('/notificaciones?estado=$_filter&page=$page&limit=20'));
      if (!mounted) return;
      setState(() {
        _page = page;
        _items = more
            ? followupAppendUnique(_items, followupObjects(response['datos']))
            : followupObjects(response['datos']);
        _total = (followupObject(response['paginacion'])['total'] as num?)
                ?.toInt() ??
            _items.length;
        _unread = (response['noLeidas'] as num?)?.toInt() ?? 0;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<bool> _mark(String id) async {
    if (_working) return false;
    setState(() => _working = true);
    try {
      await widget.session.api.patch('/notificaciones/$id/leida', {});
      if (mounted) await _load();
      return true;
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
      return false;
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _markAll() async {
    if (_working || _unread == 0) return;
    setState(() => _working = true);
    try {
      await widget.session.api.post('/notificaciones/leer-todas', {});
      if (mounted) {
        showMessage(context, 'Notificaciones marcadas como leídas');
        await _load();
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _open(Map<String, dynamic> item) async {
    if (item['leidaEn'] == null) {
      final id = item['id']?.toString();
      if (id != null && !await _mark(id)) return;
    }
    final requestId = item['solicitudId']?.toString();
    if (!mounted) return;
    if (requestId == null || requestId.isEmpty) {
      showMessage(
          context, 'Esta notificación no está vinculada a una solicitud.');
      return;
    }
    String caseCode = '';
    String childName = _tr('Seguimiento del caso');
    try {
      final detail = followupObject(
          await widget.session.api.get('/solicitudes/$requestId'));
      caseCode = followupString(detail['codigo']);
      final person = followupObject(detail['paciente']);
      childName = followupString(person['nombreCompleto'], childName);
    } catch (_) {/* El identificador es suficiente para abrir el expediente. */}
    if (!mounted) return;
    final type = followupString(item['tipo']).toUpperCase();
    final link = followupString(item['enlace']).toLowerCase();
    final correction = type.contains('DOCUMENTO') ||
        type.contains('CAPTURA') ||
        type.contains('CORRECCION') ||
        link.contains('correccion');
    if (correction) {
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => FamilyDocumentCorrectionPage(
                  session: widget.session, requestId: requestId)));
    } else if (type.contains('MENSAJE') || link.contains('mensaje')) {
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => FamilyCommunicationsPage(
                  session: widget.session,
                  requestId: requestId,
                  caseCode: caseCode)));
    } else {
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => CaseFollowupPage(
                  session: widget.session,
                  requestId: requestId,
                  caseCode: caseCode,
                  childName: childName)));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
      title: 'Notificaciones',
      child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const FamilyStepHeader(
                  screen: 32,
                  title: 'Notificaciones',
                  subtitle: 'Mantente al día con el estado de tu solicitud.',
                  icon: Icons.notifications_active_outlined),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final option in const [
                  ('todas', 'Todas'),
                  ('no_leidas', 'No leídas'),
                  ('leidas', 'Leídas')
                ])
                  ChoiceChip(
                      label: ContigoText(option.$2),
                      selected: _filter == option.$1,
                      selectedColor: ContigoColors.vino,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                          color: _filter == option.$1
                              ? Colors.white
                              : ContigoColors.vinoOscuro),
                      onSelected: (_) {
                        setState(() => _filter = option.$1);
                        _load();
                      }),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Text('${_tr('Sin leer')}: $_unread'),
                const Spacer(),
                TextButton(
                    onPressed: _working ? null : _markAll,
                    child: const ContigoText('Marcar todas como leídas')),
              ]),
              if (_loading)
                const Padding(
                    padding: EdgeInsets.all(25),
                    child: Center(child: CircularProgressIndicator())),
              if (_error != null) ...[
                ErrorNotice(_error!),
                OutlinedButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const ContigoText('Reintentar')),
              ],
              if (!_loading && _items.isEmpty && _error == null)
                const ContigoPanel(
                    color: ContigoColors.azul,
                    child: ContigoText('No tienes notificaciones en esta categoría.')),
              for (final item in _items) _notification(item),
              if (_items.length < _total)
                Center(
                    child: TextButton.icon(
                        onPressed:
                            _loadingMore ? null : () => _load(more: true),
                        icon: _loadingMore
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.expand_more),
                        label: const ContigoText('Ver más notificaciones'))),
            ],
          ))));

  Widget _notification(Map<String, dynamic> item) {
    final unread = item['leidaEn'] == null;
    final type = followupString(item['tipo']).toUpperCase();
    final isDoc = type.contains('DOCUMENTO') || type.contains('CAPTURA');
    final icon = isDoc
        ? Icons.description_outlined
        : type.contains('MENSAJE')
            ? Icons.sms_outlined
            : type.contains('ESTADO')
                ? Icons.sync_rounded
                : Icons.info_outline;
    return Card(
      color: unread ? ContigoColors.rosa : Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
            backgroundColor: ContigoColors.crema,
            child: Icon(icon, color: ContigoColors.vino)),
        title: Row(children: [
          Expanded(
              child: Text(followupString(item['titulo'], _tr('Notificación')),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: ContigoColors.vinoOscuro))),
          if (unread)
            const CircleAvatar(radius: 4, backgroundColor: ContigoColors.vino),
        ]),
        subtitle:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 4),
          Text(followupString(item['cuerpo'])
              .replaceAll('Vanguardia', 'CONTIGO')),
          const SizedBox(height: 5),
          Text(followupDateTime(item['creadaEn']),
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
        onTap: _working ? null : () => _open(item),
      ),
    );
  }
}

// Pantalla 33: datos reales de los artículos y contactos oficiales del backend.
class FamilyHelpPage extends StatefulWidget {
  final Session session;
  const FamilyHelpPage({super.key, required this.session});
  @override
  State<FamilyHelpPage> createState() => _FamilyHelpPageState();
}

class _FamilyHelpPageState extends State<FamilyHelpPage> {
  late Future<List<dynamic>> _loadFuture;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _loadFuture = Future.wait([
      widget.session.api.get('/ayuda/articulos'),
      widget.session.api.get('/configuracion/contactos'),
    ]);
    if (mounted) setState(() {});
  }

  Future<void> _contact(String kind, String value) async {
    final raw = value.trim();
    if (raw.isEmpty) return;
    final Uri? uri = switch (kind) {
      'tel' => Uri(scheme: 'tel', path: raw.replaceAll(RegExp(r'[^+0-9]'), '')),
      'mailto' => Uri(scheme: 'mailto', path: raw),
      _ => Uri.tryParse(raw),
    };
    if (uri == null ||
        !{'tel', 'mailto', 'https', 'http'}.contains(uri.scheme)) {
      if (mounted) showMessage(context, 'Contacto no disponible.');
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          mounted) {
        showMessage(context, 'No se pudo abrir el contacto.');
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
      title: 'Ayuda y recursos',
      child: FutureBuilder<List<dynamic>>(
          future: _loadFuture,
          builder: (context, snap) {
            final articles = snap.hasData
                ? followupObjects(snap.data![0])
                : <Map<String, dynamic>>[];
            final contacts = snap.hasData
                ? followupObject(snap.data![1])
                : <String, dynamic>{};
            return RefreshIndicator(
              onRefresh: () async {
                _load();
                await _loadFuture;
              },
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    const FamilyStepHeader(
                        screen: 33,
                        title: 'Ayuda y recursos',
                        subtitle:
                            'Encuentra guías y respuestas para completar tu solicitud.',
                        icon: Icons.help_center_outlined),
                    const SizedBox(height: 16),
                    if (snap.connectionState != ConnectionState.done)
                      const Center(child: CircularProgressIndicator()),
                    if (snap.hasError) ...[
                      ErrorNotice(snap.error.toString()),
                      OutlinedButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: const ContigoText('Reintentar')),
                    ],
                    if (snap.hasData && articles.isEmpty)
                      const ContigoPanel(
                          color: ContigoColors.azul,
                          child: ContigoText(
                              'No hay guías publicadas por el equipo por el momento.')),
                    for (var i = 0; i < articles.length; i++)
                      _helpArticle(articles[i], i),
                    const SizedBox(height: 12),
                    if (contacts.isNotEmpty) _contactsPanel(contacts),
                  ]),
            );
          })));

  Widget _helpArticle(Map<String, dynamic> article, int index) {
    const colors = [
      ContigoColors.rosa,
      ContigoColors.azul,
      ContigoColors.amarillo,
      ContigoColors.lila
    ];
    const icons = [
      Icons.menu_book_outlined,
      Icons.photo_camera_outlined,
      Icons.help_outline,
      Icons.shield_outlined
    ];
    final title = followupString(article['titulo'], _tr('Guía de ayuda'));
    final body =
        followupString(article['cuerpo'], followupString(article['contenido']));
    final displayedBody = body.isEmpty || followupIsPlaceholderContent(body)
        ? ContigoLanguage.translate('Guía pendiente de publicación.')
        : body;
    return Card(
      color: colors[index % colors.length],
      child: ExpansionTile(
        leading: Icon(icons[index % icons.length], color: ContigoColors.vino),
        title: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: ContigoColors.vinoOscuro)),
        subtitle: Text(
            displayedBody.length > 75
                ? '${displayedBody.substring(0, 75)}…'
                : displayedBody,
            maxLines: 2, overflow: TextOverflow.ellipsis),
        children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(displayedBody)))
        ],
      ),
    );
  }

  Widget _contactsPanel(Map<String, dynamic> contacts) {
    if (contacts['dePrueba'] == true) {
      return const ContigoPanel(
          color: Color(0xFFECF5E9),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.support_agent, color: ContigoColors.vino),
                  SizedBox(width: 8),
                  ContigoText('Contacto de apoyo',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: ContigoColors.vinoOscuro,
                          fontSize: 17))
                ]),
                ContigoText(
                    'Los contactos oficiales de apoyo están pendientes de publicación.')
              ]));
    }

    final contactsFlat = <(String, String, String)>[];
    void add(String label, String kind, dynamic value) {
      final text = followupString(value);
      if (text.isNotEmpty) contactsFlat.add((label, kind, text));
    }

    // Los nombres de las propiedades dependen de la configuración oficial.
    add('Teléfono de apoyo', 'tel',
        contacts['telefono'] ?? contacts['tel'] ?? contacts['telefonoApoyo']);
    add('Correo de apoyo', 'mailto',
        contacts['correo'] ?? contacts['email'] ?? contacts['correoApoyo']);
    add('Sitio oficial', 'https', contacts['web'] ?? contacts['sitioWeb']);
    final hours = followupString(contacts['horario'] ?? contacts['horarios']);
    return ContigoPanel(
        color: const Color(0xFFECF5E9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.support_agent, color: ContigoColors.vino),
            SizedBox(width: 8),
            ContigoText('Contacto de apoyo',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: ContigoColors.vinoOscuro,
                    fontSize: 17))
          ]),
          if (hours.isNotEmpty) Text('${_tr('Horario')}: $hours'),
          if (contactsFlat.isEmpty)
            const ContigoText('Los contactos oficiales estarán disponibles aquí.'),
          for (final entry in contactsFlat)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    const Icon(Icons.chevron_right, color: ContigoColors.vino),
                title: ContigoText(entry.$1),
                subtitle: Text(entry.$3),
                onTap: () => _contact(entry.$2, entry.$3)),
        ]));
  }
}

// Pantalla 34: identifica el requisito realmente rechazado y lleva a su nueva captura.
class FamilyDocumentCorrectionPage extends StatefulWidget {
  final Session session;
  final String requestId;
  const FamilyDocumentCorrectionPage(
      {super.key, required this.session, required this.requestId});
  @override
  State<FamilyDocumentCorrectionPage> createState() =>
      _FamilyDocumentCorrectionPageState();
}

class _FamilyDocumentCorrectionPageState
    extends State<FamilyDocumentCorrectionPage> {
  late Future<dynamic> _future;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future =
        widget.session.api.get('/solicitudes/${widget.requestId}/documentos');
    if (mounted) setState(() {});
  }

  Future<void> _open(Map<String, dynamic> requirement) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => DocumentDetailPage(
                session: widget.session,
                requestId: widget.requestId,
                requirement: requirement)));
    if (mounted) _reload();
  }

  Future<void> _preview(String fileId) async {
    try {
      final signed =
          followupObject(await widget.session.api.get('/archivos/$fileId/url'));
      final url = Uri.tryParse(followupString(signed['url']));
      if (url == null || !['http', 'https'].contains(url.scheme)) {
        if (mounted) showMessage(context, 'No se pudo recuperar el archivo.');
        return;
      }
      if (!await launchUrl(url, mode: LaunchMode.externalApplication) &&
          mounted) {
        showMessage(context, 'No se pudo abrir el archivo.');
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => _localized(() => FamilyPrototypeShell(
        title: 'Corrección de documento',
        child: FutureBuilder<dynamic>(
            future: _future,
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
                          OutlinedButton.icon(
                              onPressed: _reload,
                              icon: const Icon(Icons.refresh),
                              label: const ContigoText('Reintentar')),
                        ])));
              }
              final requirements =
                  followupObjects(followupObject(snap.data)['requisitos']);
              final corrections =
                  requirements.where(followupRequiresCorrection).toList();
              return RefreshIndicator(
                onRefresh: () async {
                  _reload();
                  await _future;
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    const FamilyStepHeader(
                        screen: 34,
                        title: 'Corrección de documento',
                        subtitle: 'Reemplaza el archivo solicitado.',
                        icon: Icons.camera_alt_outlined),
                    const SizedBox(height: 12),
                    if (corrections.isEmpty)
                      const ContigoPanel(
                          color: ContigoColors.verdeClaro,
                          child: ContigoText(
                              'No tienes documentos con nuevas capturas pendientes.')),
                    for (final requirement in corrections)
                      _correctionCard(requirement),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => DocumentsFlowPage(
                                      session: widget.session,
                                      requestId: widget.requestId,
                                      caseCode: '')));
                          if (mounted) _reload();
                        },
                        icon: const Icon(Icons.folder_open_outlined),
                        label: const ContigoText('Ver todos los documentos')),
                  ],
                ),
              );
            }),
      ));

  Widget _correctionCard(Map<String, dynamic> requirement) {
    final type = followupObject(requirement['tipoDocumento']);
    final correction = followupObject(requirement['correccion']);
    final name = followupString(type['nombre'], _tr('Documento'));
    final reason = followupString(correction['motivo'],
        _tr('Este documento necesita una captura nueva.'));
    final observations = followupString(correction['observaciones']);
    final fileId = followupFileId(requirement);
    return Card(
        child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ContigoPanel(
            color: ContigoColors.amarillo,
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded,
                  color: ContigoColors.vino, size: 32),
              const SizedBox(width: 9),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const ContigoText('Se necesita una nueva captura',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ContigoColors.vinoOscuro)),
                    Text(reason),
                    if (observations.isNotEmpty) Text(observations),
                  ])),
            ])),
        const SizedBox(height: 12),
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined,
                color: ContigoColors.vino),
            title: const ContigoText('Documento:'),
            subtitle: Text(name,
                style: const TextStyle(fontWeight: FontWeight.bold))),
        if (fileId != null) ...[
          const ContigoText('Archivo anterior:',
              style: TextStyle(fontWeight: FontWeight.w600)),
          OutlinedButton.icon(
              onPressed: () => _preview(fileId),
              icon: const Icon(Icons.visibility_outlined),
              label: const ContigoText('Ver imagen o archivo enviado')),
        ],
        const SizedBox(height: 12),
        ElevatedButton.icon(
            onPressed: () => _open(requirement),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const ContigoText('Tomar nueva foto o elegir archivo')),
      ]),
    ));
  }
}
