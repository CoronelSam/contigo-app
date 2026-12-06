import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'coordinator_assignment_page.dart';
import 'coordinator_corrections.dart';
import 'coordinator_rules.dart';
import 'coordinator_package_store.dart';
import 'coordinator_honduras_page.dart';

Map<String, dynamic> _obj(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> _items(dynamic value) => value is List
    ? value.whereType<Map>().map(_obj).toList()
    : <Map<String, dynamic>>[];
String _isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _str(dynamic value, [String fallback = 'No disponible']) =>
    value == null || value.toString().trim().isEmpty
        ? fallback
        : value.toString();

void _go(BuildContext context, Widget page) {
  Navigator.push<void>(context, MaterialPageRoute(builder: (_) => page));
}

Widget _heading(int number, String title, String subtitle, IconData icon) =>
    FamilyStepHeader(
        screen: number, title: title, subtitle: subtitle, icon: icon);

Widget _link(String title, IconData icon, VoidCallback onTap,
        {String? subtitle}) =>
    Card(
        child: ListTile(
      leading: Icon(icon, color: ContigoColors.vino),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ));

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
  Widget build(BuildContext context) => ContigoScaffold(
        title: 'Coordinador',
        actions: [
          IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: widget.session.signOut,
              icon: const Icon(Icons.logout_rounded))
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
                            Icons.dashboard_outlined),
                        const SizedBox(height: 14),
                        if (snap.connectionState != ConnectionState.done)
                          const LinearProgressIndicator(),
                        if (snap.hasError) ...[
                          ErrorNotice(snap.error.toString()),
                          TextButton(
                              onPressed: _load,
                              child: const Text('Reintentar')),
                        ],
                        GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.45,
                            children: [
                              _stat('En revisión', counts['EN_REVISION'],
                                  ContigoColors.rosa),
                              _stat('Completos', counts['COMPLETA'],
                                  ContigoColors.verde),
                              _stat('Enviados', counts['ENVIADA'],
                                  ContigoColors.azul),
                              _stat(
                                  'Información adicional',
                                  counts['INFO_ADICIONAL'],
                                  ContigoColors.amarillo),
                            ]),
                        const SizedBox(height: 12),
                        _link(
                            'Tablero de solicitudes',
                            Icons.folder_open_outlined,
                            () => _go(context,
                                CoordinatorCasesPage(session: widget.session))),
                        _link(
                            'Actividad reciente',
                            Icons.history_rounded,
                            () => _go(
                                context,
                                CoordinatorActivityPage(
                                    session: widget.session))),
                        const SizedBox(height: 12),
                        Text('Actividad reciente',
                            style: Theme.of(context).textTheme.titleMedium),
                        ..._items(data['actividad']).take(5).map((a) =>
                            ListTile(
                                leading: const Icon(Icons.notifications_none,
                                    color: ContigoColors.vino),
                                title: Text(
                                    _str(a['descripcion'], _str(a['accion']))),
                                subtitle: Text(_str(a['codigoCaso'],
                                    'Actividad del sistema')))),
                        if (snap.connectionState == ConnectionState.done &&
                            !snap.hasError &&
                            _items(data['actividad']).isEmpty)
                          const Text('No hay actividad reciente registrada.'),
                      ]));
            }),
      );
  Widget _stat(String title, dynamic count, Color color) => ContigoPanel(
      color: color,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(_str(count, '—'),
            style: const TextStyle(
                fontSize: 26,
                color: ContigoColors.vinoOscuro,
                fontWeight: FontWeight.bold)),
      ]));
}

class CoordinatorCasesPage extends StatefulWidget {
  final Session session;
  const CoordinatorCasesPage({super.key, required this.session});
  @override
  State<CoordinatorCasesPage> createState() => _CoordinatorCasesPageState();
}

