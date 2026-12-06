import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'coordinator_action_rules.dart';

String _tr(String spanish) => ContigoLanguage.translate(spanish);

String _errorText(Object error) => error is ApiException
    ? _tr(coordinatorActionErrorText(error.code, error.message))
    : _tr(error.toString());

Map<String, dynamic> _obj(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

/// Reconstruye toda la pantalla si cambia el idioma.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
  valueListenable: ContigoLanguage.current,
  builder: (context, _, child) => build(),
);

/// Título del acceso desde el detalle del caso.
String coordinatorAssignmentLinkTitle() => _tr('Voluntario asignado');

/// F3: el coordinador asigna, reasigna o cierra la asignación del voluntario
/// de un caso.
class CoordinatorAssignmentPage extends StatefulWidget {
  final Session session;
  final String requestId, code, name;
  const CoordinatorAssignmentPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.code,
    required this.name,
  });
  @override
  State<CoordinatorAssignmentPage> createState() =>
      _CoordinatorAssignmentPageState();
}

class _CoordinatorAssignmentPageState extends State<CoordinatorAssignmentPage> {
  bool loading = true;
  bool busy = false;
  String? error;
  String? caseState;
  bool boardRowFound = false;
  List<CoordinatorCurrentAssignment> current = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _query(Map<String, String> params) =>
      Uri(queryParameters: params).query;

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final api = widget.session.api;
      final detail = _obj(await api.get('/solicitudes/${widget.requestId}'));
      final state = detail['estado']?.toString();
      final code = (detail['codigo'] ?? widget.code).toString();

      Map<String, dynamic>? row;
      final boardQuery = CoordinatorAssignmentRules.boardQueryForCase(
        code,
        state,
      );
      if (boardQuery != null) {
        row = CoordinatorAssignmentRules.boardRowFor(
          await api.get('/solicitudes?${_query(boardQuery)}'),
          widget.requestId,
        );
      }

      var ids = const <String, String>{};
      if (CoordinatorAssignmentRules.needsLog(row)) {
        final entries = <Map<String, dynamic>>[];
        for (
          var page = 1;
          page <= CoordinatorAssignmentRules.maxLogPages;
          page++
        ) {
          final log = _obj(
            await api.get(
              '/solicitudes/${widget.requestId}/bitacora?page=$page&limit=${CoordinatorAssignmentRules.logPageSize}',
            ),
          );
          final data = log['datos'];
          if (data is List) {
            entries.addAll(data.whereType<Map>().map(_obj));
          }
          final total =
              int.tryParse(
                _obj(log['paginacion'])['total']?.toString() ?? '',
              ) ??
              0;
          if (page * CoordinatorAssignmentRules.logPageSize >= total) break;
        }
        ids = CoordinatorAssignmentRules.activeAssignmentIdsFromLog(entries);
      }

