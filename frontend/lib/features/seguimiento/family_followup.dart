import 'package:flutter/material.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import '../documentos/documents_flow.dart';

Map<String, dynamic> followupMap(dynamic value) => value is Map
    ? Map<String, dynamic>.from(value)
    : <String, dynamic>{};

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
  void initState() { super.initState(); _reload(); }
  void _reload() { data = widget.session.api.get('/me/resumen'); if (mounted) setState(() {}); }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: 'Mis solicitudes',
    child: FutureBuilder<dynamic>(future: data, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return ListView(padding: const EdgeInsets.all(18), children: [
          ErrorNotice(snapshot.error.toString()),
          ElevatedButton(onPressed: _reload, child: const Text('Reintentar')),
        ]);
      }
      final info = followupMap(snapshot.data);
      final children = (info['ninos'] as List? ?? [])
          .whereType<Map>().map(followupMap).toList();
      final cases = children.where((c) => c['ultimaSolicitud'] is Map).toList();
      return RefreshIndicator(onRefresh: () async { _reload(); await data; }, child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18), children: [
          const FamilyStepHeader(screen: 30, title: 'Seguimiento de solicitudes',
            subtitle: 'Consulta el estado real del expediente de cada niño.',
            icon: Icons.timeline_rounded),
          const SizedBox(height: 14),
          if (cases.isEmpty) const ContigoPanel(color: ContigoColors.azul,
            child: Text('Todavía no hay solicitudes registradas para consultar.')),
          ...cases.map((c) {
            final request = followupMap(c['ultimaSolicitud']);
            return Card(child: ListTile(
              leading: const CircleAvatar(backgroundColor: ContigoColors.rosa,
                child: Icon(Icons.child_care, color: ContigoColors.vino)),
              title: Text(c['nombreCompleto']?.toString() ?? 'Niño'),
              subtitle: Text('Caso ${request['codigo'] ?? ''}\nEstado: ${request['estadoFamilia'] ?? request['estado'] ?? 'Sin estado'}'),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
                CaseFollowupPage(session: widget.session,
                  requestId: request['id'].toString(),
                  caseCode: request['codigo']?.toString() ?? '',
                  childName: c['nombreCompleto']?.toString() ?? 'Niño'))),
            ));
          }),
        ],
      ));
    }),
  );
}

class CaseFollowupPage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode, childName;
  const CaseFollowupPage({super.key, required this.session,
    required this.requestId, required this.caseCode, required this.childName});
  @override
  State<CaseFollowupPage> createState() => _CaseFollowupPageState();
}

class _CaseFollowupPageState extends State<CaseFollowupPage> {
  late Future<dynamic> data;
  @override
  void initState() { super.initState(); _reload(); }
  void _reload() { data = widget.session.api.get('/solicitudes/${widget.requestId}/seguimiento'); if (mounted) setState(() {}); }

