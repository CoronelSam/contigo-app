import '../../core/api/api_client.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/i18n/family_status.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/family_prototype_shell.dart';
import '../medico/medical_flow.dart';
import '../documentos/documents_flow.dart';
import 'request_lifecycle.dart';
import 'open_request_repository.dart';

class NewRequestPage extends StatefulWidget {
  final Session session;
  final String patientId;
  final String patientName;
  final String? existingRequestId;
  final String? existingCode;
  const NewRequestPage(
      {super.key,
      required this.session,
      required this.patientId,
      required this.patientName,
      this.existingRequestId,
      this.existingCode});
  @override
  State<NewRequestPage> createState() => _NewRequestPageState();
}

class _NewRequestPageState extends State<NewRequestPage> {
  String? id, code, selected, status, error;
  bool saving = false, loading = false;
  String? loadedMode;
  late final Future<String?> patientPhotoUrl;

  bool get canEdit => canChangeRequestMode(status);

  @override
  void initState() {
    super.initState();
    patientPhotoUrl = _fetchPatientPhoto();
    id = widget.existingRequestId;
    code = widget.existingCode;
    if (id != null) _loadExisting();
  }

  Future<String?> _fetchPatientPhoto() async {
    try {
      final child =
          await widget.session.api.get('/pacientes/${widget.patientId}');
      if (child is! Map) return null;
      final photoId = child['fotoArchivoId']?.toString();
      if (photoId == null || photoId.isEmpty) return null;
      final signed = await widget.session.api.get('/archivos/$photoId/url');
      if (signed is Map) return signed['url']?.toString();
    } catch (_) {
      // El expediente debe seguir siendo utilizable si la foto no está disponible.
    }
    return null;
  }

  Future<void> _loadExisting() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await widget.session.api.get('/solicitudes/$id');
      if (!mounted) return;
      if (data is Map) {
        setState(() {
          status = data['estado']?.toString();
          code = data['codigo']?.toString() ?? code;
          final saved = data['modalidad']?.toString();
          selected = saved == 'app' || saved == 'fotos' ? saved : null;
          loadedMode = selected;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _create() async {
    if (id != null || saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = await widget.session.api
          .post('/solicitudes', {'pacienteId': widget.patientId});
      if (!mounted) return;
      setState(() {
        id = (result as Map)['id']?.toString();
        code = result['codigo']?.toString();
        status = result['estado']?.toString() ?? 'BORRADOR';
      });
    } catch (e) {
      if (!mounted) return;
      if (e is! ApiException || e.status != 409) {
        setState(() => error = e.toString());
        return;
      }
      // El servidor es la autoridad para prevenir solicitudes duplicadas.
      // Recuperamos su expediente abierto en vez de dejar a la familia bloqueada.
      try {
        final existing = await OpenRequestRepository(widget.session)
            .forPatient(widget.patientId);
        if (!mounted) return;
        if (existing != null && existing['id'] != null) {
          setState(() {
            id = existing['id'].toString();
            code = existing['codigo']?.toString();
            error = null;
          });
          await _loadExisting();
        } else {
          setState(() => error = e.toString());
        }
      } catch (_) {
        if (mounted) setState(() => error = e.toString());
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _choose() async {
    if (id == null || selected == null || saving) return;
    if (selected == loadedMode) {
      await _continueFlow();
      return;
    }
    if (!canEdit) return;
    if (loadedMode != null && loadedMode != selected) {
      final change = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('¿Cambiar la modalidad?'),
        content: const Text('Vas a cambiar la forma de completar tu solicitud. Revisa tu avance antes de continuar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sí, cambiar')),
        ],
      ));
      if (change != true || !mounted) { setState(() => selected = loadedMode); return; }
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = await widget.session.api
          .put('/solicitudes/$id/modalidad', {'modalidad': selected});
      if (!mounted) return;
      if (result is Map) {
        setState(() {
          status = result['estado']?.toString() ?? 'CAPTURA';
          loadedMode = selected;
        });
      }
      await _continueFlow();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _continueFlow() async {
    if (id == null || selected == null) return;
    if (selected == 'app') {
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => MedicalFlowPage(
                  session: widget.session,
                  requestId: id!,
                  caseCode: code ?? '')));
    } else {
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => DocumentsFlowPage(
                  session: widget.session,
                  requestId: id!,
                  caseCode: code ?? '')));
    }
    if (mounted) _loadExisting();
  }