      if (!mounted) return;
      setState(() {
        caseState = state;
        boardRowFound = row != null;
        current = CoordinatorAssignmentRules.currentAssignments(
          boardRow: row,
          idsByVolunteer: ids,
        );
      });
    } catch (e) {
      if (mounted) setState(() => error = _errorText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<Map<String, dynamic>?> _pickVolunteer(String title) =>
      Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => CoordinatorVolunteerPickerPage(
            session: widget.session,
            title: title,
            assignedIds: current.map((a) => a.volunteerId).toSet(),
          ),
        ),
      );

  /// Confirmación con notas internas opcionales. Devuelve `null` si se cancela.
  Future<String?> _confirmWithNotes(
    String title,
    String message,
    String confirmLabel,
  ) => showDialog<String>(
    context: context,
    builder: (_) => _NotesConfirmDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    ),
  );

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => busy = true);
    try {
      await action();
      if (!mounted) return;
      showMessage(context, done);
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, _errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _assign() async {
    final volunteer = await _pickVolunteer(_tr('Asignar voluntario'));
    if (volunteer == null || !mounted) return;
    final name = CoordinatorAssignmentRules.volunteerName(volunteer);
    final notes = await _confirmWithNotes(
      _tr('Asignar voluntario'),
      '$name ${_tr('podrá ver este caso y capturar sus documentos. Recibirá un aviso.')}',
      _tr('Asignar'),
    );
    if (notes == null || !mounted) return;
    await _run(
      () => widget.session.api.post(
        '/solicitudes/${widget.requestId}/asignaciones',
        CoordinatorAssignmentRules.createPayload(
          volunteer['id'].toString(),
          notes,
        ),
      ),
      _tr('Voluntario asignado.'),
    );
  }

  Future<void> _reassign(CoordinatorCurrentAssignment assignment) async {
    final volunteer = await _pickVolunteer(_tr('Reasignar caso'));
    if (volunteer == null || !mounted) return;
    final from = assignment.name ?? _tr('Voluntario asignado');
    final to = CoordinatorAssignmentRules.volunteerName(volunteer);
    final notes = await _confirmWithNotes(
      _tr('Reasignar caso'),
      '${_tr('Nuevo voluntario')}: $to\n${_tr('Voluntario anterior')}: $from\n\n${_tr('El voluntario anterior dejará de ver el caso de inmediato.')}',
      _tr('Reasignar'),
    );
    if (notes == null || !mounted) return;
    await _run(
      () => widget.session.api.patch(
        '/asignaciones/${assignment.assignmentId}',
        CoordinatorAssignmentRules.reassignPayload(
          volunteer['id'].toString(),
          notes,
        ),
      ),
      _tr('Caso reasignado.'),
    );
  }

  Future<void> _close(CoordinatorCurrentAssignment assignment) async {
    final name = assignment.name ?? _tr('Voluntario asignado');
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(_tr('Cerrar asignación')),
        content: Text(
          '$name ${_tr('dejará de ver este caso de inmediato. El caso no se cierra.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(_tr('Cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(_tr('Cerrar asignación')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await _run(
      () => widget.session.api.patch(
        '/asignaciones/${assignment.assignmentId}',
        CoordinatorAssignmentRules.closePayload(),
      ),
      _tr('Asignación cerrada.'),
    );
  }

  Widget _assignmentCard(CoordinatorCurrentAssignment a) {
    final canReassign = CoordinatorAssignmentRules.canReassign(
      caseState,
      a.assignmentId,
    );
    final canClose = CoordinatorAssignmentRules.canClose(a.assignmentId);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(
              Icons.person_outline,
              color: ContigoColors.vino,
            ),
            title: Text(a.name ?? _tr('Voluntario asignado')),
            subtitle: a.assignmentId == null
                ? Text(_tr('Esta asignación no se puede cambiar desde la app.'))
                : null,
          ),
          if (canReassign || canClose)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Wrap(
                spacing: 4,
                children: [
                  if (canReassign)
                    TextButton.icon(
                      onPressed: busy ? null : () => _reassign(a),
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: Text(_tr('Reasignar')),
                    ),
                  if (canClose)
                    TextButton.icon(
                      onPressed: busy ? null : () => _close(a),
                      icon: const Icon(Icons.person_remove_outlined),
                      label: Text(_tr('Cerrar asignación')),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: _tr('Voluntario'),
    child: _localized(
      () => RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            FamilyStepHeader(
              screen: 44,
              title: _tr('Voluntario del caso'),
              subtitle: _tr(
                'Asigna o cambia al voluntario que acompaña la captura de documentos.',
              ),
              icon: Icons.volunteer_activism_outlined,
            ),
            const SizedBox(height: 12),
            ContigoPanel(
              color: ContigoColors.rosa,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  Text('${_tr('Caso')} ${widget.code}'),
                  if (caseState != null)
                    Text(
                      '${_tr('Estado del caso')}: ${_tr(coordinatorCaseStateLabel(caseState))}',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (loading) const LinearProgressIndicator(),
            if (error != null) ...[
              ErrorNotice(error!),
              TextButton(
                onPressed: loading ? null : _load,
                child: Text(_tr('Reintentar')),
              ),
            ],
            if (!loading && error == null) ...[
              Text(
                _tr('Asignación vigente'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              if (current.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(_tr('Este caso no tiene voluntario asignado.')),
                ),
              ...current.map(_assignmentCard),
              if (!boardRowFound)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _tr(
                      'No se pudo confirmar la lista completa de voluntarios del caso.',
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              if (CoordinatorAssignmentRules.canAssign(caseState))
                FilledButton.icon(
                  onPressed: busy ? null : _assign,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: Text(
                    current.isEmpty
                        ? _tr('Asignar voluntario')
                        : _tr('Asignar otro voluntario'),
                  ),
                )
              else
                ContigoPanel(
                  color: ContigoColors.amarillo,
                  child: Text(
                    _tr('El caso terminó: no se asignan voluntarios.'),
                  ),
                ),
              const SizedBox(height: 12),
              ContigoPanel(
                color: ContigoColors.azul,
                child: Text(
                  _tr(
                    'Al reasignar o cerrar, el voluntario anterior deja de ver el caso de inmediato. El voluntario nuevo recibe un aviso.',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Lista de voluntarios activos (`GET /voluntarios`) con búsqueda y la carga
/// de cada uno. Devuelve el voluntario elegido.
class CoordinatorVolunteerPickerPage extends StatefulWidget {
  final Session session;
  final String title;
  final Set<String> assignedIds;
  const CoordinatorVolunteerPickerPage({
    super.key,
    required this.session,
    required this.title,
    this.assignedIds = const {},
  });
  @override
  State<CoordinatorVolunteerPickerPage> createState() =>
      _CoordinatorVolunteerPickerPageState();
}

class _CoordinatorVolunteerPickerPageState
    extends State<CoordinatorVolunteerPickerPage> {
  final search = TextEditingController();
  int page = 1;
  late Future<dynamic> future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _load({bool resetPage = false}) {
    if (resetPage) page = 1;
    final params = CoordinatorAssignmentRules.volunteerQuery(
      page: page,
      search: search.text,
    );
    future = widget.session.api.get(
      '/voluntarios?${Uri(queryParameters: params).query}',
    );
    if (mounted) setState(() {});
  }

  Widget _results() => FutureBuilder<dynamic>(
    future: future,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      if (snap.hasError) {
        return Column(
          children: [
            ErrorNotice(_errorText(snap.error!)),
            TextButton(onPressed: _load, child: Text(_tr('Reintentar'))),
          ],
        );
      }
      final data = _obj(snap.data);
      final volunteers = data['datos'] is List
          ? (data['datos'] as List).whereType<Map>().map(_obj).toList()
          : <Map<String, dynamic>>[];
      final total =
          int.tryParse(_obj(data['paginacion'])['total']?.toString() ?? '') ??
          volunteers.length;
      return Column(
        children: [
          if (volunteers.isEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(_tr('No se encontraron voluntarios activos.')),
            ),
          ...volunteers.map((v) {
            final assigned = widget.assignedIds.contains(v['id']?.toString());
            final cases = CoordinatorAssignmentRules.activeCases(v);
            return Card(
              child: ListTile(
                leading: Icon(
                  Icons.person_outline,
                  color: assigned ? Colors.grey : ContigoColors.vino,
                ),
                title: Text(CoordinatorAssignmentRules.volunteerName(v)),
                subtitle: Text(
                  '${_tr('Casos activos')}: $cases${assigned ? ' · ${_tr('Ya asignado a este caso')}' : ''}',
                ),
                trailing: assigned
                    ? null
                    : const Icon(Icons.chevron_right_rounded),
                enabled: !assigned && v['id'] != null,
                onTap: () => Navigator.pop(context, v),
              ),
            );
          }),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton(
                onPressed: page <= 1
                    ? null
                    : () {
                        page--;
                        _load();
                      },
                child: Text(_tr('Anterior')),
              ),
              Flexible(
                child: Text(
                  '${_tr('Página')} $page · $total',
                  textAlign: TextAlign.center,
                ),
              ),
              OutlinedButton(
                onPressed: CoordinatorAssignmentRules.hasMore(page, total)
                    ? () {
                        page++;
                        _load();
                      }
                    : null,
                child: Text(_tr('Siguiente')),
              ),
            ],
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: _tr('Voluntarios'),
    child: _localized(
      () => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          FamilyStepHeader(
            screen: 44,
            title: widget.title,
            subtitle: _tr(
              'Elige a un voluntario activo. La carga indica cuántos casos tiene asignados ahora.',
            ),
            icon: Icons.groups_outlined,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: search,
            textInputAction: TextInputAction.search,
            decoration: fieldDecoration(
              'Nombre del voluntario',
              icon: Icons.search,
            ),
            onSubmitted: (_) => _load(resetPage: true),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _load(resetPage: true),
            icon: const Icon(Icons.refresh),
            label: Text(_tr('Buscar / actualizar')),
          ),
          const SizedBox(height: 10),
          _results(),
        ],
      ),
    ),
  );
}

class _NotesConfirmDialog extends StatefulWidget {
  final String title, message, confirmLabel;
  const _NotesConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
  });
  @override
  State<_NotesConfirmDialog> createState() => _NotesConfirmDialogState();
}

class _NotesConfirmDialogState extends State<_NotesConfirmDialog> {
  final notes = TextEditingController();

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            maxLines: 3,
            maxLength: CoordinatorAssignmentRules.maxNotes,
            decoration: fieldDecoration('Notas internas (opcional)'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(_tr('Cancelar')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, notes.text),
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}