class _CoordinatorCasesPageState extends State<CoordinatorCasesPage> {
  final search = TextEditingController();
  String state = '';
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
        page: page, query: search.text, state: state, destination: destination);
    future = widget.session.api
        .get('/solicitudes?${Uri(queryParameters: params).query}');
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Solicitudes',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(43, 'Tablero de solicitudes', 'Busca y filtra los casos.',
            Icons.manage_search_outlined),
        const SizedBox(height: 14),
        TextField(
            controller: search,
            decoration:
                fieldDecoration('Nombre del niño o código', icon: Icons.search),
            onSubmitted: (_) => _load(resetPage: true)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            value: state,
            decoration: fieldDecoration('Estado'),
            items: const [
              DropdownMenuItem(value: '', child: Text('Todos')),
              DropdownMenuItem(
                  value: 'EN_REVISION', child: Text('En revisión')),
              DropdownMenuItem(
                  value: 'INFO_ADICIONAL',
                  child: Text('Información adicional')),
              DropdownMenuItem(value: 'COMPLETA', child: Text('Completo')),
              DropdownMenuItem(value: 'ENVIADA', child: Text('Enviado')),
              DropdownMenuItem(
                  value: 'EN_EVALUACION', child: Text('En evaluación')),
            ],
            onChanged: (v) {
              state = v ?? '';
              _load(resetPage: true);
            }),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            initialValue: destination,
            decoration: fieldDecoration('Destino'),
            items: const [
              DropdownMenuItem(value: '', child: Text('Todos')),
              DropdownMenuItem(
                  value: 'MEXICO', child: Text('Hospital Shriners México')),
              DropdownMenuItem(
                  value: 'INTERNACIONAL',
                  child: Text('Programa internacional')),
              DropdownMenuItem(value: 'HONDURAS', child: Text('Honduras')),
              DropdownMenuItem(
                  value: 'sin_decidir', child: Text('Sin decidir')),
            ],
            onChanged: (v) {
              destination = v ?? '';
              _load(resetPage: true);
            }),
        const SizedBox(height: 10),
        OutlinedButton.icon(
            onPressed: () => _load(resetPage: true),
            icon: const Icon(Icons.refresh),
            label: const Text('Buscar / actualizar')),
        FutureBuilder<dynamic>(
            future: future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (snap.hasError) return ErrorNotice(snap.error.toString());
              final cases = _items(_obj(snap.data)['datos']);
              if (cases.isEmpty) {
                return Column(children: [
                  const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('No se encontraron casos.')),
                  if (page > 1)
                    TextButton.icon(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        page--;
                        _load();
                      },
                      label: const Text('Página anterior'),
                    ),
                ]);
              }
              return Column(children: [
                ...cases.map((c) {
                  final patient = _obj(c['paciente']);
                  final id = _str(c['id'], '');
                  return _link(
                      _str(patient['nombreCompleto'], 'Paciente'),
                      Icons.child_care_outlined,
                      () => _go(
                          context,
                          CoordinatorCasePage(
                              session: widget.session,
                              requestId: id,
                              code: _str(c['codigo'], ''),
                              name:
                                  _str(patient['nombreCompleto'], 'Paciente'))),
                      subtitle:
                          '${_str(c['codigo'], '')} · ${_str(c['estado'])}\n'
                          'En estado: ${_str(c['diasEnEstado'], '0')} días');
                }),
                const SizedBox(height: 10),
                Builder(builder: (context) {
                  final total = int.tryParse(
                          _obj(_obj(snap.data)['paginacion'])['total']
                                  ?.toString() ??
                              '') ??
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
                            child: const Text('Anterior')),
                        Text('Página $page · $total casos'),
                        OutlinedButton(
                            onPressed: CoordinatorRules.hasMore(page, total)
                                ? () {
                                    page++;
                                    _load();
                                  }
                                : null,
                            child: const Text('Siguiente')),
                      ]);
                }),
              ]);
            }),
      ]));
}

class CoordinatorActivityPage extends StatelessWidget {
  final Session session;
  const CoordinatorActivityPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Actividad',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/actividad?limit=50'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return ErrorNotice(snap.error.toString());
            final entries = _items(_obj(snap.data)['datos']);
            return ListView(padding: const EdgeInsets.all(18), children: [
              _heading(42, 'Actividad reciente',
                  'Movimientos registrados en el sistema.', Icons.history),
              if (entries.isEmpty) const Text('No hay actividad.'),
              ...entries.map((e) => Card(
                  child: ListTile(
                      title: Text(_str(e['descripcion'], _str(e['accion']))),
                      subtitle: Text(
                          '${_str(e['codigoCaso'], '')} · ${_str(e['fecha'])}')))),
            ]);
          }));
}

