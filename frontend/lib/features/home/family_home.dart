import '../../core/i18n/contigo_language.dart';
import '../../core/i18n/family_status.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../familia/widgets/family_prototype_shell.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../pacientes/patients_page.dart';
import '../perfil/profile_page.dart';
import '../seguimiento/family_followup.dart';
import '../documentos/documents_flow.dart';

/// Pantalla 07, Inicio familiar: tarjetas y navegación del prototipo oficial.
class FamilyHome extends StatefulWidget {
  final Session session;
  const FamilyHome({super.key, required this.session});
  @override
  State<FamilyHome> createState() => _FamilyHomeState();
}

class _FamilyHomeState extends State<FamilyHome> {
  /// Pestaña visible de la barra inferior.
  int _tab = _inicio;
  static const _inicio = 0,
      _ninos = 1,
      _seguimiento = 2,
      _documentos = 3,
      _perfil = 4;

  /// Las pestañas se construyen la primera vez que se abren y luego se conservan.
  final Set<int> _opened = {_inicio};
  late Future<dynamic> _homeSummary;

  @override
  void initState() {
    super.initState();
    _loadHomeSummary();
  }

  void _loadHomeSummary() {
    _homeSummary = widget.session.api.get('/me/resumen');
  }

  void _goTo(int tab) => setState(() {
        if (tab == _inicio) _loadHomeSummary();
        _tab = tab;
        _opened.add(tab);
      });