  @override
  Widget build(BuildContext context) => FamilyPrototypeShell(
        title: id == null ? 'Nueva solicitud de atención' : 'Elegir modalidad',
        child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 15),
            children: [
              if (id == null) ...[
                const ContigoText('Selecciona el niño para crear una solicitud',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: ContigoColors.vinoOscuro)),
                const SizedBox(height: 18),
                _childCard(),
                const SizedBox(height: 18),
                _hint(
                    'Inicia una solicitud de atención para el niño seleccionado. '
                    'Te guiaremos paso a paso para completar la información y los documentos necesarios.'),
                const SizedBox(height: 28),
                FamilyPrimaryButton(
                    label: 'Crear solicitud',
                    onPressed: saving || loading ? null : _create),
              ] else ...[
                const ContigoText('¿Cómo deseas completar tu solicitud?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 22,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        color: ContigoColors.vinoOscuro)),
                const SizedBox(height: 22),
                _choice(
                    'app',
                    'Llenar en la aplicación',
                    'Puedes responder las preguntas paso a paso.',
                    Icons.smartphone_outlined,
                    ContigoColors.rosa),
                const SizedBox(height: 12),
                _choice(
                    'fotos',
                    'Fotografiar formularios llenos',
                    'Puedes capturar formularios escritos a mano para extraer la información.',
                    Icons.photo_camera_outlined,
                    ContigoColors.azul),
                const SizedBox(height: 14),
                _hint('Puedes guardar tu avance y continuar después.'),
                if (code != null) ...[
                  const SizedBox(height: 14),
                  ContigoText('Expediente: $code',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: ContigoColors.vino,
                          fontWeight: FontWeight.w700)),
                ],
                if (!loading && !canEdit) ...[
                  const SizedBox(height: 16),
                  _hint(
                      '${ContigoLanguage.translate('Tu expediente está en estado')} '
                      '${familyStatusLabel(status)}. '
                      '${ContigoLanguage.translate('La modalidad está bloqueada para proteger la solicitud ya enviada.')}'),
                  if (selected != null) ...[
                    const SizedBox(height: 12),
                    FamilyPrimaryButton(
                      label: selected == 'app'
                          ? 'Consultar formulario médico'
                          : 'Consultar documentos',
                      onPressed: saving || loading ? null : _continueFlow,
                    ),
                  ],
                ],
              ],
              if (loading || saving)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: LinearProgressIndicator()),
              if (error != null) ErrorNotice(error!),
            ]),
      );

  Widget _childCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: ContigoColors.amarillo,
            borderRadius: BorderRadius.circular(15)),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                  width: 64,
                  height: 64,
                  child: FutureBuilder<String?>(
                      future: patientPhotoUrl,
                      builder: (context, snapshot) {
                        final url = snapshot.data;
                        if (url == null || url.isEmpty) {
                          return const ColoredBox(
                              color: Colors.white,
                              child: Icon(Icons.child_care,
                                  size: 34, color: ContigoColors.vino));
                        }
                        return Image.network(url,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, trace) =>
                                const ColoredBox(
                                    color: Colors.white,
                                    child: Icon(Icons.child_care,
                                        size: 34, color: ContigoColors.vino)));
                      }))),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                ContigoText(widget.patientName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                const ContigoText('Niño seleccionado'),
              ])),
          const Icon(Icons.radio_button_checked, color: ContigoColors.vino),
        ]),
      );

  Widget _hint(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
        decoration: BoxDecoration(
            color: ContigoColors.lila, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline, color: Color(0xFF594099)),
          const SizedBox(width: 10),
          Expanded(
              child: ContigoText(text, style: const TextStyle(fontSize: 13))),
        ]),
      );

  Widget _choice(String value, String title, String description, IconData icon,
          Color color) =>
      Material(
        color: color,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: saving || loading || (!canEdit && loadedMode != value)
              ? null
              : () async {
                  if (!canEdit) {
                    await _continueFlow();
                    return;
                  }
                  setState(() { selected = value; error = null; });
                  await _choose();
                },
          child: Container(
              padding: const EdgeInsets.all(15),
              constraints: const BoxConstraints(minHeight: 91),
              child: Row(children: [
                Icon(icon,
                    size: 39,
                    color: value == 'app'
                        ? ContigoColors.vino
                        : const Color(0xFF175B9B)),
                const SizedBox(width: 13),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      ContigoText(title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 15)),
                      const SizedBox(height: 3),
                      ContigoText(description,
                          style: const TextStyle(fontSize: 12)),
                    ])),
                if (loadedMode == value) Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Column(children: [const Icon(Icons.check_circle, color: ContigoColors.verde), Text(ContigoLanguage.current.value == 'en' ? 'Current' : 'Actual', style: const TextStyle(fontSize: 11))]))
                else const Icon(Icons.chevron_right_rounded),
              ])),
        ),
      );
}