class CoordinatorCasePage extends StatelessWidget {
  final Session session;
  final String requestId, code, name;
  const CoordinatorCasePage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.code,
      required this.name});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Expediente',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(
            44,
            'Expediente del niño',
            'Consulta los datos y revisiones del caso.',
            Icons.assignment_ind_outlined),
        const SizedBox(height: 12),
        ContigoPanel(
            color: ContigoColors.rosa,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 17)),
              Text('Caso $code')
            ])),
        FutureBuilder<dynamic>(
          future: session.api.get('/solicitudes/$requestId'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snap.hasError) return ErrorNotice(snap.error.toString());
            final data = _obj(snap.data);
            final solicitud = _obj(data['solicitud']);
            final estado = _str(solicitud['estado'], _str(data['estado'], ''));
            // El detalle del caso es plano; `solicitud` se conserva por compatibilidad.
            final ruta = solicitud['rutaDecidida'] ?? data['rutaDecidida'];
            final panel = ContigoPanel(
              color: ContigoColors.crema,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estado del expediente: $estado',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (ruta != null) Text('Destino: ${_str(ruta)}'),
                  ]),
            );
            return Column(children: [
              panel,
              HondurasCaseSection(
                  session: session, requestId: requestId, caseData: data),
            ]);
          },
        ),
        const SizedBox(height: 12),
        _link(
            'Historia clínica',
            Icons.medical_information_outlined,
            () => _go(
                context,
                CoordinatorClinicalPage(
                    session: session, requestId: requestId))),
        _link(
            'Documentos y validación',
            Icons.fact_check_outlined,
            () => _go(
                context,
                CoordinatorValidationPage(
                    session: session,
                    requestId: requestId,
                    code: code,
                    name: name))),
        _link(
            coordinatorAssignmentLinkTitle(),
            Icons.volunteer_activism_outlined,
            () => _go(
                context,
                CoordinatorAssignmentPage(
                    session: session,
                    requestId: requestId,
                    code: code,
                    name: name))),
        _link(
            'Bitácora de cambios',
            Icons.history_outlined,
            () => _go(context,
                CoordinatorAuditPage(session: session, requestId: requestId))),
        _link(
            'Confirmar destino',
            Icons.alt_route_outlined,
            () => _go(
                context,
                CoordinatorDestinationPage(
                    session: session, requestId: requestId))),
        _link(
            'Paquete y envío',
            Icons.picture_as_pdf_outlined,
            () => _go(
                context,
                CoordinatorPackagePage(
                    session: session, requestId: requestId))),
      ]));
}

class CoordinatorClinicalPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const CoordinatorClinicalPage(
      {super.key, required this.session, required this.requestId});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Historia clínica',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/solicitudes/$requestId/historia-clinica'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return ErrorNotice(snap.error.toString());
            final data = _obj(snap.data);
            final patient = _obj(data['paciente']);
            return ListView(padding: const EdgeInsets.all(18), children: [
              _heading(
                  44,
                  'Historia clínica',
                  'Información registrada de forma confidencial.',
                  Icons.medical_services_outlined),
              Text(_str(patient['nombreCompleto']),
                  style: Theme.of(context).textTheme.titleMedium),
              ..._items(data['secciones']).map((s) => ExpansionTile(
                  title: Text(_str(s['titulo'], _str(s['codigo']))),
                  subtitle: Text('Estado: ${_str(s['estado'])}'),
                  children: _obj(s['datos'])
                      .entries
                      .map((e) => ListTile(
                          title: Text(e.key), subtitle: Text(_str(e.value))))
                      .toList())),
              const Divider(),
              Text(
                  'Profesional de salud: ${_str(_obj(data['profesional'])['nombre'])}'),
              Text(
                  'Consentimientos registrados: ${_items(data['consentimientos']).length}'),
            ]);
          }));
}

class CoordinatorAuditPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const CoordinatorAuditPage(
      {super.key, required this.session, required this.requestId});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Bitácora',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/solicitudes/$requestId/bitacora?limit=50'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return ErrorNotice(snap.error.toString());
            final events = _items(_obj(snap.data)['datos']);
            return ListView(padding: const EdgeInsets.all(18), children: [
              _heading(
                  44,
                  'Bitácora del expediente',
                  'Registro de modificaciones realizadas.',
                  Icons.history_outlined),
              if (events.isEmpty) const Text('No hay movimientos registrados.'),
              ...events.map((e) => Card(
                  child: ListTile(
                      title: Text(_str(e['accion'])),
                      subtitle: Text(
                          '${_str(_obj(e['autor'])['nombre'])}\n${_str(e['fecha'])}')))),
            ]);
          }));
}

