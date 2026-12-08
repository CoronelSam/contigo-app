import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'coordinator_assignment_page.dart';
import 'coordinator_corrections.dart';
import 'coordinator_rules.dart';
import 'coordinator_honduras_page.dart';
import 'coordinator_action_rules.dart';
import 'coordinator_messages_page.dart';
import 'coordinator_notifications_page.dart';
import 'coordinator_document_preview_page.dart';
import 'coordinator_errors.dart';
import 'coordinator_display.dart';
import '../documentos/document_status.dart';
import '../seguimiento/followup_data.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
  valueListenable: ContigoLanguage.current,
  builder: (_, _, _) => build(),
);

/// Estado de un bloque de validación: sección del formulario o documento.
String _blockState(dynamic state) {
  final value = state?.toString();
  // Para el coordinador, un documento capturado es uno por validar.
  if (value == 'CAPTURADO') return 'Pendiente de validación';
  return const {'FALTA', 'VALIDADO', 'RECHAZADO'}.contains(value)
      ? documentStatusLabel(value)
      : followupSectionStatus(value);
}

/// Mensaje de un error para mostrar; un `StateError` sin su prefijo técnico.
String _errorText(Object error) => mensajeDeError(error);

Map<String, dynamic> _obj(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> _items(dynamic value) => value is List
    ? value.whereType<Map>().map(_obj).toList()
    : <Map<String, dynamic>>[];
String _isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _str(dynamic value, [String? fallback]) =>
    value == null || value.toString().trim().isEmpty
    ? fallback ?? _tr('No disponible')
    : value.toString();

/// Caso, autor y fecha de un evento de actividad.
String _activityDetail(Map<String, dynamic> event) {
  final author = _obj(event['autor'])['nombre']?.toString() ?? '';
  return [
    _str(event['codigoCaso'], _tr('Actividad del sistema')),
    if (author.trim().isNotEmpty) author,
    if (coordinatorDate(event['fecha']).isNotEmpty) coordinatorDate(event['fecha']),
  ].join(' · ');
}

void _go(BuildContext context, Widget page) {
  Navigator.push<void>(context, MaterialPageRoute(builder: (_) => page));
}

Widget _heading(int number, String title, String subtitle, IconData icon) =>
    FamilyStepHeader(
      screen: number,
      title: title,
      subtitle: subtitle,
      icon: icon,
    );

Widget _link(
  String title,
  IconData icon,
  VoidCallback onTap, {
  String? subtitle,
  int unread = 0,
}) => Card(
  child: ListTile(
    leading: Badge(
      isLabelVisible: unread > 0,
      label: Text('$unread'),
      child: Icon(icon, color: ContigoColors.vino),
    ),
    title: ContigoText(title),
    subtitle: subtitle == null ? null : Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  ),
);

class CoordinatorHomePage extends StatefulWidget {
  final Session session;
  const CoordinatorHomePage({super.key, required this.session});
  @override
  State<CoordinatorHomePage> createState() => _CoordinatorHomePageState();
}

class _CoordinatorHomePageState extends State<CoordinatorHomePage> {
  late Future<dynamic> _future;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.session.api.get('/coordinador/resumen');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Coordinador',
      actions: [
        FutureBuilder<dynamic>(
          future: widget.session.api.get(
            '/notificaciones?estado=no_leidas&page=1&limit=1',
          ),
          builder: (context, snap) {
            final count =
                int.tryParse(_obj(snap.data)['noLeidas']?.toString() ?? '') ??
                0;
            return IconButton(
              tooltip: _tr('Notificaciones'),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CoordinatorNotificationsPage(session: widget.session),
                  ),
                );
                if (mounted) _load();
              },
              icon: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                child: const Icon(Icons.notifications_outlined),
              ),
            );
          },
        ),
        IconButton(
          tooltip: _tr('Cerrar sesión'),
          onPressed: widget.session.signOut,
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
      child: FutureBuilder<dynamic>(
        future: _future,
        builder: (context, snap) {
          final data = _obj(snap.data);
          final counts = _obj(data['contadores']);
          return RefreshIndicator(
            onRefresh: () async {
              _load();
              try {
                await _future;
              } catch (_) {}
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                _heading(
                  42,
                  '¡Bienvenido, coordinador!',
                  'Gestiona y revisa los expedientes de las familias.',
                  Icons.dashboard_outlined,
                ),
                const SizedBox(height: 14),
                if (snap.connectionState != ConnectionState.done)
                  const LinearProgressIndicator(),
                if (snap.hasError) ...[
                  ErrorNotice(mensajeDeError(snap.error!)),
                  TextButton(
                    onPressed: _load,
                    child: const ContigoText('Reintentar'),
                  ),
                ],
                if (counts.isNotEmpty) ...[
                  if (counts.keys.any(
                    (key) => key == 'CAPTURA' || key == 'PAQUETE_EXTERIOR',
                  )) ...[
                    Text(
                      _tr('En preparación por la familia'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    _statsGrid(
                      counts,
                      (key) => key == 'CAPTURA' || key == 'PAQUETE_EXTERIOR',
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    _tr('Trabajo del equipo'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  _statsGrid(
                    counts,
                    (key) =>
                        key != 'CAPTURA' &&
                        key != 'PAQUETE_EXTERIOR' &&
                        key != 'BORRADOR',
                  ),
                ],
                const SizedBox(height: 12),
                _link(
                  'Tablero de solicitudes',
                  Icons.folder_open_outlined,
                  () => _go(
                    context,
                    CoordinatorCasesPage(session: widget.session),
                  ),
                ),
                _link(
                  'Actividad reciente',
                  Icons.history_rounded,
                  () => _go(
                    context,
                    CoordinatorActivityPage(session: widget.session),
                  ),
                ),
                const SizedBox(height: 12),
                ContigoText(
                  'Actividad reciente',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ..._items(data['actividad'])
                    .take(5)
                    .map(
                      (a) => ListTile(
                        leading: const Icon(
                          Icons.notifications_none,
                          color: ContigoColors.vino,
                        ),
                        title: Text(_str(a['descripcion'], _str(a['accion']))),
                        subtitle: Text(_activityDetail(a)),
                      ),
                    ),
                if (snap.connectionState == ConnectionState.done &&
                    !snap.hasError &&
                    _items(data['actividad']).isEmpty)
                  const ContigoText('No hay actividad reciente registrada.'),
              ],
            ),
          );
        },
      ),
    ),
  );
  Widget _statsGrid(
    Map<String, dynamic> counts,
    bool Function(String) include,
  ) {
    final entries = counts.entries
        .where((entry) => include(entry.key))
        .toList();
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.45,
      children: entries.map((entry) => _stat(entry.key, entry.value)).toList(),
    );
  }

  Widget _stat(String state, dynamic count) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () => _go(
      context,
      CoordinatorCasesPage(session: widget.session, initialState: state),
    ),
    child: ContigoPanel(
      color: ContigoColors.rosa,
      child: Column(
        children: [
          // La etiqueta ocupa siempre el mismo alto (1 o 2 líneas), así los
          // números quedan alineados en todas las tarjetas.
          Expanded(
            child: Center(
              child: Text(
                _tr(coordinatorCaseStateLabel(state)),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Text(
            _str(count, '0'),
            style: const TextStyle(
              fontSize: 26,
              color: ContigoColors.vinoOscuro,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

class CoordinatorCasesPage extends StatefulWidget {
  final Session session;
  final String initialState;
  const CoordinatorCasesPage({
    super.key,
    required this.session,
    this.initialState = '',
  });
  @override
  State<CoordinatorCasesPage> createState() => _CoordinatorCasesPageState();
}

class _CoordinatorCasesPageState extends State<CoordinatorCasesPage> {
  final search = TextEditingController();
  late String state = widget.initialState;
  String destination = '';
  int page = 1;
  late Future<dynamic> future;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load({bool resetPage = false}) {
    if (resetPage) page = 1;
    final params = CoordinatorRules.boardQuery(
      page: page,
      query: search.text,
      state: state,
      destination: destination,
    );
    future = widget.session.api.get(
      '/solicitudes?${Uri(queryParameters: params).query}',
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Solicitudes',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            43,
            'Tablero de solicitudes',
            'Busca y filtra los casos.',
            Icons.manage_search_outlined,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: search,
            decoration: fieldDecoration(
              'Nombre del niño o código',
              icon: Icons.search,
            ),
            onSubmitted: (_) => _load(resetPage: true),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: state,
            decoration: fieldDecoration('Estado'),
            items: [
              const DropdownMenuItem(value: '', child: ContigoText('Todos')),
              for (final code in const [
                'CAPTURA',
                'EN_REVISION',
                'INFO_ADICIONAL',
                'EN_EVALUACION',
                'PAQUETE_EXTERIOR',
                'COMPLETA',
                'ENVIADA',
                'ACEPTADA',
                'DENEGADA',
                'DERIVADA_HN',
                'ATENDIDA_HN',
              ])
                DropdownMenuItem(
                  value: code,
                  child: Text(_tr(coordinatorCaseStateLabel(code))),
                ),
            ],
            onChanged: (v) {
              state = v ?? '';
              _load(resetPage: true);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: destination,
            decoration: fieldDecoration('Destino'),
            items: const [
              DropdownMenuItem(value: '', child: ContigoText('Todos')),
              DropdownMenuItem(
                value: 'MEXICO',
                child: ContigoText('Hospital Shriners México'),
              ),
              DropdownMenuItem(
                value: 'INTERNACIONAL',
                child: ContigoText('Programa internacional'),
              ),
              DropdownMenuItem(
                value: 'HONDURAS',
                child: ContigoText('Honduras'),
              ),
              DropdownMenuItem(
                value: 'sin_decidir',
                child: ContigoText('Sin decidir'),
              ),
            ],
            onChanged: (v) {
              destination = v ?? '';
              _load(resetPage: true);
            },
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _load(resetPage: true),
            icon: const Icon(Icons.refresh),
            label: const ContigoText('Buscar / actualizar'),
          ),
          FutureBuilder<dynamic>(
            future: future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snap.hasError)
                return ErrorNotice(mensajeDeError(snap.error!));
              final cases = _items(_obj(snap.data)['datos']);
              if (cases.isEmpty) {
                return Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: ContigoText('No se encontraron casos.'),
                    ),
                    if (page > 1)
                      TextButton.icon(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () {
                          page--;
                          _load();
                        },
                        label: const ContigoText('Página anterior'),
                      ),
                  ],
                );
              }
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      _tr('Ordenados por tiempo en el estado actual: primero los que llevan más tiempo esperando.'),
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                  ...cases.map((c) {
                    final patient = _obj(c['paciente']);
                    final id = _str(c['id'], '');
                    final unread =
                        int.tryParse(_str(c['mensajesNoLeidos'], '0')) ?? 0;
                    return _link(
                      _str(patient['nombreCompleto'], _tr('Paciente')),
                      Icons.child_care_outlined,
                      () => _go(
                        context,
                        CoordinatorCasePage(
                          session: widget.session,
                          requestId: id,
                          code: _str(c['codigo'], ''),
                          name: _str(
                            patient['nombreCompleto'],
                            _tr('Paciente'),
                          ),
                        ),
                      ),
                      subtitle:
                          '${_str(c['codigo'], '')} · ${_tr(coordinatorCaseStateLabel(c['estado']?.toString()))}\n'
                          '${_tr('Días en este estado')}: ${_str(c['diasEnEstado'], '0')}'
                          '${unread > 0 ? '\n${_tr('Mensajes sin leer')}: $unread' : ''}',
                      unread: unread,
                    );
                  }),
                  const SizedBox(height: 10),
                  Builder(
                    builder: (context) {
                      final total =
                          int.tryParse(
                            _obj(
                                  _obj(snap.data)['paginacion'],
                                )['total']?.toString() ??
                                '',
                          ) ??
                          cases.length;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton(
                            onPressed: page <= 1
                                ? null
                                : () {
                                    page--;
                                    _load();
                                  },
                            child: const ContigoText('Anterior'),
                          ),
                          Text(
                            '${_tr('Página')} $page · $total ${_tr(total == 1 ? 'caso' : 'casos')}',
                          ),
                          OutlinedButton(
                            onPressed: CoordinatorRules.hasMore(page, total)
                                ? () {
                                    page++;
                                    _load();
                                  }
                                : null,
                            child: const ContigoText('Siguiente'),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class CoordinatorActivityPage extends StatelessWidget {
  final Session session;
  const CoordinatorActivityPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Actividad',
      child: FutureBuilder<dynamic>(
        future: session.api.get('/actividad?limit=50'),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return ErrorNotice(mensajeDeError(snap.error!));
          final entries = _items(_obj(snap.data)['datos']);
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _heading(
                42,
                'Actividad reciente',
                'Movimientos registrados en el sistema.',
                Icons.history,
              ),
              if (entries.isEmpty) const ContigoText('No hay actividad.'),
              ...entries.map(
                (e) => Card(
                  child: ListTile(
                    title: Text(_str(e['descripcion'], _str(e['accion']))),
                    subtitle: Text(_activityDetail(e)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class CoordinatorCasePage extends StatelessWidget {
  final Session session;
  final String requestId, code, name;
  const CoordinatorCasePage({
    super.key,
    required this.session,
    required this.requestId,
    required this.code,
    required this.name,
  });
  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Expediente',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            44,
            'Expediente del niño',
            'Consulta los datos y revisiones del caso.',
            Icons.assignment_ind_outlined,
          ),
          const SizedBox(height: 12),
          ContigoPanel(
            color: ContigoColors.rosa,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                Text('${_tr('Caso')} $code'),
              ],
            ),
          ),
          FutureBuilder<dynamic>(
            future: session.api.get('/solicitudes/$requestId'),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snap.hasError)
                return ErrorNotice(mensajeDeError(snap.error!));
              final data = _obj(snap.data);
              final solicitud = _obj(data['solicitud']);
              final estado = _str(
                solicitud['estado'],
                _str(data['estado'], ''),
              );
              // El detalle del caso es plano; `solicitud` se conserva por compatibilidad.
              final ruta = solicitud['rutaDecidida'] ?? data['rutaDecidida'];
              final panel = ContigoPanel(
                color: ContigoColors.crema,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_tr('Estado del expediente')}: ${_tr(coordinatorCaseStateLabel(estado))}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (ruta != null)
                      Text(
                        '${_tr('Destino')}: ${_tr(CoordinatorRules.routeLabel(ruta.toString()))}',
                      ),
                  ],
                ),
              );
              return Column(
                children: [
                  panel,
                  HondurasCaseSection(
                    session: session,
                    requestId: requestId,
                    caseData: data,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          CoordinatorMessagesEntry(
            session: session,
            requestId: requestId,
            caseCode: code,
          ),
          _link(
            'Historia clínica',
            Icons.medical_information_outlined,
            () => _go(
              context,
              CoordinatorClinicalPage(session: session, requestId: requestId),
            ),
          ),
          _link(
            'Documentos y validación',
            Icons.fact_check_outlined,
            () => _go(
              context,
              CoordinatorValidationPage(
                session: session,
                requestId: requestId,
                code: code,
                name: name,
              ),
            ),
          ),
          _link(
            coordinatorAssignmentLinkTitle(),
            Icons.volunteer_activism_outlined,
            () => _go(
              context,
              CoordinatorAssignmentPage(
                session: session,
                requestId: requestId,
                code: code,
                name: name,
              ),
            ),
          ),
          _link(
            'Bitácora de cambios',
            Icons.history_outlined,
            () => _go(
              context,
              CoordinatorAuditPage(session: session, requestId: requestId),
            ),
          ),
          _link(
            'Confirmar destino',
            Icons.alt_route_outlined,
            () => _go(
              context,
              CoordinatorDestinationPage(
                session: session,
                requestId: requestId,
              ),
            ),
          ),
          _link(
            'Paquete y envío',
            Icons.picture_as_pdf_outlined,
            () => _go(
              context,
              CoordinatorPackagePage(session: session, requestId: requestId),
            ),
          ),
        ],
      ),
    ),
  );
}

class CoordinatorClinicalPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const CoordinatorClinicalPage({
    super.key,
    required this.session,
    required this.requestId,
  });
  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Historia clínica',
      child: FutureBuilder<dynamic>(
        future: session.api.get('/solicitudes/$requestId/historia-clinica'),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return ErrorNotice(mensajeDeError(snap.error!));
          final data = _obj(snap.data);
          final patient = _obj(data['paciente']);
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _heading(
                44,
                'Historia clínica',
                'Información registrada de forma confidencial.',
                Icons.medical_services_outlined,
              ),
              Text(
                _str(patient['nombreCompleto']),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ..._items(data['secciones']).map(
                (s) => ExpansionTile(
                  title: Text(_str(s['titulo'], _str(s['codigo']))),
                  subtitle: Text(
                    '${_tr('Estado')}: ${_tr(followupSectionStatus(s['estado']))}',
                  ),
                  children: _obj(s['datos']).entries
                      .map(
                        (e) => ListTile(
                          title: Text(coordinatorMedicalField(e.key)),
                          subtitle: Text(coordinatorMedicalValue(e.value)),
                        ),
                      )
                      .toList(),
                ),
              ),
              const Divider(),
              Text(
                '${_tr('Profesional de salud')}: ${_str(_obj(data['profesional'])['nombre'])}',
              ),
              Text(
                '${_tr('Consentimientos registrados')}: ${_items(data['consentimientos']).length}',
              ),
            ],
          );
        },
      ),
    ),
  );
}

class CoordinatorAuditPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const CoordinatorAuditPage({
    super.key,
    required this.session,
    required this.requestId,
  });
  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Bitácora',
      child: FutureBuilder<dynamic>(
        future: session.api.get('/solicitudes/$requestId/bitacora?limit=50'),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return ErrorNotice(mensajeDeError(snap.error!));
          final events = _items(_obj(snap.data)['datos']);
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _heading(
                44,
                'Bitácora del expediente',
                'Registro de modificaciones realizadas.',
                Icons.history_outlined,
              ),
              if (events.isEmpty)
                const ContigoText('No hay movimientos registrados.'),
              ...events.map(
                (e) => Card(
                  child: ListTile(
                    title: Text(
                      _str(e['descripcion'], _tr('Cambio registrado')),
                    ),
                    subtitle: Text(
                      [
                        if (e['estadoNuevo'] != null)
                          '${e['estadoAnterior'] == null ? _tr('Inicio') : _tr(coordinatorCaseStateLabel(e['estadoAnterior']?.toString()))} → ${_tr(coordinatorCaseStateLabel(e['estadoNuevo']?.toString()))}',
                        if (e['nota'] != null &&
                            e['nota'].toString().isNotEmpty)
                          e['nota'].toString(),
                        _str(_obj(e['autor'])['nombre']),
                        coordinatorDate(e['fecha']),
                      ].where((part) => part.isNotEmpty).join('\n'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class CoordinatorValidationPage extends StatefulWidget {
  final Session session;
  final String requestId, code, name;
  const CoordinatorValidationPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.code,
    required this.name,
  });
  @override
  State<CoordinatorValidationPage> createState() =>
      _CoordinatorValidationPageState();
}

class _CoordinatorValidationPageState extends State<CoordinatorValidationPage> {
  late Future<dynamic> future;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = widget.session.api.get(
      '/solicitudes/${widget.requestId}/validacion',
    );
    if (mounted) setState(() {});
  }

  Future<void> confirm() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const ContigoText('Confirmar expediente'),
        content: const ContigoText(
          'El sistema verificará todos los requisitos. ¿Deseas confirmar esta etapa?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const ContigoText('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const ContigoText('Confirmar'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.session.api.post(
        '/solicitudes/${widget.requestId}/confirmar-completo',
        {},
      );
      if (!mounted) return;
      showMessage(context, 'Etapa confirmada correctamente.');
      reload();
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> validateDocument(String documentId) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const ContigoText('Validar documento'),
        content: const ContigoText(
          'Confirma únicamente si ya revisaste las páginas y el OCR.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const ContigoText('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const ContigoText('Validar'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.session.api.post('/documentos/$documentId/validar', {});
      if (mounted) {
        showMessage(context, 'Documento validado.');
        reload();
      }
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Validación',
      child: FutureBuilder<dynamic>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                ErrorNotice(mensajeDeError(snap.error!)),
                TextButton(
                  onPressed: reload,
                  child: const ContigoText('Reintentar'),
                ),
              ],
            );
          }
          final data = _obj(snap.data);
          final blocks = _items(data['bloques']),
              missing = _items(data['faltantes']);
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _heading(
                45,
                'Validación del expediente',
                'Revisa la información y confirma que el expediente esté completo.',
                Icons.fact_check_outlined,
              ),
              const SizedBox(height: 14),
              CoordinatorCorrectionsSummary(
                key: ObjectKey(snap.data),
                session: widget.session,
                requestId: widget.requestId,
                validation: data,
              ),
              ...blocks.map(
                (b) => Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        leading: Icon(
                          b['estado'] == 'completa' ||
                                  b['estado'] == 'VALIDADO' ||
                                  b['estado'] == 'acepta'
                              ? Icons.check_circle
                              : b['estado'] == 'no_acepta'
                              ? Icons.warning_amber_rounded
                              : Icons.info_outline,
                          color:
                              b['estado'] == 'VALIDADO' ||
                                  b['estado'] == 'acepta'
                              ? ContigoColors.verde
                              : ContigoColors.vino,
                        ),
                        title: Text(
                          b['tipo'] == 'consentimiento'
                              ? coordinatorConsentName(b['codigo']?.toString())
                              : _str(b['titulo'], _str(b['codigo'])),
                        ),
                        subtitle: Text(
                          '${b['tipo'] == 'consentimiento' ? coordinatorConsentState(b['estado']) : _tr(_blockState(b['estado']))}${b['motivo'] == null ? '' : '\n${_tr(followupMissingReason(b['motivo']))}'}',
                        ),
                      ),
                      // Acciones del documento alineadas como las de corrección.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                        child: Wrap(
                          spacing: 4,
                          children: [
                      if (b['tipo'] == 'documento' && b['documentoId'] != null)
                        TextButton.icon(
                          onPressed: () => _go(
                            context,
                            CoordinatorDocumentPreviewPage(
                              session: widget.session,
                              documentId: b['documentoId'].toString(),
                              title: _str(b['titulo'], _tr('Documento')),
                            ),
                          ),
                          icon: const Icon(Icons.visibility_outlined),
                          label: const ContigoText('Ver documento'),
                        ),
                      if (b['acciones'] is List &&
                          (b['acciones'] as List).contains(
                            'validar_documento',
                          ) &&
                          b['documentoId'] != null)
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () => validateDocument(
                                  b['documentoId'].toString(),
                                ),
                          icon: const Icon(Icons.check),
                          label: const ContigoText('Validar documento'),
                        ),
                          ],
                        ),
                      ),
                      CoordinatorCorrectionActions(
                        session: widget.session,
                        requestId: widget.requestId,
                        caseState: data['estado']?.toString(),
                        block: b,
                        enabled: !busy,
                        onDone: reload,
                      ),
                    ],
                  ),
                ),
              ),
              if (missing.isNotEmpty)
                ContigoPanel(
                  color: ContigoColors.amarillo,
                  child: Text(
                    '${_tr('Requisitos pendientes')}: ${missing.length}. '
                    '${_tr('Revisa antes de confirmar.')}',
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy || data['puedeConfirmar'] != true
                    ? null
                    : confirm,
                icon: const Icon(Icons.verified_outlined),
                label: const ContigoText('Confirmar expediente completo'),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class CoordinatorDestinationPage extends StatefulWidget {
  final Session session;
  final String requestId;
  const CoordinatorDestinationPage({
    super.key,
    required this.session,
    required this.requestId,
  });
  @override
  State<CoordinatorDestinationPage> createState() =>
      _CoordinatorDestinationPageState();
}

class _CoordinatorDestinationPageState
    extends State<CoordinatorDestinationPage> {
  final justification = TextEditingController();
  final evaluator = TextEditingController();
  final position = TextEditingController();
  String? route;
  String type = 'medico_evaluador';
  bool busy = false;
  bool saved = false;
  late final Future<dynamic> suggested = _loadSuggestion();
  late final Future<dynamic> existing = widget.session.api.get(
    '/solicitudes/${widget.requestId}/evaluaciones',
  );

  /// Estado de la solicitud: el formulario solo se ofrece en EN_EVALUACION.
  String? caseState;
  late final Future<void> caseLoaded = _loadCase();
  Future<void> _loadCase() async {
    final data = _obj(
      await widget.session.api.get('/solicitudes/${widget.requestId}'),
    );
    final state = _obj(data['solicitud'])['estado'] ?? data['estado'];
    if (mounted) setState(() => caseState = state?.toString());
  }

  Future<dynamic> _loadSuggestion() async {
    final response = await widget.session.api.get(
      '/solicitudes/${widget.requestId}/ruta-sugerida',
    );
    final value = _obj(response)['rutaSugerida'] ?? _obj(response)['ruta'];
    if (mounted &&
        route == null &&
        const ['MEXICO', 'INTERNACIONAL', 'HONDURAS'].contains(value)) {
      setState(() => route = value.toString());
    }
    return response;
  }

  @override
  void dispose() {
    justification.dispose();
    evaluator.dispose();
    position.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (route == null) {
      showMessage(context, 'Selecciona un destino.');
      return;
    }
    if (justification.text.trim().length < 30 ||
        evaluator.text.trim().length < 3 ||
        position.text.trim().length < 2) {
      showMessage(
        context,
        'Completa la justificación (mínimo 30 caracteres), nombre y cargo del evaluador.',
      );
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const ContigoText('Confirmar decisión de ruta'),
        content: Text(
          '${_tr('Ruta a registrar')}: ${_tr(CoordinatorRules.routeLabel(route))}. '
          '${_tr('Esta es una decisión del equipo autorizado.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const ContigoText('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const ContigoText('Registrar'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted || saved) return;
    setState(() => busy = true);
    try {
      final date = _isoDay(DateTime.now());
      await widget.session.api
          .post('/solicitudes/${widget.requestId}/evaluaciones', {
            'rutaDecidida': route,
            'justificacion': justification.text.trim(),
            'evaluadorNombre': evaluator.text.trim(),
            'evaluadorCargo': position.text.trim(),
            'tipoDictamen': type,
            'fechaDictamen': date,
          });
      if (mounted) {
        setState(() => saved = true);
        showMessage(context, 'Decisión de ruta registrada.');
      }
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Destino',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            46,
            'Confirmación del destino',
            'Revisa la sugerencia y registra una decisión autorizada.',
            Icons.alt_route_outlined,
          ),
          const SizedBox(height: 12),
          FutureBuilder<dynamic>(
            future: suggested,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snap.hasError)
                return ErrorNotice(mensajeDeError(snap.error!));
              final obj = _obj(snap.data);
              final reasons = _items(obj['motivos']);
              return ContigoPanel(
                color: ContigoColors.azul,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_tr('Sugerencia del sistema')}: ${_tr(CoordinatorRules.routeLabel((obj['rutaSugerida'] ?? obj['ruta'])?.toString()))}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _tr(
                        'La sugerencia no constituye una decisión médica ni autorización de atención.',
                      ),
                    ),
                    ...reasons.map(
                      (reason) => Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          // Solo el texto del motivo: `nombre` es el código
                          // interno de la regla.
                          _str(reason['motivo'], _str(reason['nombre'])),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          FutureBuilder<dynamic>(
            future: existing,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (snap.hasError)
                return ErrorNotice(mensajeDeError(snap.error!));
              final records = _items(snap.data);
              if (records.isEmpty) return const SizedBox.shrink();
              final decision = records.first;
              return ContigoPanel(
                color: ContigoColors.verdeClaro,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr('Decisión registrada'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _tr(
                        CoordinatorRules.routeLabel(
                          decision['rutaDecidida']?.toString(),
                        ),
                      ),
                    ),
                    Text(_str(decision['justificacion'], '')),
                    Text(
                      '${_str(decision['evaluadorNombre'])} · ${_str(decision['evaluadorCargo'])}',
                    ),
                    Text(coordinatorDay(decision['fechaDictamen'])),
                  ],
                ),
              );
            },
          ),
          FutureBuilder<void>(
            future: caseLoaded,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (snap.hasError)
                return ErrorNotice(mensajeDeError(snap.error!));
              if (saved || CoordinatorRules.canDecideRoute(caseState))
                return _decisionForm();
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: ContigoPanel(
                  color: ContigoColors.amarillo,
                  child: Text(
                    '${_tr('Estado del expediente')}: ${_tr(coordinatorCaseStateLabel(caseState ?? ''))}. '
                    '${_tr(coordinatorDestinationBlockedReason(caseState))}',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );

  Widget _decisionForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
          DropdownButtonFormField<String>(
            key: ValueKey(route),
            initialValue: route,
            decoration: fieldDecoration('Destino decidido'),
            items: const [
              DropdownMenuItem(
                value: 'MEXICO',
                child: ContigoText('Hospital Shriners México'),
              ),
              DropdownMenuItem(
                value: 'INTERNACIONAL',
                child: ContigoText('Programa internacional'),
              ),
              DropdownMenuItem(
                value: 'HONDURAS',
                child: ContigoText('Atención en Honduras'),
              ),
            ],
            onChanged: (v) => setState(() => route = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: evaluator,
            decoration: fieldDecoration('Nombre del evaluador'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: position,
            decoration: fieldDecoration('Cargo del evaluador'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: type,
            decoration: fieldDecoration('Tipo de dictamen'),
            items: const [
              DropdownMenuItem(
                value: 'medico_evaluador',
                child: ContigoText('Médico evaluador'),
              ),
              DropdownMenuItem(
                value: 'comite_medico',
                child: ContigoText('Comité médico'),
              ),
            ],
            onChanged: (v) => setState(() => type = v ?? type),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: justification,
            maxLines: 5,
            decoration: fieldDecoration(
              'Justificación del dictamen (mín. 30 caracteres)',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: busy || saved ? null : save,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              saved ? _tr('Destino confirmado') : _tr('Confirmar destino'),
            ),
          ),
          if (saved && route == 'HONDURAS')
            HondurasDecisionNextStep(
              session: widget.session,
              requestId: widget.requestId,
            ),
    ],
  );
}

class CoordinatorPackagePage extends StatefulWidget {
  final Session session;
  final String requestId;
  const CoordinatorPackagePage({
    super.key,
    required this.session,
    required this.requestId,
  });
  @override
  State<CoordinatorPackagePage> createState() => _CoordinatorPackagePageState();
}

class _CoordinatorPackagePageState extends State<CoordinatorPackagePage> {
  List<Map<String, dynamic>> packages = [];
  bool busy = false, loading = true;
  String? error;

  /// Estado y etapa de la solicitud: deciden qué acciones se ofrecen.
  String? caseState, caseStage;
  Map<String, dynamic> get current => packages.isEmpty ? {} : packages.first;
  String? get packageId => current['id']?.toString();
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (!mounted) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final results = await Future.wait([
        widget.session.api.get('/solicitudes/${widget.requestId}/paquetes'),
        widget.session.api.get('/solicitudes/${widget.requestId}'),
      ]);
      final detail = _obj(results[1]);
      final request = _obj(detail['solicitud']);
      if (mounted) {
        setState(() {
          packages = _items(results[0]);
          caseState = (request['estado'] ?? detail['estado'])?.toString();
          caseStage = (request['etapa'] ?? detail['etapa'])?.toString();
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<bool> generate(String kind) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await widget.session.api.post(
        '/solicitudes/${widget.requestId}/paquetes',
        {'tipo': kind},
      );
      await refresh();
      return true;
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Paquete PDF',
      child: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            _heading(
              47,
              'Vista previa del PDF',
              'Revisa el paquete antes de compartir.',
              Icons.picture_as_pdf_outlined,
            ),
            const SizedBox(height: 14),
            const ContigoPanel(
              color: ContigoColors.amarillo,
              child: ContigoText(
                'La revisión del PDF es obligatoria antes del envío. CONTIGO genera el archivo y lo comparte mediante enlaces temporales.',
              ),
            ),
            if (loading) const LinearProgressIndicator(),
            if (error != null) ...[
              ErrorNotice(error!),
              TextButton(
                onPressed: refresh,
                child: const ContigoText('Reintentar'),
              ),
            ],
            if (!loading && caseState != null)
              ContigoPanel(
                color: ContigoColors.crema,
                child: Text(
                  '${_tr('Estado del expediente')}: ${_tr(coordinatorCaseStateLabel(caseState))}',
                ),
              ),
            // En ENVIADA y estados posteriores el paquete ya no se regenera.
            if (CoordinatorRules.canGeneratePackage(caseState, caseStage))
              _link(
                'Generar paquete PDF',
                Icons.document_scanner_outlined,
                () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CoordinatorGeneratePage(onGenerate: generate),
                    ),
                  );
                  if (mounted) await refresh();
                },
              ),
            if (!loading && packages.isEmpty && error == null)
              const ContigoText('Todavía no hay paquetes para este caso.'),
            if (packageId != null) ...[
              Text(
                '${_tr('Tipo')}: ${_tr(current['tipo'] == 'final' ? 'Final' : 'Borrador')}',
              ),
              Text(
                '${_tr('Estado')}: ${_tr(CoordinatorRules.packageStateLabel(current['estado']?.toString()))}',
              ),
              Text('${_tr('Progreso')}: ${_str(current['progreso'], '0')} %'),
              if (current['estado'] == 'fallido')
                ErrorNotice(
                  _tr(
                    'Falló la generación del PDF. Actualiza para intentar de nuevo.',
                  ),
                ),
              OutlinedButton.icon(
                onPressed: busy ? null : refresh,
                icon: const Icon(Icons.sync),
                label: const ContigoText('Actualizar progreso'),
              ),
              if (current['estado'] == 'listo')
                _link(
                  'Revisar y confirmar el PDF',
                  Icons.visibility_outlined,
                  () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CoordinatorPackageReviewPage(
                          session: widget.session,
                          packageId: packageId!,
                          package: current,
                        ),
                      ),
                    );
                    if (mounted) await refresh();
                  },
                ),
              if (caseState == 'COMPLETA' &&
                  packages.any(CoordinatorRules.canRegisterShipment))
                _link('Registrar envío', Icons.send_outlined, () {
                  final eligible = packages.firstWhere(
                    CoordinatorRules.canRegisterShipment,
                  );
                  _go(
                    context,
                    CoordinatorSendPage(
                      session: widget.session,
                      requestId: widget.requestId,
                      packageId: eligible['id'].toString(),
                      destination: _str(eligible['paquete'], ''),
                    ),
                  );
                }),
            ],
            if (packages.length > 1) ...[
              const SizedBox(height: 14),
              Text(
                _tr('Historial de paquetes'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ...packages
                  .skip(1)
                  .map(
                    (item) => Card(
                      child: ListTile(
                        title: Text(
                          '${_tr(item['tipo'] == 'final' ? 'Final' : 'Borrador')} · ${_tr(CoordinatorRules.packageStateLabel(item['estado']?.toString()))}',
                        ),
                        subtitle: Text(coordinatorDate(item['creadoEn'])),
                        onTap: item['estado'] == 'listo'
                            ? () => _go(
                                context,
                                CoordinatorPackageReviewPage(
                                  session: widget.session,
                                  packageId: item['id'].toString(),
                                  package: item,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
            ],
            // Envíos y respuestas a la vista sin cambiar de pantalla (A10).
            if (caseState != null &&
                !CoordinatorRules.canGeneratePackage(caseState, caseStage))
              _link(
                'Envíos registrados',
                Icons.local_shipping_outlined,
                () => _go(
                  context,
                  CoordinatorShipmentsPage(
                    session: widget.session,
                    requestId: widget.requestId,
                  ),
                ),
              ),
            _link(
              CoordinatorRules.canRegisterResponse(caseState)
                  ? 'Registrar respuesta'
                  : 'Respuestas de Shriners',
              Icons.mark_email_read_outlined,
              () => _go(
                context,
                CoordinatorResponsePage(
                  session: widget.session,
                  requestId: widget.requestId,
                  canRegister: CoordinatorRules.canRegisterResponse(caseState),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class CoordinatorGeneratePage extends StatefulWidget {
  final Future<bool> Function(String) onGenerate;
  const CoordinatorGeneratePage({super.key, required this.onGenerate});
  @override
  State<CoordinatorGeneratePage> createState() =>
      _CoordinatorGeneratePageState();
}

class _CoordinatorGeneratePageState extends State<CoordinatorGeneratePage> {
  bool busy = false;
  Future<void> generate(String type) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final ok = await widget.onGenerate(type);
      if (ok && mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Generar PDF',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            48,
            'Generar paquete PDF',
            'Prepara los formularios y anexos del caso.',
            Icons.picture_as_pdf,
          ),
          const SizedBox(height: 16),
          const ContigoPanel(
            color: ContigoColors.azul,
            child: ContigoText(
              'Borrador: permite revisar. Final: únicamente cuando el expediente esté COMPLETA y sin faltantes.',
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : () => generate('borrador'),
            child: const ContigoText('Generar borrador'),
          ),
          OutlinedButton(
            onPressed: busy ? null : () => generate('final'),
            child: const ContigoText('Generar paquete final'),
          ),
        ],
      ),
    ),
  );
}

class CoordinatorPackageReviewPage extends StatefulWidget {
  final Session session;
  final String packageId;
  final Map<String, dynamic> package;
  const CoordinatorPackageReviewPage({
    super.key,
    required this.session,
    required this.packageId,
    required this.package,
  });

  @override
  State<CoordinatorPackageReviewPage> createState() =>
      _CoordinatorPackageReviewPageState();
}

class _CoordinatorPackageReviewPageState
    extends State<CoordinatorPackageReviewPage> {
  int page = 1;
  bool busy = false;
  final Set<int> viewedPages = {};
  String? error;
  String? fullPdfUrl;

  int get pageCount =>
      int.tryParse(widget.package['numeroPaginas']?.toString() ?? '') ?? 0;

  Future<void> _openPage() async {
    if (busy || pageCount == 0) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = _obj(
        await widget.session.api.get(
          '/paquetes/${widget.packageId}/paginas/$page',
        ),
      );
      final address = result['url']?.toString() ?? '';
      if (address.isEmpty ||
          !await launchUrl(
            Uri.parse(address),
            mode: LaunchMode.externalApplication,
          )) {
        throw StateError('No se pudo abrir la página del PDF.');
      }
      if (mounted) setState(() => viewedPages.add(page));
    } catch (e) {
      if (mounted) setState(() => error = _errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _confirmReview() async {
    if (busy ||
        widget.package['tipo'] != 'final' ||
        widget.package['estado'] != 'listo' ||
        pageCount == 0 ||
        viewedPages.length != pageCount) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = _obj(
        await widget.session.api.post('/paquetes/${widget.packageId}/enlace', {
          'confirmoRevision': true,
        }),
      );
      final address = result['url']?.toString() ?? '';
      if (address.isEmpty) {
        throw StateError('El servidor no devolvió el enlace del PDF.');
      }
      if (mounted) setState(() => fullPdfUrl = address);
      if (!await launchUrl(
        Uri.parse(address),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError(
          'La revisión quedó registrada, pero no se pudo abrir el PDF.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = _errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Revisión PDF',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            47,
            'Vista previa del PDF',
            'Revisa anexos y advertencias antes de confirmar.',
            Icons.preview_outlined,
          ),
          const SizedBox(height: 12),
          Text(
            '${_tr('Páginas')}: ${pageCount == 0 ? _tr('No disponible') : pageCount}',
          ),
          ..._items(widget.package['avisos']).map(
            (a) => ListTile(
              leading: const Icon(Icons.warning_amber, color: Colors.orange),
              title: Text(_str(a['tipo'])),
              subtitle: Text(_str(a['documento'], '')),
            ),
          ),
          if (pageCount > 0) ...[
            const SizedBox(height: 12),
            ContigoPanel(
              color: ContigoColors.rosa,
              child: Column(
                children: [
                  const Icon(
                    Icons.picture_as_pdf_outlined,
                    size: 62,
                    color: ContigoColors.vino,
                  ),
                  Text(
                    '${_tr('Página')} $page ${_tr('de')} $pageCount · '
                    '${_tr('Revisadas')}: ${viewedPages.length}',
                  ),
                  const ContigoText(
                    'Abre cada página para revisar el contenido original del PDF.',
                  ),
                ],
              ),
            ),
            LinearProgressIndicator(value: viewedPages.length / pageCount),
            Row(
              children: [
                IconButton(
                  tooltip: _tr('Página anterior'),
                  onPressed: busy || page <= 1
                      ? null
                      : () => setState(() => page--),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _openPage,
                    icon: const Icon(Icons.open_in_new),
                    label: Text(
                      busy ? _tr('Abriendo…') : '${_tr('Abrir página')} $page',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _tr('Página siguiente'),
                  onPressed: busy || page >= pageCount
                      ? null
                      : () => setState(() => page++),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
          if (error != null) ErrorNotice(error!),
          const SizedBox(height: 12),
          if (widget.package['tipo'] != 'final')
            const ContigoPanel(
              color: ContigoColors.amarillo,
              child: ContigoText(
                'El paquete borrador se puede revisar, pero debes generar el paquete final para compartirlo.',
              ),
            ),
          if (widget.package['tipo'] == 'final' &&
              widget.package['estado'] == 'listo')
            FilledButton.icon(
              onPressed:
                  busy || pageCount == 0 || viewedPages.length != pageCount
                  ? null
                  : _confirmReview,
              icon: const Icon(Icons.verified_outlined),
              label: const ContigoText(
                'Confirmar revisión y abrir PDF completo',
              ),
            ),
          if (fullPdfUrl != null)
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      if (!await launchUrl(
                            Uri.parse(fullPdfUrl!),
                            mode: LaunchMode.externalApplication,
                          ) &&
                          context.mounted) {
                        showMessage(
                          context,
                          'No se pudo abrir el PDF completo.',
                        );
                      }
                    },
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const ContigoText('Abrir PDF completo'),
            ),
        ],
      ),
    ),
  );
}

class CoordinatorSendPage extends StatefulWidget {
  final Session session;
  final String requestId, packageId, destination;
  const CoordinatorSendPage({
    super.key,
    required this.session,
    required this.requestId,
    required this.packageId,
    required this.destination,
  });
  @override
  State<CoordinatorSendPage> createState() => _CoordinatorSendPageState();
}

class _CoordinatorSendPageState extends State<CoordinatorSendPage> {
  String method = 'correo';
  DateTime selectedDate = DateTime.now();
  bool sent = false;
  final guide = TextEditingController(), notes = TextEditingController();
  bool busy = false;
  late final Future<dynamic> history = widget.session.api.get(
    '/solicitudes/${widget.requestId}/envios',
  );
  @override
  void dispose() {
    guide.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const ContigoText('Registrar envío'),
        content: const ContigoText(
          'Esto registra un envío realizado fuera de la aplicación. ¿Confirmas que el envío ya se efectuó?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const ContigoText('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const ContigoText('Confirmar'),
          ),
        ],
      ),
    );
    if (agreed != true || !mounted) return;
    if (sent) return;
    setState(() => busy = true);
    try {
      final date = _isoDay(selectedDate);
      await widget.session.api.post('/solicitudes/${widget.requestId}/envios', {
        'paqueteId': widget.packageId,
        'destino': widget.destination,
        'fecha': date,
        'metodo': method,
        if (guide.text.trim().isNotEmpty) 'guia': guide.text.trim(),
        if (notes.text.trim().isNotEmpty) 'observaciones': notes.text.trim(),
      });
      if (mounted) {
        setState(() => sent = true);
        showMessage(context, 'Envío registrado.');
      }
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Registrar envío',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            49,
            'Registrar envío',
            'Registra el envío externo a Shriners.',
            Icons.send_outlined,
          ),
          FutureBuilder<dynamic>(
            future: history,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (snap.hasError)
                return ErrorNotice(mensajeDeError(snap.error!));
              final existing = _items(snap.data);
              if (existing.isEmpty)
                return Text(_tr('No hay envíos registrados.'));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tr('Envíos registrados'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  ...existing.map(
                    (record) => ListTile(
                      title: Text(
                        _tr(
                          CoordinatorRules.routeLabel(
                            record['destino']?.toString(),
                          ),
                        ),
                      ),
                      subtitle: Text(
                        [
                          '${coordinatorDay(record['fecha'])} · ${coordinatorShipmentMethod(record['metodo']?.toString())}',
                          if (_str(record['guia'], '').isNotEmpty)
                            '${_tr('N.º de guía')}: ${record['guia']}',
                          if (_str(record['observaciones'], '').isNotEmpty)
                            _str(record['observaciones']),
                        ].join('\n'),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const ContigoPanel(
            color: ContigoColors.amarillo,
            child: ContigoText(
              'CONTIGO no envía automáticamente documentos a Shriners. Esta pantalla registra un envío que ya ocurrió.',
            ),
          ),
          const SizedBox(height: 12),
          ContigoPanel(
            color: ContigoColors.rosa,
            child: Text(
              '${_tr('Destino confirmado del paquete')}: ${_tr(CoordinatorRules.routeLabel(widget.destination))}',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(
              '${_tr('Fecha del envío')}: ${coordinatorPickedDay(selectedDate)}',
            ),
            onPressed: busy || sent
                ? null
                : () async {
                    final chosen = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (chosen != null && mounted) {
                      setState(() => selectedDate = chosen);
                    }
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: fieldDecoration('Método de envío'),
            items: const [
              DropdownMenuItem(value: 'correo', child: ContigoText('Correo')),
              DropdownMenuItem(
                value: 'mensajeria',
                child: ContigoText('Mensajería'),
              ),
              DropdownMenuItem(value: 'portal', child: ContigoText('Portal')),
              DropdownMenuItem(
                value: 'entrega_personal',
                child: ContigoText('Entrega personal'),
              ),
              DropdownMenuItem(value: 'otro', child: ContigoText('Otro')),
            ],
            onChanged: (v) => setState(() => method = v ?? method),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: guide,
            decoration: fieldDecoration('N.º de guía (opcional)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            maxLines: 3,
            decoration: fieldDecoration('Observaciones (opcional)'),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: busy || sent ? null : send,
            child: Text(
              sent ? _tr('Envío registrado') : _tr('Registrar envío'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Envíos registrados del caso, de solo lectura (A10).
class CoordinatorShipmentsPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const CoordinatorShipmentsPage({
    super.key,
    required this.session,
    required this.requestId,
  });
  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Envíos registrados',
      child: FutureBuilder<dynamic>(
        future: session.api.get('/solicitudes/$requestId/envios'),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done)
            return const Center(child: CircularProgressIndicator());
          if (snap.hasError)
            return Center(child: ErrorNotice(mensajeDeError(snap.error!)));
          final records = _items(snap.data);
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (records.isEmpty) Text(_tr('No hay envíos registrados.')),
              ...records.map(
                (record) => Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.local_shipping_outlined,
                      color: ContigoColors.vino,
                    ),
                    title: Text(
                      _tr(
                        CoordinatorRules.routeLabel(
                          record['destino']?.toString(),
                        ),
                      ),
                    ),
                    subtitle: Text(
                      [
                        '${coordinatorDay(record['fecha'])} · ${coordinatorShipmentMethod(record['metodo']?.toString())}',
                        if (_str(record['guia'], '').isNotEmpty)
                          '${_tr('N.º de guía')}: ${record['guia']}',
                        if (_str(record['observaciones'], '').isNotEmpty)
                          _str(record['observaciones']),
                      ].join('\n'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class CoordinatorResponsePage extends StatefulWidget {
  final Session session;
  final String requestId;

  /// Solo en ENVIADA se puede registrar una respuesta; si no, es de consulta.
  final bool canRegister;
  const CoordinatorResponsePage({
    super.key,
    required this.session,
    required this.requestId,
    this.canRegister = true,
  });
  @override
  State<CoordinatorResponsePage> createState() =>
      _CoordinatorResponsePageState();
}

class _CoordinatorResponsePageState extends State<CoordinatorResponsePage> {
  /// Sin valor inicial: el resultado se elige siempre de forma explícita.
  String? result;
  bool busy = false;
  bool saved = false;
  DateTime selectedDate = DateTime.now();
  late final Future<dynamic> history = widget.session.api.get(
    '/solicitudes/${widget.requestId}/respuestas',
  );
  final notes = TextEditingController();
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (result == null) {
      showMessage(context, 'Selecciona el resultado de la respuesta.');
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const ContigoText('Confirmar respuesta'),
        content: Text(
          '${_tr('Resultado')}: ${coordinatorResponseResult(result)}. '
          '${_tr('Verifica que exista una respuesta oficial antes de registrarla.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const ContigoText('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const ContigoText('Registrar'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted || saved) return;
    setState(() => busy = true);
    try {
      final date = _isoDay(selectedDate);
      await widget.session.api.post(
        '/solicitudes/${widget.requestId}/respuestas',
        {
          'fecha': date,
          'resultado': result,
          if (notes.text.trim().isNotEmpty) 'observaciones': notes.text.trim(),
        },
      );
      if (mounted) {
        setState(() => saved = true);
        showMessage(context, 'Respuesta registrada.');
      }
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _localized(
    () => ContigoScaffold(
      title: 'Respuesta',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _heading(
            50,
            'Registrar respuesta',
            'Registra la respuesta comunicada por Shriners.',
            Icons.mark_email_read_outlined,
          ),
          FutureBuilder<dynamic>(
            future: history,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (snap.hasError)
                return ErrorNotice(mensajeDeError(snap.error!));
              final existing = _items(snap.data);
              if (existing.isEmpty)
                return Text(_tr('No hay respuestas registradas.'));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tr('Respuestas registradas'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  ...existing.map(
                    (entry) => ListTile(
                      title: Text(
                        coordinatorResponseResult(
                          entry['resultado']?.toString(),
                        ),
                      ),
                      subtitle: Text(
                        [
                          coordinatorDay(entry['fecha']),
                          if (_str(entry['observaciones'], '').isNotEmpty)
                            _str(entry['observaciones']),
                        ].join(' · '),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          if (!widget.canRegister)
            const ContigoPanel(
              color: ContigoColors.azul,
              child: ContigoText(
                'La respuesta de Shriners se registra cuando la solicitud está enviada.',
              ),
            )
          else ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(
              '${_tr('Fecha de respuesta')}: ${coordinatorPickedDay(selectedDate)}',
            ),
            onPressed: busy || saved
                ? null
                : () async {
                    final chosen = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (chosen != null && mounted) {
                      setState(() => selectedDate = chosen);
                    }
                  },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: result,
            hint: const ContigoText('Selecciona un resultado'),
            decoration: fieldDecoration('Resultado'),
            items: const [
              DropdownMenuItem(
                value: 'informacion_adicional',
                child: ContigoText('Requiere más información'),
              ),
              DropdownMenuItem(
                value: 'aceptada',
                child: ContigoText('Aceptada'),
              ),
              DropdownMenuItem(
                value: 'denegada',
                child: ContigoText('Denegada'),
              ),
            ],
            onChanged: (v) => setState(() => result = v),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: notes,
            maxLines: 4,
            decoration: fieldDecoration('Observaciones'),
          ),
          const SizedBox(height: 14),
          const ContigoPanel(
            color: ContigoColors.azul,
            child: ContigoText(
              'Registrar una respuesta no equivale a prometer atención. Solo registra lo que fue comunicado oficialmente.',
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: busy || saved || result == null ? null : save,
            child: Text(
              saved ? _tr('Respuesta registrada') : _tr('Guardar respuesta'),
            ),
          ),
          ],
        ],
      ),
    ),
  );
}