  @override
  Widget build(BuildContext context) => ContigoScaffold(title: 'Seguimiento', child:
    FutureBuilder<dynamic>(future: data, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return ListView(padding: const EdgeInsets.all(18), children: [
        ErrorNotice(snapshot.error.toString()),
        ElevatedButton(onPressed: _reload, child: const Text('Reintentar')),
      ]);
      final info = followupMap(snapshot.data);
      final steps = (info['pasos'] as List? ?? []).whereType<Map>().map(followupMap).toList();
      return RefreshIndicator(onRefresh: () async { _reload(); await data; }, child: ListView(
        physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(18), children: [
        const FamilyStepHeader(screen: 30, title: 'Línea de tiempo',
          subtitle: 'Cada avance corresponde a una actualización del equipo.', icon: Icons.route_outlined),
        const SizedBox(height: 12),
        ContigoPanel(color: ContigoColors.rosa, child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(widget.childName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          Text('Caso ${widget.caseCode} · ${info['estado'] ?? 'Sin estado'}'),
          Text('Ruta: ${info['ruta'] ?? 'Por definir'}') ])),
        const SizedBox(height: 14),
        ...steps.map((s) {
          final status = s['estado']?.toString() ?? 'pendiente';
          final finished = status == 'completado';
          final active = status == 'actual';
          final events = (s['eventos'] as List? ?? []).whereType<Map>().toList();
          return Card(child: Padding(padding: const EdgeInsets.all(14), child: Row(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(finished ? Icons.check_circle : active ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: finished ? ContigoColors.verde : active ? ContigoColors.vino : Colors.grey),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(followupLabel(s['codigo']?.toString() ?? ''),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text(finished ? 'Completado · ${followupDate(s['fecha'])}' :
                  active ? 'En curso' : 'Pendiente'),
                if (s['cita'] is Map) Text('Cita: ${followupMap(s['cita'])['fecha']} · ${followupMap(s['cita'])['hora'] ?? 'Hora por confirmar'}'),
                if (s['resultado'] != null) Text('Resultado: ${s['resultado']}'),
                ...events.map((e) => Text('Información adicional solicitada · ${followupDate(e['fecha'])}',
                  style: const TextStyle(color: ContigoColors.vino))),
              ])),
            ],
          )));
        }),
        const SizedBox(height: 14),
        _action('31 · Mensajes', Icons.chat_bubble_outline,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
            FamilyCommunicationsPage(session: widget.session, requestId: widget.requestId, caseCode: widget.caseCode)))),
        _action('32 · Notificaciones', Icons.notifications_outlined,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
            FamilyNotificationsPage(caseCode: widget.caseCode)))),
        _action('33 · Ayuda y recursos', Icons.help_outline,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
            FamilyHelpPage(session: widget.session)))),
        _action('34 · Corrección de documento', Icons.camera_alt_outlined,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
            FamilyDocumentCorrectionPage(session: widget.session, requestId: widget.requestId)))),
        _action('Detalle del caso', Icons.assignment_outlined,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
            FamilyCaseDetailPage(session: widget.session, requestId: widget.requestId)))),
        _action('Citas y observaciones', Icons.event_note_outlined,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
            CaseAppointmentsPage(steps: steps)))),
      ]));
    }),
  );

  Widget _action(String title, IconData icon, VoidCallback action) => Padding(
    padding: const EdgeInsets.only(bottom: 8), child: Card(child: ListTile(
      leading: Icon(icon, color: ContigoColors.vino), title: Text(title),
      trailing: const Icon(Icons.chevron_right), onTap: action)));
}

class FamilyCommunicationsPage extends StatelessWidget {
  final Session session;
  final String requestId, caseCode;
  const FamilyCommunicationsPage({super.key, required this.session,
    required this.requestId, required this.caseCode});
  @override
  Widget build(BuildContext context) => ContigoScaffold(title: 'Mensajes', child: ListView(
    padding: const EdgeInsets.all(18), children: [
      const FamilyStepHeader(screen: 31, title: 'Mensajes',
        subtitle: 'Aquí aparecerán los avisos y mensajes relacionados con tu solicitud.',
        icon: Icons.chat_bubble_outline),
      const SizedBox(height: 16),
      const ContigoPanel(color: ContigoColors.azul,
        child: Text('Esta función todavía no está disponible. El backend actual no expone endpoints de mensajes o notificaciones para consultar o enviar contenido.')),
      const SizedBox(height: 14), Text('Caso $caseCode'),
      const SizedBox(height: 10),
      const Text('Para conocer los avances actuales, utiliza la línea de tiempo del caso.'),
    ],
  ));
}