class CoordinatorValidationPage extends StatefulWidget {
  final Session session;
  final String requestId, code, name;
  const CoordinatorValidationPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.code,
      required this.name});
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
    future =
        widget.session.api.get('/solicitudes/${widget.requestId}/validacion');
    if (mounted) setState(() {});
  }

  Future<void> confirm() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Confirmar expediente'),
                content: const Text(
                    'El sistema verificará todos los requisitos. ¿Deseas confirmar esta etapa?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Confirmar'))
                ]));
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.session.api
          .post('/solicitudes/${widget.requestId}/confirmar-completo', {});
      if (!mounted) return;
      showMessage(context, 'Etapa confirmada correctamente.');
      reload();
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> validateDocument(String documentId) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Validar documento'),
                content: const Text(
                    'Confirma únicamente si ya revisaste las páginas y el OCR.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Validar'))
                ]));
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.session.api.post('/documentos/$documentId/validar', {});
      if (mounted) {
        showMessage(context, 'Documento validado.');
        reload();
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Validación',
      child: FutureBuilder<dynamic>(
          future: future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return ListView(padding: const EdgeInsets.all(18), children: [
                ErrorNotice(snap.error.toString()),
                TextButton(onPressed: reload, child: const Text('Reintentar'))
              ]);
            final data = _obj(snap.data);
            final blocks = _items(data['bloques']),
                missing = _items(data['faltantes']);
            return ListView(padding: const EdgeInsets.all(18), children: [
              _heading(
                  45,
                  'Validación del expediente',
                  'Revisa la información y confirma que el expediente esté completo.',
                  Icons.fact_check_outlined),
              const SizedBox(height: 14),
              CoordinatorCorrectionsSummary(
                  key: ObjectKey(snap.data),
                  session: widget.session,
                  requestId: widget.requestId,
                  validation: data),
              ...blocks.map((b) => Card(
                      child: Column(children: [
                    ListTile(
                      leading: Icon(
                          b['estado'] == 'completa' || b['estado'] == 'VALIDADO'
                              ? Icons.check_circle
                              : Icons.info_outline,
                          color: b['estado'] == 'VALIDADO'
                              ? ContigoColors.verde
                              : ContigoColors.vino),
                      title: Text(_str(b['titulo'], _str(b['codigo']))),
                      subtitle: Text(
                          '${_str(b['estado'])}${b['motivo'] == null ? '' : '\n${b['motivo']}'}'),
                    ),
                    if (b['acciones'] is List &&
                        (b['acciones'] as List).contains('validar_documento') &&
                        b['documentoId'] != null)
                      TextButton.icon(
                          onPressed: busy
                              ? null
                              : () =>
                                  validateDocument(b['documentoId'].toString()),
                          icon: const Icon(Icons.check),
                          label: const Text('Validar documento')),
                    CoordinatorCorrectionActions(
                        session: widget.session,
                        requestId: widget.requestId,
                        caseState: data['estado']?.toString(),
                        block: b,
                        enabled: !busy,
                        onDone: reload),
                  ]))),
              if (missing.isNotEmpty)
                ContigoPanel(
                    color: ContigoColors.amarillo,
                    child: Text(
                        'Requisitos pendientes: ${missing.length}. Revisa antes de confirmar.')),
              const SizedBox(height: 16),
              FilledButton.icon(
                  onPressed:
                      busy || data['puedeConfirmar'] != true ? null : confirm,
                  icon: const Icon(Icons.verified_outlined),
                  label: const Text('Confirmar expediente completo')),
            ]);
          }));
}

class CoordinatorDestinationPage extends StatefulWidget {
  final Session session;
  final String requestId;
  const CoordinatorDestinationPage(
      {super.key, required this.session, required this.requestId});
  @override
  State<CoordinatorDestinationPage> createState() =>
      _CoordinatorDestinationPageState();
}

