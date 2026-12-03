import '../../core/i18n/contigo_language.dart';
import 'package:flutter/material.dart';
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
  void _open(Widget screen) =>
      Navigator.push<void>(context, MaterialPageRoute(builder: (_) => screen));

  void _patients({bool request = false}) =>
      _open(PatientsPage(session: widget.session, requestFlow: request));
  void _cases() => _open(FamilyCasesPage(session: widget.session));
  void _documents() => _open(FamilyDocumentsPage(session: widget.session));
  void _profile() => _open(ProfilePage(session: widget.session));

  @override
  Widget build(BuildContext context) {
    final name =
        (widget.session.user?['nombres'] ?? 'familia').toString().trim();
    final firstName = name.isEmpty ? 'familia' : name.split(' ').first;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
          child: Column(children: [
        SizedBox(
          height: 108,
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
                      padding: const EdgeInsets.only(top: 12, bottom: 24),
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
                                  ContigoText('Vanguardia',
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
                              () => _patients(request: true))),
                      const SizedBox(width: 9),
                      Expanded(
                          child: _tile(
                              'Mis niños',
                              Icons.groups_2_outlined,
                              ContigoColors.azul,
                              const Color(0xFF2368AD),
                              _patients)),
                    ]),
                    const SizedBox(height: 9),
                    Row(children: [
                      Expanded(
                          child: _tile(
                              'Documentos',
                              Icons.folder_open_outlined,
                              ContigoColors.amarillo,
                              const Color(0xFFCF8B18),
                              _documents)),
                      const SizedBox(width: 9),
                      Expanded(
                          child: _tile(
                              'Seguimiento',
                              Icons.monitor_heart_outlined,
                              ContigoColors.lila,
                              const Color(0xFF6F319C),
                              _cases)),
                    ]),
                    const SizedBox(height: 12),
                  ]),
                )),
          ],
        )),
      ])),
      bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE9E4E4)))),
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 3),
            child: Row(children: [
              _nav('Inicio', Icons.home_outlined, () {}, active: true),
              _nav('Mis niños', Icons.groups_2_outlined, _patients),
              _nav('Documentos', Icons.folder_outlined, _documents),
              _nav('Mi perfil', Icons.person_outline, _profile),
            ]),
          )),
    );
  }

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

  Widget _nav(String name, IconData icon, VoidCallback onTap,
          {bool active = false}) =>
      Expanded(
          child: InkWell(
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon,
              color: active ? ContigoColors.vino : const Color(0xFF4E4A51)),
          const SizedBox(height: 3),
          ContigoText(name,
              style: TextStyle(
                  fontSize: 11,
                  color: active ? ContigoColors.vino : const Color(0xFF4E4A51),
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
        ]),
      ));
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const ContigoText('Documentos')),
        body: FutureBuilder<dynamic>(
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
