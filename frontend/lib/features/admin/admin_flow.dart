import 'document_types_page.dart';
import 'admin_real_pages.dart';
import 'package:flutter/material.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> _list(dynamic value) => value is List
    ? value.whereType<Map>().map(_map).toList()
    : <Map<String, dynamic>>[];
String _text(dynamic value, [String fallback = 'No disponible']) =>
    value == null || value.toString().trim().isEmpty
        ? fallback
        : value.toString();
void _next(BuildContext context, Widget page) =>
    Navigator.push<void>(context, MaterialPageRoute(builder: (_) => page));
Widget _step(int n, String title, String subtitle, IconData icon) =>
    FamilyStepHeader(screen: n, title: title, subtitle: subtitle, icon: icon);
Widget _tile(String title, IconData icon, VoidCallback onTap) => Card(
    child: ListTile(
        leading: Icon(icon, color: ContigoColors.vino),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap));

class AdminHomePage extends StatelessWidget {
  final Session session;
  const AdminHomePage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Administrador',
      actions: [
        IconButton(
            onPressed: session.signOut,
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout))
      ],
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _step(
            51,
            'Panel del administrador',
            'Accede a las herramientas de administración.',
            Icons.admin_panel_settings_outlined),
        const SizedBox(height: 14),
        FutureBuilder<dynamic>(
            future: session.api.get('/admin/resumen'),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done)
                return const LinearProgressIndicator();
              if (snap.hasError) return ErrorNotice(snap.error.toString());
              final summary = _map(snap.data);
              return ContigoPanel(
                  color: ContigoColors.rosa,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Usuarios: ${_map(summary['usuarios'])['total'] ?? 0}'),
                        Text(
                            'Solicitudes: ${_map(summary['solicitudes'])['total'] ?? 0}'),
                        Text(
                            'Documentos OCR revisados: ${summary['documentosProcesados'] ?? 0}'),
                        Text(
                            'Sistema: ${_map(summary['sistema'])['estado'] ?? 'No disponible'}'),
                      ]));
            }),
        const SizedBox(height: 16),
        _tile('52 · Administración de usuarios', Icons.people_alt_outlined,
            () => _next(context, RealAdminUsersPage(session: session))),
        _tile('53 · Roles y permisos', Icons.security_outlined,
            () => _next(context, RealAdminRolesPage(session: session))),
        _tile('54 · Catálogos de documentos', Icons.folder_copy_outlined,
            () => _next(context, AdminCatalogsPage(session: session))),
        _tile('55 · Plantillas oficiales', Icons.picture_as_pdf_outlined,
            () => _next(context, AdminTemplatesPage(session: session))),
        _tile('56 · Reportes y estadísticas', Icons.bar_chart_outlined,
            () => _next(context, RealAdminReportsPage(session: session))),
      ]));
}

class AdminCatalogsPage extends StatelessWidget {
  final Session session;
  const AdminCatalogsPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Catálogos',
      child: ListView(padding: const EdgeInsets.all(18), children: [
        _step(
            54,
            'Catálogos de documentos',
            'Consulta y configuración de recursos.',
            Icons.folder_open_outlined),
        const SizedBox(height: 12),
        const ContigoPanel(
            color: ContigoColors.azul,
            child: Text(
                'Consulta los catálogos disponibles. La edición de datos se habilitará con formularios y validaciones adicionales.')),
        const SizedBox(height: 14),
        _tile('Tipos de documento', Icons.description_outlined,
            () => _next(context, AdminDocumentTypesPage(session: session))),
        _tile(
            'Proveedores locales',
            Icons.local_hospital_outlined,
            () => _next(
                context,
                AdminResourcesPage(
                    session: session,
                    title: 'Proveedores locales',
                    path: '/admin/proveedores-locales',
                    screen: 54))),
        _tile(
            'Reglas de ruta',
            Icons.alt_route_outlined,
            () => _next(
                context,
                AdminResourcesPage(
                    session: session,
                    title: 'Reglas de ruta',
                    path: '/admin/reglas-ruta',
                    screen: 54))),
        _tile('Plantillas oficiales', Icons.picture_as_pdf_outlined,
            () => _next(context, AdminTemplatesPage(session: session))),
      ]));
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
  Widget build(BuildContext context) => ContigoScaffold(
      title: title,
      child: FutureBuilder<dynamic>(
          future: session.api.get(path),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return Center(child: ErrorNotice(snap.error.toString()));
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
                    child: Text(
                        'La API respondió, pero no se encontraron entradas en este formato.')),
              ...rows.map((row) => Card(
                  child: ListTile(
                      title: Text(_text(
                          row['nombreEs'],
                          _text(row['nombre'],
                              _text(row['codigo'], _text(row['id']))))),
                      subtitle: Text(
                          'Estado: ${_text(row['activo'], _text(row['activa']))}')))),
            ]);
          }));
}

class AdminTemplatesPage extends StatelessWidget {
  final Session session;
  const AdminTemplatesPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ContigoScaffold(
      title: 'Plantillas',
      child: FutureBuilder<dynamic>(
          future: session.api.get('/admin/plantillas'),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snap.hasError)
              return ListView(padding: const EdgeInsets.all(18), children: [
                _step(
                    55,
                    'Plantillas oficiales',
                    'Documentos de base para los paquetes.',
                    Icons.picture_as_pdf_outlined),
                ErrorNotice(snap.error.toString())
              ]);
            final rows = _list(snap.data);
            return ListView(padding: const EdgeInsets.all(18), children: [
              _step(
                  55,
                  'Plantillas oficiales',
                  'Consulta las plantillas activas y sus versiones.',
                  Icons.picture_as_pdf_outlined),
              const SizedBox(height: 12),
              const ContigoPanel(
                  color: ContigoColors.azul,
                  child: Text(
                      'No se permite reemplazar los PDF oficiales desde esta interfaz. '
                      'El alta de nuevas plantillas necesita carga multipart y revisión del mapeo de campos.')),
              const SizedBox(height: 14),
              if (rows.isEmpty) const Text('No hay plantillas registradas.'),
              ...rows.map((t) => Card(
                  child: ListTile(
                      leading: const Icon(Icons.picture_as_pdf_outlined,
                          color: ContigoColors.vino),
                      title: Text(_text(t['nombre'], _text(t['codigo']))),
                      subtitle: Text(
                          'Versión ${_text(t['version'])} · ${t['activa'] == true ? 'Activa' : 'Inactiva'}')))),
            ]);
          }));
}