class _CoordinatorDestinationPageState
    extends State<CoordinatorDestinationPage> {
  final justification = TextEditingController();
  final evaluator = TextEditingController();
  final position = TextEditingController();
  String route = 'MEXICO';
  String type = 'medico_evaluador';
  bool busy = false;
  bool saved = false;
  late final Future<dynamic> suggested =
      widget.session.api.get('/solicitudes/${widget.requestId}/ruta-sugerida');
  @override
  void dispose() {
    justification.dispose();
    evaluator.dispose();
    position.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (justification.text.trim().length < 30 ||
        evaluator.text.trim().length < 3 ||
        position.text.trim().length < 2) {
      showMessage(context,
          'Completa la justificación (mínimo 30 caracteres), nombre y cargo del evaluador.');
      return;
    }
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Confirmar decisión de ruta'),
                content: Text(
                    '¿Registrar la ruta $route? Esta es una decisión del equipo autorizado.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Registrar'))
                ]));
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
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Destino',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(
            46,
            'Confirmación del destino',
            'Revisa la sugerencia y registra una decisión autorizada.',
            Icons.alt_route_outlined),
        const SizedBox(height: 12),
        FutureBuilder<dynamic>(
            future: suggested,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (snap.hasError) return ErrorNotice(snap.error.toString());
              final obj = _obj(snap.data);
              return ContigoPanel(
                  color: ContigoColors.azul,
                  child: Text(
                      'Sugerencia del sistema: ${_str(obj['rutaSugerida'], _str(obj['ruta']))}.\n'
                      'La sugerencia no constituye una decisión médica ni autorización de atención.'));
            }),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
            value: route,
            decoration: fieldDecoration('Destino decidido'),
            items: const [
              DropdownMenuItem(
                  value: 'MEXICO', child: Text('Hospital Shriners México')),
              DropdownMenuItem(
                  value: 'INTERNACIONAL',
                  child: Text('Programa internacional')),
              DropdownMenuItem(
                  value: 'HONDURAS', child: Text('Atención en Honduras')),
            ],
            onChanged: (v) => setState(() => route = v ?? route)),
        const SizedBox(height: 12),
        TextField(
            controller: evaluator,
            decoration: fieldDecoration('Nombre del evaluador')),
        const SizedBox(height: 12),
        TextField(
            controller: position,
            decoration: fieldDecoration('Cargo del evaluador')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            value: type,
            decoration: fieldDecoration('Tipo de dictamen'),
            items: const [
              DropdownMenuItem(
                  value: 'medico_evaluador', child: Text('Médico evaluador')),
              DropdownMenuItem(
                  value: 'comite_medico', child: Text('Comité médico')),
            ],
            onChanged: (v) => setState(() => type = v ?? type)),
        const SizedBox(height: 12),
        TextField(
            controller: justification,
            maxLines: 5,
            decoration: fieldDecoration(
                'Justificación del dictamen (mín. 30 caracteres)')),
        const SizedBox(height: 16),
        FilledButton.icon(
            onPressed: busy || saved ? null : save,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(saved ? 'Destino confirmado' : 'Confirmar destino')),
        if (saved && route == 'HONDURAS')
          HondurasDecisionNextStep(
              session: widget.session, requestId: widget.requestId),
      ]));
}

class CoordinatorPackagePage extends StatefulWidget {
  final Session session;
  final String requestId;
  const CoordinatorPackagePage(
      {super.key, required this.session, required this.requestId});
  @override
  State<CoordinatorPackagePage> createState() => _CoordinatorPackagePageState();
}

class _CoordinatorPackagePageState extends State<CoordinatorPackagePage> {
  @override
  void initState() {
    super.initState();
    _restorePackage();
  }

  Future<void> _restorePackage() async {
    final id =
        await CoordinatorPackageStore.read(widget.session, widget.requestId);
    if (id == null || !mounted) return;
    setState(() => packageId = id);
    await refresh();
  }