  Future<void> _newRequest() async {
    await Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                PatientsPage(session: widget.session, requestFlow: true)));
    if (mounted) setState(_loadHomeSummary);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget Function()>[
      _home,
      () => PatientsPage(session: widget.session),
      () => FamilyCasesPage(session: widget.session),
      () => FamilyDocumentsPage(session: widget.session),
      () => ProfilePage(session: widget.session),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(index: _tab, children: [
        for (var i = 0; i < tabs.length; i++)
          _opened.contains(i) ? tabs[i]() : const SizedBox.shrink(),
      ]),
      bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE9E4E4)))),
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 3),
            child: Row(children: [
              _nav(_inicio, 'Inicio', Icons.home_outlined),
              _nav(_ninos, 'Mis niños', Icons.groups_2_outlined),
              _nav(_seguimiento, 'Seguimiento', Icons.monitor_heart_outlined),
              _nav(_documentos, 'Documentos', Icons.folder_outlined),
              _nav(_perfil, 'Mi perfil', Icons.person_outline),
            ]),
          )),
    ));
  }

  Widget _home() {
    final name =
        (widget.session.user?['nombres'] ?? 'familia').toString().trim();
    final firstName = name.isEmpty ? 'familia' : name.split(' ').first;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        SizedBox(
          height: 108 + MediaQuery.paddingOf(context).top,
          width: double.infinity,
          child: Stack(children: [
            Positioned.fill(
                child: ClipPath(
                    clipper: const _FamilyHeaderCurve(extraDip: 6),
                    child: const ColoredBox(color: Color(0xFFFFE3A9)))),
            Positioned.fill(
                child: ClipPath(
                    clipper: const _FamilyHeaderCurve(extraDip: 0),
                    child: Container(
                      alignment: Alignment.topCenter,
                      padding: EdgeInsets.only(top: 12 + MediaQuery.paddingOf(context).top, bottom: 24),
                      decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [
                        ContigoColors.vinoOscuro,
                        ContigoColors.vino
                      ])),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 45,
                              height: 45,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.family_restroom,
                                  color: Colors.white, size: 28),
                            ),
                            SizedBox(width: 9),
                            Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ContigoText('CONTIGO',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900)),
                                  ContigoText('Shriners Honduras',
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 12)),
                                ]),
                          ]),
                    ))),
            Positioned(
                top: 6 + MediaQuery.paddingOf(context).top,
                right: 8,
                child: _notificationBell()),
          ]),
        ),
        Expanded(
            child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
                height: 143,
                width: double.infinity,
                child: Image.asset('assets/imagenes/familia_portada.jpg',
                    fit: BoxFit.cover, alignment: Alignment.center)),
            Transform.translate(
                offset: const Offset(0, -15),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 11),
                  padding: const EdgeInsets.fromLTRB(13, 13, 13, 19),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: Column(children: [
                    ContigoText('¡Hola, $firstName!',
                        style: const TextStyle(
                            color: ContigoColors.vinoOscuro,
                            fontSize: 26,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 13),
                    Row(children: [
                      Expanded(
                          child: _tile(
                              'Nueva\nsolicitud',
                              Icons.note_add_outlined,
                              ContigoColors.rosa,
                              ContigoColors.vino,
                              _newRequest)),
                      const SizedBox(width: 9),
                      Expanded(
                          child: _tile(
                              'Mis niños',
                              Icons.groups_2_outlined,
                              ContigoColors.azul,
                              const Color(0xFF2368AD),
                              () => _goTo(_ninos))),
                    ]),
                    const SizedBox(height: 9),
                    Row(children: [
                      Expanded(
                          child: _tile(
                              'Documentos',
                              Icons.folder_open_outlined,
                              ContigoColors.amarillo,
                              const Color(0xFFCF8B18),
                              () => _goTo(_documentos))),
                      const SizedBox(width: 9),
                      Expanded(
                          child: _tile(
                              'Seguimiento',
                              Icons.monitor_heart_outlined,
                              ContigoColors.lila,
                              const Color(0xFF6F319C),
                              () => _goTo(_seguimiento))),
                    ]),
                    const SizedBox(height: 12),
                  ]),
                )),
            _activeRequestCard(),
          ],
        )),
      ]),
    );
  }

  /// Campana con el contador de `notificacionesNoLeidas` de `/me/resumen`.
  Widget _notificationBell() => FutureBuilder<dynamic>(
        future: _homeSummary,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final unread = data is Map
              ? (data['notificacionesNoLeidas'] as num?)?.toInt() ?? 0
              : 0;
          return Semantics(
            button: true,
            label: unread > 0
                ? '${ContigoLanguage.translate('Notificaciones')}: $unread'
                : ContigoLanguage.translate('Notificaciones'),
            child: IconButton(
              tooltip: ContigoLanguage.translate('Notificaciones'),
              onPressed: _openNotifications,
              icon: Badge(
                isLabelVisible: unread > 0,
                backgroundColor: ContigoColors.amarillo,
                textColor: ContigoColors.vinoOscuro,
                label: Text(unread > 99 ? '99+' : '$unread'),
                child: const Icon(Icons.notifications_outlined,
                    color: Colors.white, size: 28),
              ),
            ),
          );
        },
      );

  Future<void> _openNotifications() async {
    await Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                FamilyNotificationsPage(session: widget.session, caseCode: '')));
    if (mounted) setState(_loadHomeSummary);
  }

  Future<void> _openCase(Map child, Map request) async {
    final id = request['id']?.toString() ?? '';
    if (id.isEmpty) {
      _goTo(_seguimiento);
      return;
    }
    await Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) => CaseFollowupPage(
                session: widget.session,
                requestId: id,
                caseCode: request['codigo']?.toString() ?? '',
                childName: child['nombreCompleto']?.toString() ??
                    ContigoLanguage.translate('Niño'))));
    if (mounted) setState(_loadHomeSummary);
  }

  /// Una tarjeta por cada niño con solicitud: una familia con dos casos
  /// abiertos debe ver los dos. Primero las que necesitan documentos.
  Widget _activeRequestCard() => FutureBuilder<dynamic>(
        future: _homeSummary,
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data is! Map) {
            return const SizedBox.shrink();
          }
          final info = Map<String, dynamic>.from(snapshot.data as Map);
          final children = info['ninos'] is List
              ? (info['ninos'] as List).whereType<Map>().toList()
              : <Map>[];
          final withCases = children
              .where((child) => child['ultimaSolicitud'] is Map)
              .toList();
          if (withCases.isEmpty) return const SizedBox.shrink();
          bool needsDocuments(Map child) {
            final r = child['ultimaSolicitud'] as Map;
            return familyStatusCode(r['estadoFamilia'], r['estado']) ==
                'DOCUMENTOS_PENDIENTES';
          }

          final ordered = [
            ...withCases.where(needsDocuments),
            ...withCases.where((child) => !needsDocuments(child)),
          ];
          return Padding(
            padding: const EdgeInsets.fromLTRB(15, 0, 15, 18),
            child: Column(children: [
              for (final child in ordered)
                Card(
                  color: const Color(0xFFFFF4DF),
                  child: ListTile(
                    leading: const Icon(Icons.assignment_outlined,
                        color: ContigoColors.vino),
                    title: ContigoText(
                        child['nombreCompleto']?.toString() ?? 'Solicitud'),
                    subtitle: Text(
                        '${ContigoLanguage.translate('Caso')} ${(child['ultimaSolicitud'] as Map)['codigo'] ?? ''} · '
                        '${familyStatusLabel((child['ultimaSolicitud'] as Map)['estadoFamilia'], internalCode: (child['ultimaSolicitud'] as Map)['estado'])}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        _openCase(child, child['ultimaSolicitud'] as Map),
                  ),
                ),
            ]),
          );
        },
      );

  Widget _tile(String name, IconData icon, Color background, Color foreground,
          VoidCallback onTap) =>
      Material(
        color: background,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(15),
            child: SizedBox(
              height: 113,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 40, color: foreground),
                    const SizedBox(height: 7),
                    ContigoText(name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: ContigoColors.vinoOscuro,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                  ]),
            )),
      );

  Widget _nav(int tab, String name, IconData icon) {
    final active = _tab == tab;
    final color = active ? ContigoColors.vino : const Color(0xFF4E4A51);
    return Expanded(
        child: Semantics(
      selected: active,
      button: true,
      child: InkWell(
        onTap: () => _goTo(tab),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color),
          const SizedBox(height: 3),
          ContigoText(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
        ]),
      ),
    ));
  }
}