class FamilyCaseDetailPage extends StatefulWidget {
  final Session session;
  final String requestId;
  const FamilyCaseDetailPage({super.key, required this.session, required this.requestId});
  @override
  State<FamilyCaseDetailPage> createState() => _FamilyCaseDetailPageState();
}
class _FamilyCaseDetailPageState extends State<FamilyCaseDetailPage> {
  late final Future<dynamic> data = widget.session.api.get('/solicitudes/${widget.requestId}');
  @override
  Widget build(BuildContext context) => ContigoScaffold(title: 'Detalle del caso', child:
    FutureBuilder<dynamic>(future: data, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(18),
        child: ErrorNotice(snapshot.error.toString())));
      final info = followupMap(snapshot.data);
      final sections = (info['secciones'] as List? ?? []).whereType<Map>().toList();
      final documents = (info['documentos'] as List? ?? []).whereType<Map>().toList();
      final missing = (info['faltantes'] as List? ?? []).whereType<Map>().toList();
      return ListView(padding: const EdgeInsets.all(18), children: [
        const FamilyStepHeader(screen: 30, title: 'Detalle del caso',
          subtitle: 'Información registrada y requisitos pendientes.', icon: Icons.description_outlined),
        const SizedBox(height: 12),
        ContigoPanel(color: ContigoColors.rosa, child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text('Caso ${info['codigo'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('Estado: ${info['estado'] ?? 'Sin estado'}'),
          Text('Modalidad: ${info['modalidad'] ?? 'Sin elegir'}')])),
        const SizedBox(height: 14),
        Text('Formulario médico (${sections.length})', style: Theme.of(context).textTheme.titleMedium),
        ...sections.map((s) => ListTile(dense: true,
          leading: const Icon(Icons.medical_information_outlined, color: ContigoColors.vino),
          title: Text(s['titulo']?.toString() ?? s['codigo'].toString()),
          trailing: Text(s['estado']?.toString() ?? ''))),
        Text('Documentos (${documents.length})', style: Theme.of(context).textTheme.titleMedium),
        ...documents.map((d) => ListTile(dense: true,
          leading: const Icon(Icons.folder_outlined),
          title: Text(d['nombre']?.toString() ?? 'Documento'),
          trailing: Text(d['estado']?.toString() ?? ''))),
        const SizedBox(height: 8), Text('Pendientes (${missing.length})', style: Theme.of(context).textTheme.titleMedium),
        if (missing.isEmpty) const Text('No hay faltantes reportados por el servidor.'),
        ...missing.map((m) => ListTile(dense: true,
          leading: const Icon(Icons.info_outline, color: ContigoColors.vino),
          title: Text('${m['tipo'] ?? 'Requisito'}: ${m['codigo'] ?? ''}'),
          subtitle: Text(m['motivo']?.toString() ?? ''))),
      ]);
    }),
  );
}

class CaseAppointmentsPage extends StatelessWidget {
  final List<Map<String, dynamic>> steps;
  const CaseAppointmentsPage({super.key, required this.steps});
  @override
  Widget build(BuildContext context) {
    final appointments = steps.where((p) => p['cita'] is Map).toList();
    return ContigoScaffold(title: 'Citas', child: ListView(padding: const EdgeInsets.all(18), children: [
      const FamilyStepHeader(screen: 30, title: 'Citas y observaciones',
        subtitle: 'Únicamente se muestran citas registradas oficialmente.', icon: Icons.calendar_month_outlined),
      const SizedBox(height: 16),
      if (appointments.isEmpty) const ContigoPanel(color: ContigoColors.amarillo,
        child: Text('Por ahora no hay citas registradas. No significa que tu solicitud haya sido rechazada.')),
      ...appointments.map((s) {
        final appointment = followupMap(s['cita']);
        return Card(child: ListTile(leading: const Icon(Icons.event_available, color: ContigoColors.verde),
          title: Text(followupLabel(s['codigo']?.toString() ?? '')),
          subtitle: Text('Fecha: ${appointment['fecha']}\nHora: ${appointment['hora'] ?? 'Por confirmar'}')));
      }),
      const SizedBox(height: 12),
      const Text('Las observaciones o solicitudes de información adicional se reflejan en el seguimiento del expediente.'),
    ]));
  }
}

class CaseClosurePage extends StatelessWidget {
  final String caseCode, state;
  const CaseClosurePage({super.key, required this.caseCode, required this.state});
  @override
  Widget build(BuildContext context) => ContigoScaffold(title: 'Cierre del caso', child: ListView(
    padding: const EdgeInsets.all(18), children: [
      const FamilyStepHeader(screen: 30, title: 'Estado final del caso',
        subtitle: 'Consulta si el proceso ha terminado.', icon: Icons.fact_check_outlined),
      const SizedBox(height: 14),
      ContigoPanel(color: ContigoColors.rosa, child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text('Caso $caseCode', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('Estado actual: $state')])),
      const SizedBox(height: 14),
      const ContigoPanel(color: ContigoColors.azul,
        child: Text('El cierre del caso lo gestiona el equipo autorizado conforme al proceso de atención. Esta pantalla solo informa: no permite cambiar el estado desde la cuenta familiar.')),
    ],
  ));
}