  String? packageId;
  Map<String, dynamic> package = {};
  bool busy = false;
  Future<void> generate(String kind) async {
    setState(() => busy = true);
    try {
      final answer = _obj(await widget.session.api
          .post('/solicitudes/${widget.requestId}/paquetes', {'tipo': kind}));
      packageId = answer['id']?.toString();
      if (packageId != null) {
        await CoordinatorPackageStore.save(
            widget.session, widget.requestId, packageId!);
      }
      if (mounted) {
        showMessage(context, 'Paquete solicitado. Consulta su progreso.');
        setState(() {});
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> refresh() async {
    if (packageId == null) return;
    setState(() => busy = true);
    try {
      package = _obj(await widget.session.api.get('/paquetes/$packageId'));
      if (package['solicitudId']?.toString() != widget.requestId) {
        throw StateError('El paquete no corresponde a esta solicitud.');
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Paquete PDF',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(
            47,
            'Vista previa del PDF',
            'Revisa el paquete antes de compartir.',
            Icons.picture_as_pdf_outlined),
        const SizedBox(height: 14),
        const ContigoPanel(
            color: ContigoColors.amarillo,
            child: Text(
                'La revisión del PDF es obligatoria antes del envío. El backend genera el archivo y devuelve enlaces temporales.')),
        const SizedBox(height: 14),
        _link(
            '48 · Generar paquete PDF',
            Icons.document_scanner_outlined,
            () => _go(context,
                CoordinatorGeneratePage(onGenerate: generate, busy: busy))),
        if (packageId != null) ...[
          Text('Paquete: $packageId'),
          TextButton.icon(
            onPressed: busy
                ? null
                : () async {
                    await CoordinatorPackageStore.clear(
                        widget.session, widget.requestId);
                    if (mounted)
                      setState(() {
                        packageId = null;
                        package = {};
                      });
                  },
            icon: const Icon(Icons.restart_alt),
            label: const Text('Preparar otro paquete'),
          ),
          OutlinedButton.icon(
              onPressed: busy ? null : refresh,
              icon: const Icon(Icons.sync),
              label: const Text('Actualizar progreso')),
          Text('Estado: ${_str(package['estado'], 'en_cola')}'),
          Text('Progreso: ${_str(package['progreso'], '0')} %'),
          if (package['estado'] == 'fallido')
            ErrorNotice(
                'Falló la generación del PDF: ${_str(package['error'])}'),
          if (package['estado'] == 'listo')
            _link('Revisar y confirmar el PDF', Icons.visibility_outlined,
                () async {
              await Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CoordinatorPackageReviewPage(
                      session: widget.session,
                      packageId: packageId!,
                      package: package,
                    ),
                  ));
              if (mounted) await refresh();
            }),
          if (CoordinatorRules.canRegisterShipment(package))
            _link(
                '49 · Registrar envío',
                Icons.send_outlined,
                () => _go(
                    context,
                    CoordinatorSendPage(
                        session: widget.session,
                        requestId: widget.requestId,
                        packageId: packageId!,
                        destination: _str(package['paquete'], 'MEXICO')))),
        ],
        _link(
            '50 · Registrar respuesta',
            Icons.mark_email_read_outlined,
            () => _go(
                context,
                CoordinatorResponsePage(
                    session: widget.session, requestId: widget.requestId))),
      ]));
}

class CoordinatorGeneratePage extends StatelessWidget {
  final Future<void> Function(String) onGenerate;
  final bool busy;
  const CoordinatorGeneratePage(
      {super.key, required this.onGenerate, required this.busy});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Generar PDF',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(48, 'Generar paquete PDF',
            'Prepara los formularios y anexos del caso.', Icons.picture_as_pdf),
        const SizedBox(height: 16),
        const ContigoPanel(
            color: ContigoColors.azul,
            child: Text(
                'Borrador: permite revisar. Final: únicamente cuando el expediente esté COMPLETA y sin faltantes.')),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: busy ? null : () => onGenerate('borrador'),
            child: const Text('Generar borrador')),
        OutlinedButton(
            onPressed: busy ? null : () => onGenerate('final'),
            child: const Text('Generar paquete final')),
      ]));
}

