import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../seguimiento/followup_data.dart';
import 'coordinator_errors.dart';

String _tr(String s) => ContigoLanguage.translate(s);

/// Mensajes del caso para coordinadores; no modifica la mensajería familiar.
class CoordinatorMessagesPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final String caseCode;
  const CoordinatorMessagesPage({
    super.key,
    required this.session,
    required this.requestId,
    this.caseCode = '',
  });
  @override
  State<CoordinatorMessagesPage> createState() =>
      _CoordinatorMessagesPageState();
}

class _CoordinatorMessagesPageState extends State<CoordinatorMessagesPage> {
  final controller = TextEditingController();
  List<Map<String, dynamic>> messages = [];
  String? cursor, error;
  bool loading = true, more = false, sending = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> load({bool older = false}) async {
    if (older && (more || cursor == null)) return;
    setState(() {
      if (older) {
        more = true;
      } else {
        loading = true;
      }
      error = null;
    });
    try {
      final data = followupObject(
        await widget.session.api.get(
          '/solicitudes/${widget.requestId}/mensajes?limit=30${older ? '&antesDe=$cursor' : ''}',
        ),
      );
      final items = followupObjects(data['datos']);
      if (!mounted) return;
      setState(() {
        messages = older ? followupAppendUnique(messages, items) : items;
        cursor = data['siguiente']?.toString();
      });
      final unread = items.where(followupIsUnread).toList();
      if (!older && unread.isNotEmpty) {
        try {
          await widget.session.api.post(
            '/solicitudes/${widget.requestId}/mensajes/leidos',
            {'hastaId': unread.first['id'].toString()},
          );
          if (mounted)
            setState(() {
              for (final m in messages) {
                if (followupIsUnread(m))
                  m['leidoEn'] = DateTime.now().toIso8601String();
              }
            });
        } catch (_) {
          /* No interrumpir la lectura si falla el acuse. */
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = mensajeDeError(e));
    } finally {
      if (mounted)
        setState(() {
          loading = false;
          more = false;
        });
    }
  }

  Future<void> send() async {
    final text = controller.text.trim();
    if (sending || text.isEmpty) return;
    setState(() => sending = true);
    try {
      await widget.session.api.request(
        'POST',
        '/solicitudes/${widget.requestId}/mensajes',
        data: {'cuerpo': text},
        headers: {'Idempotency-Key': const Uuid().v4()},
      );
      if (mounted) controller.clear();
      await load();
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> attach() async {
    if (sending) return;
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (file == null) return;
      final length = await file.length();
      if (length != null && length > 10 * 1024 * 1024) {
        if (mounted) showMessage(context, _tr('El archivo supera los 10 MB.'));
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > 10 * 1024 * 1024) {
        if (mounted)
          showMessage(context, _tr('Archivo inválido o superior a 10 MB.'));
        return;
      }
      final ext = file.extension?.toLowerCase();
      final mime = ext == 'pdf'
          ? 'application/pdf'
          : ext == 'png'
          ? 'image/png'
          : 'image/jpeg';
      if (!mounted) return;
      setState(() => sending = true);
      await widget.session.api.uploadPage(
        '/solicitudes/${widget.requestId}/mensajes',
        bytes,
        file.name,
        mime,
        const Uuid().v4(),
      );
      await load();
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> openFile(String id) async {
    try {
      final data = followupObject(
        await widget.session.api.get('/archivos/$id/url'),
      );
      final uri = Uri.tryParse(followupString(data['url']));
      if (uri == null ||
          !['https', 'http'].contains(uri.scheme) ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('Could not open attachment');
      }
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current,
    builder: (_, __, ___) => ContigoScaffold(
      title: 'Mensajes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mismo estilo que los encabezados de las demás pantallas.
                Text(
                  _tr('Mensajes con la familia'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: ContigoColors.vinoOscuro,
                  ),
                ),
                Text(
                  '${_tr('Caso')}: ${widget.caseCode.isNotEmpty ? widget.caseCode : widget.requestId}',
                ),
                if (error != null) ErrorNotice(error!),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: load,
                    child: ListView(
                      reverse: true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      children: [
                        if (messages.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              _tr('Todavía no hay mensajes de la familia.'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ...messages.map((m) {
                          final mine = m['esMio'] == true;
                          final author = followupObject(m['autor']);
                          final file = followupObject(m['archivo']);
                          return Align(
                            alignment: mine
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: Card(
                                color: mine ? ContigoColors.rosa : Colors.white,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        mine
                                            ? _tr('Tú')
                                            : followupString(
                                                author['nombre'],
                                                _tr('Familia'),
                                              ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (followupString(
                                        m['cuerpo'],
                                      ).isNotEmpty)
                                        Text(followupString(m['cuerpo'])),
                                      if (file['id'] != null)
                                        TextButton.icon(
                                          onPressed: () =>
                                              openFile(file['id'].toString()),
                                          icon: const Icon(Icons.attach_file),
                                          label: Text(_tr('Abrir archivo')),
                                        ),
                                      Text(
                                        followupDateTime(m['creadoEn']),
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                        if (cursor != null)
                          TextButton(
                            onPressed: more ? null : () => load(older: true),
                            child: Text(_tr('Ver mensajes anteriores')),
                          ),
                        if (error != null)
                          TextButton(
                            onPressed: load,
                            child: Text(_tr('Reintentar')),
                          ),
                      ],
                    ),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton(
                    tooltip: _tr('Adjuntar imagen o PDF'),
                    onPressed: sending ? null : attach,
                    icon: const Icon(Icons.attach_file),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: !sending,
                      minLines: 1,
                      maxLines: 3,
                      maxLength: 4000,
                      decoration: InputDecoration(
                        hintText: _tr('Escribe un mensaje...'),
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _tr('Enviar mensaje'),
                    onPressed: sending ? null : send,
                    icon: sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: ContigoColors.vino,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Enlace con contador actualizado al regresar del chat del caso.
class CoordinatorMessagesEntry extends StatefulWidget {
  final Session session;
  final String requestId;
  final String caseCode;
  const CoordinatorMessagesEntry({
    super.key,
    required this.session,
    required this.requestId,
    this.caseCode = '',
  });
  @override
  State<CoordinatorMessagesEntry> createState() =>
      _CoordinatorMessagesEntryState();
}

class _CoordinatorMessagesEntryState extends State<CoordinatorMessagesEntry> {
  late Future<dynamic> future;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    future = widget.session.api.get(
      '/solicitudes/${widget.requestId}/mensajes?limit=1',
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: future,
    builder: (context, snap) {
      final unread =
          int.tryParse(
            followupObject(snap.data)['noLeidos']?.toString() ?? '',
          ) ??
          0;
      return Card(
        child: ListTile(
          leading: const Icon(
            Icons.chat_bubble_outline,
            color: ContigoColors.vino,
          ),
          title: Text(
            unread > 0 ? '${_tr('Mensajes')} ($unread)' : _tr('Mensajes'),
          ),
          subtitle: snap.hasError
              ? Text(mensajeDeError(snap.error!))
              : unread > 0
              ? Text(_tr('Mensajes sin leer'))
              : null,
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CoordinatorMessagesPage(
                  session: widget.session,
                  requestId: widget.requestId,
                  caseCode: widget.caseCode,
                ),
              ),
            );
            if (mounted) _reload();
          },
        ),
      );
    },
  );
}