/// Acceso a documentos desde el inicio familiar (pantalla 07).
/// Cada documento pertenece a una solicitud real; nunca se genera un ID ficticio.
class FamilyDocumentsPage extends StatefulWidget {
  final Session session;
  const FamilyDocumentsPage({super.key, required this.session});

  @override
  State<FamilyDocumentsPage> createState() => _FamilyDocumentsPageState();
}

class _FamilyDocumentsPageState extends State<FamilyDocumentsPage> {
  late Future<dynamic> summary;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    summary = widget.session.api.get('/me/resumen');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => FamilyPrototypeShell(
        title: 'Documentos',
        child: FutureBuilder<dynamic>(
          future: summary,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ContigoText('No se pudieron cargar tus solicitudes.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                        onPressed: _reload,
                        child: const ContigoText('Reintentar')),
                  ],
                ),
              );
            }
            final data = snapshot.data;
            final info = data is Map
                ? Map<String, dynamic>.from(data)
                : <String, dynamic>{};
            final children = (info['ninos'] as List? ?? [])
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList();
            final cases = children
                .where((child) => child['ultimaSolicitud'] is Map)
                .toList();
            if (cases.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: ContigoText(
                      'Todavía no tienes solicitudes con documentos. Crea una solicitud desde Inicio.'),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                try {
                  await summary;
                } catch (_) {/* Se informa arriba */}
              },
              child: ListView(
                padding: const EdgeInsets.all(18),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const ContigoText('Selecciona el expediente',
                      style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: ContigoColors.vinoOscuro)),
                  const SizedBox(height: 12),
                  ...cases.map((child) {
                    final request = Map<String, dynamic>.from(
                        child['ultimaSolicitud'] as Map);
                    final id = request['id']?.toString() ?? '';
                    final code = request['codigo']?.toString() ?? '';
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.folder_open_outlined,
                            color: ContigoColors.vino),
                        title: ContigoText(
                            child['nombreCompleto']?.toString() ?? 'Niño'),
                        subtitle: ContigoText('Solicitud $code'),
                        trailing: const Icon(Icons.chevron_right),
                        enabled: id.isNotEmpty,
                        onTap: id.isEmpty
                            ? null
                            : () async {
                                await Navigator.push<void>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => DocumentsFlowPage(
                                        session: widget.session,
                                        requestId: id,
                                        caseCode: code,
                                      ),
                                    ));
                                if (mounted) _reload();
                              },
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      );
}

/// Curva y borde crema del encabezado de la pantalla 07 del prototipo.
class _FamilyHeaderCurve extends CustomClipper<Path> {
  final double extraDip;
  const _FamilyHeaderCurve({required this.extraDip});

  @override
  Path getClip(Size size) {
    final bottom = size.height - 20 + extraDip;
    return Path()
      ..lineTo(0, bottom - 4)
      ..cubicTo(size.width * .18, bottom - 29, size.width * .36, bottom - 29,
          size.width * .52, bottom - 16)
      ..cubicTo(size.width * .73, bottom + 2, size.width * .86, bottom - 33,
          size.width, bottom - 15)
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant _FamilyHeaderCurve oldClipper) =>
      oldClipper.extraDip != extraDip;
}