class CoordinatorPackageReviewPage extends StatefulWidget {
  final Session session;
  final String packageId;
  final Map<String, dynamic> package;
  const CoordinatorPackageReviewPage(
      {super.key,
      required this.session,
      required this.packageId,
      required this.package});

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
      final result = _obj(await widget.session.api
          .get('/paquetes/${widget.packageId}/paginas/$page'));
      final address = result['url']?.toString() ?? '';
      if (address.isEmpty ||
          !await launchUrl(Uri.parse(address),
              mode: LaunchMode.externalApplication)) {
        throw StateError('No se pudo abrir la página del PDF.');
      }
      if (mounted) setState(() => viewedPages.add(page));
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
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
      final result = _obj(await widget.session.api
          .post('/paquetes/${widget.packageId}/enlace', {
        'confirmoRevision': true,
      }));
      final address = result['url']?.toString() ?? '';
      if (address.isEmpty) {
        throw StateError('El servidor no devolvió el enlace del PDF.');
      }
      if (mounted) setState(() => fullPdfUrl = address);
      if (!await launchUrl(Uri.parse(address),
          mode: LaunchMode.externalApplication)) {
        throw StateError(
            'La revisión quedó registrada, pero no se pudo abrir el PDF.');
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Revisión PDF',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(
            47,
            'Vista previa del PDF',
            'Revisa anexos y advertencias antes de confirmar.',
            Icons.preview_outlined),
        const SizedBox(height: 12),
        Text('Páginas: ${pageCount == 0 ? 'No disponible' : pageCount}'),
        ..._items(widget.package['avisos']).map((a) => ListTile(
            leading: const Icon(Icons.warning_amber, color: Colors.orange),
            title: Text(_str(a['tipo'])),
            subtitle: Text(_str(a['documento'], '')))),
        if (pageCount > 0) ...[
          const SizedBox(height: 12),
          ContigoPanel(
              color: ContigoColors.rosa,
              child: Column(children: [
                const Icon(Icons.picture_as_pdf_outlined,
                    size: 62, color: ContigoColors.vino),
                Text(
                    'Página $page de $pageCount · ${viewedPages.length} revisadas'),
                const Text(
                    'Abre cada página para revisar el contenido original del PDF.'),
              ])),
          LinearProgressIndicator(value: viewedPages.length / pageCount),
          Row(children: [
            IconButton(
              tooltip: 'Página anterior',
              onPressed:
                  busy || page <= 1 ? null : () => setState(() => page--),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : _openPage,
                icon: const Icon(Icons.open_in_new),
                label: Text(busy ? 'Abriendo…' : 'Abrir página $page'),
              ),
            ),
            IconButton(
              tooltip: 'Página siguiente',
              onPressed: busy || page >= pageCount
                  ? null
                  : () => setState(() => page++),
              icon: const Icon(Icons.chevron_right),
            ),
          ]),
        ],
        if (error != null) ErrorNotice(error!),
        const SizedBox(height: 12),
        if (widget.package['tipo'] != 'final')
          const ContigoPanel(
              color: ContigoColors.amarillo,
              child: Text(
                  'El paquete borrador se puede revisar, pero debes generar el paquete final para compartirlo.')),
        if (widget.package['tipo'] == 'final' &&
            widget.package['estado'] == 'listo')
          FilledButton.icon(
            onPressed: busy || pageCount == 0 || viewedPages.length != pageCount
                ? null
                : _confirmReview,
            icon: const Icon(Icons.verified_outlined),
            label: const Text('Confirmar revisión y abrir PDF completo'),
          ),
        if (fullPdfUrl != null)
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () async {
                    if (!await launchUrl(Uri.parse(fullPdfUrl!),
                            mode: LaunchMode.externalApplication) &&
                        context.mounted) {
                      showMessage(context, 'No se pudo abrir el PDF completo.');
                    }
                  },
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Abrir PDF completo'),
          ),
      ]));
}

class CoordinatorSendPage extends StatefulWidget {
  final Session session;
  final String requestId, packageId, destination;
  const CoordinatorSendPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.packageId,
      required this.destination});
  @override
  State<CoordinatorSendPage> createState() => _CoordinatorSendPageState();
}

