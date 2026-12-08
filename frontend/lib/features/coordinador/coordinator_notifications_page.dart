import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../seguimiento/followup_data.dart';
import 'coordinator_errors.dart';
import 'coordinator_messages_page.dart';

String _tr(String s) => ContigoLanguage.translate(s);

class CoordinatorNotificationsPage extends StatefulWidget {
  final Session session;
  const CoordinatorNotificationsPage({super.key, required this.session});
  @override
  State<CoordinatorNotificationsPage> createState() =>
      _CoordinatorNotificationsPageState();
}

class _CoordinatorNotificationsPageState
    extends State<CoordinatorNotificationsPage> {
  String filter = 'todas';
  List<Map<String, dynamic>> items = [];
  int page = 1, total = 0, unread = 0;
  bool loading = true, working = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool more = false}) async {
    if (more && (working || items.length >= total)) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final next = more ? page + 1 : 1;
      final data = followupObject(
        await widget.session.api.get(
          '/notificaciones?estado=$filter&page=$next&limit=20',
        ),
      );
      if (!mounted) return;
      final batch = followupObjects(data['datos']);
      setState(() {
        page = next;
        items = more ? followupAppendUnique(items, batch) : batch;
        total =
            int.tryParse(
              followupObject(data['paginacion'])['total']?.toString() ?? '',
            ) ??
            items.length;
        unread = int.tryParse(data['noLeidas']?.toString() ?? '') ?? 0;
      });
    } catch (e) {
      if (mounted) setState(() => error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> markAll() async {
    if (working || unread == 0) return;
    setState(() => working = true);
    try {
      await widget.session.api.post('/notificaciones/leer-todas', {});
      if (mounted) await load();
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> open(Map<String, dynamic> notification) async {
    if (working) return;
    setState(() => working = true);
    try {
      if (notification['leidaEn'] == null && notification['id'] != null) {
        await widget.session.api.patch(
          '/notificaciones/${notification['id']}/leida',
          {},
        );
      }
      if (!mounted) return;
      final id = notification['solicitudId']?.toString();
      final link = notification['enlace']?.toString() ?? '';
      if (id != null &&
          id.isNotEmpty &&
          (link.contains('/mensajes') ||
              notification['tipo'] == 'MENSAJE_NUEVO')) {
        String code = '';
        try {
          final caseData = followupObject(
            await widget.session.api.get('/solicitudes/$id'),
          );
          code = followupString(caseData['codigo']);
        } catch (_) {
          /* El ID basta para mostrar la conversación. */
        }
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CoordinatorMessagesPage(
              session: widget.session,
              requestId: id,
              caseCode: code,
            ),
          ),
        );
      } else if (id != null && id.isNotEmpty) {
        showMessage(
          context,
          _tr('Notificación leída. Abre el expediente desde el tablero.'),
        );
      }
      if (mounted) await load();
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current,
    builder: (_, __, ___) => ContigoScaffold(
      title: 'Notificaciones',
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              _tr('Notificaciones'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text('${_tr('No leídas')}: $unread'),
            Wrap(
              spacing: 6,
              children: [
                for (final item in const [
                  ('todas', 'Todas'),
                  ('no_leidas', 'No leídas'),
                  ('leidas', 'Leídas'),
                ])
                  ChoiceChip(
                    label: Text(_tr(item.$2)),
                    selected: filter == item.$1,
                    onSelected: (_) {
                      filter = item.$1;
                      load();
                    },
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: working || unread == 0 ? null : markAll,
                icon: const Icon(Icons.done_all),
                label: Text(_tr('Marcar todas como leídas')),
              ),
            ),
            if (loading) const LinearProgressIndicator(),
            if (error != null) ...[
              ErrorNotice(error!),
              TextButton(onPressed: load, child: Text(_tr('Reintentar'))),
            ],
            if (!loading && error == null && items.isEmpty)
              Text(_tr('No hay notificaciones.')),
            ...items.map(
              (e) => Card(
                child: ListTile(
                  leading: Icon(
                    e['leidaEn'] == null
                        ? Icons.notifications_active
                        : Icons.notifications_none,
                    color: ContigoColors.vino,
                  ),
                  title: Text(followupString(e['titulo'], _tr('Notificación'))),
                  subtitle: Text(
                    '${followupString(e['cuerpo'])}\n${followupDateTime(e['creadaEn'])}',
                  ),
                  onTap: working ? null : () => open(e),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            ),
            if (!loading && items.length < total)
              TextButton(
                onPressed: working ? null : () => load(more: true),
                child: Text(_tr('Ver más')),
              ),
          ],
        ),
      ),
    ),
  );
}
