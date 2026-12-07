import 'document_types_page.dart';
import 'admin_real_pages.dart';
import 'admin_templates_page.dart';
import 'admin_catalog_items_page.dart';
import 'admin_configuration_page.dart';
import 'admin_local_providers_page.dart';
import 'admin_route_rules_page.dart';
import 'admin_route_requirements_page.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> _list(dynamic value) => value is List
    ? value.whereType<Map>().map(_map).toList()
    : <Map<String, dynamic>>[];
String _text(dynamic value, [String? fallback]) =>
    value == null || value.toString().trim().isEmpty
        ? fallback ?? _tr('No disponible')
        : value.toString();

/// `activo`/`activa` del backend, en palabras.
String _activeLabel(dynamic value) => switch (value) {
      true || 'true' => 'Activo',
      false || 'false' => 'Inactivo',
      _ => 'No disponible',
    };
void _next(BuildContext context, Widget page) =>
    Navigator.push<void>(context, MaterialPageRoute(builder: (_) => page));
Widget _step(int n, String title, String subtitle, IconData icon) =>
    FamilyStepHeader(screen: n, title: title, subtitle: subtitle, icon: icon);
Widget _tile(String title, IconData icon, VoidCallback onTap) => Card(
    child: ListTile(
        leading: Icon(icon, color: ContigoColors.vino),
        title: ContigoText(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap));

class AdminHomePage extends StatefulWidget {
  final Session session;
  const AdminHomePage({super.key, required this.session});
  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  late Future<dynamic> _summary;

  /// Pestaña visible de la barra inferior: 0 Inicio, 1 Usuarios, 2 Catálogos, 3 Reportes.
  int _tab = 0;

  /// Las pestañas se construyen la primera vez que se abren y luego se conservan.
  final Set<int> _opened = {0};

  void _goTo(int tab) => setState(() {
        _tab = tab;
        _opened.add(tab);
      });
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _summary = widget.session.api.get('/admin/resumen');
    if (mounted) setState(() {});
  }

  Widget _counter(String label, String value, IconData icon, Color color,
          VoidCallback onTap) =>
      Card(
          color: color,
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: ContigoColors.vino, size: 28),
                        const SizedBox(height: 6),
                        Flexible(
                            child: ContigoText(label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700))),
                        const SizedBox(height: 6),
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(value,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                    color: ContigoColors.vino))),
                      ]))));

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget Function()>[
      _panel,
      () => RealAdminUsersPage(session: widget.session),
      () => AdminCatalogsPage(session: widget.session),
      () => RealAdminReportsPage(session: widget.session),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        for (var i = 0; i < tabs.length; i++)
          _opened.contains(i) ? tabs[i]() : const SizedBox.shrink(),
      ]),
      bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _goTo,
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: ContigoLanguage.translate('Inicio')),
            NavigationDestination(
                icon: const Icon(Icons.people_outline),
                selectedIcon: const Icon(Icons.people),
                label: ContigoLanguage.translate('Usuarios')),
            NavigationDestination(
                icon: const Icon(Icons.folder_outlined),
                selectedIcon: const Icon(Icons.folder),
                label: ContigoLanguage.translate('Catálogos')),
            NavigationDestination(
                icon: const Icon(Icons.bar_chart_outlined),
                selectedIcon: const Icon(Icons.bar_chart),
                label: ContigoLanguage.translate('Reportes')),
          ]),
    );
  }

  Widget _panel() {
    return _localized(() => ContigoScaffold(
      title: 'Panel del administrador',
      actions: [
        IconButton(
            onPressed: _reload,
            tooltip: _tr('Actualizar'),
            icon: const Icon(Icons.refresh)),
        IconButton(
            onPressed: widget.session.signOut,
            tooltip: _tr('Cerrar sesión'),
            icon: const Icon(Icons.logout))
      ],
      child: FutureBuilder<dynamic>(
          future: _summary,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                ErrorNotice(snap.error.toString()),
                TextButton(onPressed: _reload, child: const ContigoText('Reintentar'))
              ]));
            }
            final data = _map(snap.data);
            final users = _map(data['usuarios']);
            final requests = _map(data['solicitudes']);
            final system = _map(data['sistema']);
            final activity = _list(data['actividad']);
            return RefreshIndicator(
                onRefresh: () async {
                  _reload();
                  await _summary;
                },
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(14),
                    children: [
                      _step(
                          51,
                          'Panel del administrador',
                          'Gestión general del sistema y sus usuarios.',
                          Icons.admin_panel_settings_outlined),
                      const SizedBox(height: 12),
                      GridView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          // Altura fija que crece con el texto del sistema: con una
                          // proporción, los títulos de dos líneas desbordaban la celda.
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                  mainAxisExtent: 112 +
                                      3 *
                                          MediaQuery.textScalerOf(context)
                                              .scale(14)),
                          children: [
                            _counter(
                                'Usuarios registrados',
                                '${users['total'] ?? 0}',
                                Icons.groups_outlined,
                                ContigoColors.rosa,
                                () => _goTo(1)),
                            _counter(
                                'Solicitudes de atención',
                                '${requests['total'] ?? 0}',
                                Icons.assignment_outlined,
                                ContigoColors.amarillo,
                                () => _goTo(3)),
                            _counter(
                                'Documentos procesados',
                                '${data['documentosProcesados'] ?? 0}',
                                Icons.description_outlined,
                                ContigoColors.azul,
                                () => _goTo(3)),
                            _counter(
                                'Actividad del sistema',
                                _text(system['estado'], _tr('Sin datos')),
                                Icons.monitor_heart_outlined,
                                const Color(0xFFEAF6E8),
                                _reload),
                          ]),
                      const SizedBox(height: 12),
                      ContigoText('Actividad reciente',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: ContigoColors.vino)),
                      if (activity.isEmpty)
                        const ContigoPanel(
                            color: ContigoColors.rosa,
                            child: ContigoText(
                                'No se ha registrado actividad administrativa reciente.')),
                      ...activity.map((a) => Card(
                              child: ListTile(
                            leading: const Icon(Icons.history,
                                color: ContigoColors.vino),
                            title: Text(
                                _text(a['accion'], _tr('Actividad registrada'))),
                            subtitle: Text(
                                '${_text(_map(a['usuario'])['nombre'], _tr('Sistema'))} · ${_text(a['fecha'], '')}'),
                          ))),
                      const SizedBox(height: 12),
                      _tile(
                          'Administración de usuarios',
                          Icons.people_alt_outlined,
                          () => _goTo(1)),
                      _tile(
                          'Roles y permisos',
                          Icons.security_outlined,
                          () => _next(context,
                              RealAdminRolesPage(session: widget.session))),
                      _tile(
                          'Catálogos',
                          Icons.folder_copy_outlined,
                          () => _goTo(2)),
                      _tile(
                          'Configuración del sistema',
                          Icons.settings_outlined,
                          () => _next(context,
                              AdminConfigurationPage(session: widget.session))),
                      _tile(
                          'Plantillas oficiales',
                          Icons.picture_as_pdf_outlined,
                          () => _next(context,
                              AdminTemplatesPage(session: widget.session))),
                      _tile(
                          'Reportes',
                          Icons.bar_chart_outlined,
                          () => _goTo(3)),
                    ]));
          }),
    ));
  }
}