class _CoordinatorSendPageState extends State<CoordinatorSendPage> {
  String method = 'correo';
  DateTime selectedDate = DateTime.now();
  bool sent = false;
  final guide = TextEditingController(), notes = TextEditingController();
  bool busy = false;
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
                title: const Text('Registrar envío'),
                content: const Text(
                    'Esto registra un envío realizado fuera de la aplicación. ¿Confirmas que el envío ya se efectuó?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Confirmar'))
                ]));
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
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Registrar envío',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(49, 'Registrar envío', 'Registra el envío externo a Shriners.',
            Icons.send_outlined),
        const SizedBox(height: 12),
        const ContigoPanel(
            color: ContigoColors.amarillo,
            child: Text(
                'El backend no envía automáticamente documentos a Shriners. Esta pantalla registra un envío que ya ocurrió.')),
        const SizedBox(height: 12),
        ContigoPanel(
            color: ContigoColors.rosa,
            child: Text(
                'Destino confirmado del paquete: ${widget.destination == 'MEXICO' ? 'Hospital Shriners México' : 'Programa internacional'}')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          label: Text('Fecha del envío: ${_isoDay(selectedDate)}'),
          onPressed: busy || sent
              ? null
              : () async {
                  final chosen = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now());
                  if (chosen != null && mounted)
                    setState(() => selectedDate = chosen);
                },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
            value: method,
            decoration: fieldDecoration('Método de envío'),
            items: const [
              DropdownMenuItem(value: 'correo', child: Text('Correo')),
              DropdownMenuItem(value: 'mensajeria', child: Text('Mensajería')),
              DropdownMenuItem(value: 'portal', child: Text('Portal')),
              DropdownMenuItem(
                  value: 'entrega_personal', child: Text('Entrega personal')),
              DropdownMenuItem(value: 'otro', child: Text('Otro')),
            ],
            onChanged: (v) => setState(() => method = v ?? method)),
        const SizedBox(height: 12),
        TextField(
            controller: guide,
            decoration: fieldDecoration('N.º de guía (opcional)')),
        const SizedBox(height: 12),
        TextField(
            controller: notes,
            maxLines: 3,
            decoration: fieldDecoration('Observaciones (opcional)')),
        const SizedBox(height: 14),
        FilledButton(
            onPressed: busy || sent ? null : send,
            child: Text(sent ? 'Envío registrado' : 'Registrar envío')),
      ]));
}

class CoordinatorResponsePage extends StatefulWidget {
  final Session session;
  final String requestId;
  const CoordinatorResponsePage(
      {super.key, required this.session, required this.requestId});
  @override
  State<CoordinatorResponsePage> createState() =>
      _CoordinatorResponsePageState();
}

class _CoordinatorResponsePageState extends State<CoordinatorResponsePage> {
  String result = 'informacion_adicional';
  bool busy = false;
  bool saved = false;
  DateTime selectedDate = DateTime.now();
  final notes = TextEditingController();
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Confirmar respuesta'),
                content: const Text(
                    'Verifica que exista una respuesta oficial antes de registrarla.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Registrar'))
                ]));
    if (yes != true || !mounted || saved) return;
    setState(() => busy = true);
    try {
      final date = _isoDay(selectedDate);
      await widget.session.api
          .post('/solicitudes/${widget.requestId}/respuestas', {
        'fecha': date,
        'resultado': result,
        if (notes.text.trim().isNotEmpty) 'observaciones': notes.text.trim(),
      });
      if (mounted) {
        setState(() => saved = true);
        showMessage(context, 'Respuesta registrada.');
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Respuesta',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _heading(
            50,
            'Registrar respuesta',
            'Registra la respuesta comunicada por Shriners.',
            Icons.mark_email_read_outlined),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          label: Text('Fecha de respuesta: ${_isoDay(selectedDate)}'),
          onPressed: busy || saved
              ? null
              : () async {
                  final chosen = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now());
                  if (chosen != null && mounted)
                    setState(() => selectedDate = chosen);
                },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
            value: result,
            decoration: fieldDecoration('Resultado'),
            items: const [
              DropdownMenuItem(
                  value: 'informacion_adicional',
                  child: Text('Requiere más información')),
              DropdownMenuItem(value: 'aceptada', child: Text('Aceptada')),
              DropdownMenuItem(value: 'denegada', child: Text('Denegada')),
            ],
            onChanged: (v) => setState(() => result = v ?? result)),
        const SizedBox(height: 14),
        TextField(
            controller: notes,
            maxLines: 4,
            decoration: fieldDecoration('Observaciones')),
        const SizedBox(height: 14),
        const ContigoPanel(
            color: ContigoColors.azul,
            child: Text(
                'Registrar una respuesta no equivale a prometer atención. Solo registra lo que fue comunicado oficialmente.')),
        const SizedBox(height: 14),
        FilledButton(
            onPressed: busy || saved ? null : save,
            child: Text(saved ? 'Respuesta registrada' : 'Guardar respuesta')),
      ]));
}