// Las pantallas 31 a 34 siguen la numeración de los prototipos originales.
// Mensajes y notificaciones quedan informativos hasta que exista una API pública.
class FamilyNotificationsPage extends StatelessWidget {
  final String caseCode;
  const FamilyNotificationsPage({super.key, required this.caseCode});
  @override
  Widget build(BuildContext context) => ContigoScaffold(title: 'Notificaciones',
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const FamilyStepHeader(screen: 32, title: 'Notificaciones',
        subtitle: 'Aquí consultarás los avisos de tu expediente.',
        icon: Icons.notifications_active_outlined),
      const SizedBox(height: 14),
      ContigoPanel(color: ContigoColors.azul,
        child: Text('Caso $caseCode. Por ahora las notificaciones no cuentan con una API de consulta. '
          'Revisa la línea de tiempo para ver el estado confirmado de la solicitud.')),
    ]));
}

class FamilyHelpPage extends StatelessWidget {
  final Session session;
  const FamilyHelpPage({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ContigoScaffold(title: 'Ayuda',
    child: FutureBuilder<dynamic>(
      future: session.api.get('/ayuda/articulos'),
      builder: (context, snapshot) {
        final source = snapshot.data is List
            ? snapshot.data as List
            : (followupMap(snapshot.data)['datos'] as List? ?? []);
        final articles = source.whereType<Map>().toList();
        return ListView(padding: const EdgeInsets.all(18), children: [
          const FamilyStepHeader(screen: 33, title: 'Ayuda y recursos',
            subtitle: 'Encuentra respuestas sobre tu solicitud.', icon: Icons.help_center_outlined),
          const SizedBox(height: 14),
          if (snapshot.connectionState != ConnectionState.done) const LinearProgressIndicator(),
          if (snapshot.hasError) ErrorNotice(snapshot.error.toString()),
          if (snapshot.connectionState == ConnectionState.done &&
              articles.isEmpty && !snapshot.hasError)
            const ContigoPanel(color: ContigoColors.azul,
              child: Text('Todavía no hay artículos de ayuda disponibles.')),
          ...articles.map((article) => Card(child: ExpansionTile(
            title: Text((article['titulo'] ?? article['nombre'] ?? 'Ayuda').toString()),
            children: [Padding(padding: const EdgeInsets.all(14),
              child: Text((article['contenido'] ?? article['resumen'] ?? '').toString()))],
          ))),
        ]);
      }));
}

class FamilyDocumentCorrectionPage extends StatelessWidget {
  final Session session;
  final String requestId;
  const FamilyDocumentCorrectionPage({super.key, required this.session, required this.requestId});
  @override
  Widget build(BuildContext context) => ContigoScaffold(title: 'Corregir documento',
    child: FutureBuilder<dynamic>(future: session.api.get('/solicitudes/$requestId/documentos'),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return Center(child: ErrorNotice(snapshot.error.toString()));
        final info = followupMap(snapshot.data);
        final docs = (info['requisitos'] as List? ?? []).whereType<Map>()
            .map(followupMap).where((r) => r['correccion'] != null ||
              r['estado'] == 'RECHAZADO').toList();
        return ListView(padding: const EdgeInsets.all(18), children: [
          const FamilyStepHeader(screen: 34, title: 'Corrección de documento',
            subtitle: 'Consulta los documentos que requieren una nueva fotografía.',
            icon: Icons.camera_alt_outlined),
          const SizedBox(height: 14),
          if (docs.isEmpty) const ContigoPanel(color: ContigoColors.verde,
            child: Text('No hay solicitudes de nueva captura registradas.')),
          ...docs.map((doc) {
            final type = followupMap(doc['tipoDocumento']);
            final correction = followupMap(doc['correccion']);
            return Card(child: ListTile(
              title: Text((type['nombre'] ?? type['codigo'] ?? 'Documento').toString()),
              subtitle: Text((correction['motivo'] ?? correction['detalle'] ??
                'Se requiere reemplazar la captura.').toString()),
              trailing: const Icon(Icons.info_outline),
            ));
          }),
          const SizedBox(height: 10),
          const ContigoPanel(color: ContigoColors.azul,
            child: Text('Para reemplazar las páginas, entra al módulo Documentos y captura una nueva versión.')),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
              DocumentsFlowPage(session: session, requestId: requestId, caseCode: ''))),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Ir a documentos')), 
        ]);
      }));
}