class AdminCatalogsPage extends StatelessWidget {
  final Session session;
  const AdminCatalogsPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: 'Catálogos',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _step(
            54,
            'Catálogos de documentos',
            'Administra los tipos de documento y catálogos.',
            Icons.folder_open_outlined),
        const SizedBox(height: 14),
        _tile('Ítems de catálogos', Icons.list_alt_outlined,
            () => _next(context, AdminCatalogItemsPage(session: session))),
        _tile('Tipos de documento', Icons.description_outlined,
            () => _next(context, AdminDocumentTypesPage(session: session))),
        _tile('Requisitos por ruta', Icons.checklist_outlined,
            () => _next(context, AdminRouteRequirementsPage(session: session))),
        _tile('Proveedores locales', Icons.local_hospital_outlined,
            () => _next(context, AdminLocalProvidersPage(session: session))),
        _tile('Reglas de ruta', Icons.alt_route_outlined,
            () => _next(context, AdminRouteRulesPage(session: session))),
        _tile('Plantillas oficiales', Icons.picture_as_pdf_outlined,
            () => _next(context, AdminTemplatesPage(session: session))),
      ])));
}

class AdminResourcesPage extends StatelessWidget {
  final Session session;
  final String title, path;
  final int screen;
  const AdminResourcesPage(
      {super.key,
      required this.session,
      required this.title,
      required this.path,
      required this.screen});
  @override
  Widget build(BuildContext context) => _localized(() => ContigoScaffold(
      title: title,
      child: FutureBuilder<dynamic>(
          future: session.api.get(path),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(child: ErrorNotice(snap.error.toString()));
            }
            final data = snap.data;
            final mapped = _map(data);
            final rows = _list(data is List
                ? data
                : (mapped['datos'] ??
                    mapped['reglas'] ??
                    mapped['proveedores']));
            return ListView(padding: const EdgeInsets.all(18), children: [
              _step(screen, title, 'Información registrada en la API.',
                  Icons.list_alt_outlined),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                const ContigoPanel(
                    color: ContigoColors.azul,
                    child: ContigoText(
                        'La API respondió, pero no se encontraron entradas en este formato.')),
              ...rows.map((row) => Card(
                  child: ListTile(
                      title: Text(_text(
                          row['nombreEs'],
                          _text(row['nombre'],
                              _text(row['codigo'], _text(row['id']))))),
                      subtitle: Text(
                          '${_tr('Estado')}: ${_tr(_activeLabel(row['activo'] ?? row['activa']))}')))),
            ]);
          })));
}
