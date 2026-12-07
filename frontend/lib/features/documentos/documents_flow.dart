import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/i18n/family_status.dart';
import '../../core/i18n/followup_labels.dart';
import '../familia/widgets/family_prototype_shell.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../medico/medical_flow.dart' show ProfessionalPage, MedicalFlowPage;
import '../medico/professional_rules.dart';
import '../pacientes/family_errors.dart';
import '../seguimiento/family_followup.dart';
import '../seguimiento/followup_data.dart';
import 'document_page_rules.dart';
import 'document_status.dart';

const _uuid = Uuid();

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _maps(dynamic value) =>
    value is List ? value.whereType<Map>().map(_map).toList() : [];

/// Los textos fijos se escriben en español y se traducen al mostrarlos.
/// Nunca pases una cadena con `${...}` a `_tr`: el diccionario no la encontraría.
String _tr(String spanish) => ContigoLanguage.translate(spanish);

/// Reconstruye la pantalla si cambia el idioma, también los textos compuestos.
Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current, builder: (_, _, _) => build());

/// Error en palabras para la familia y en el idioma elegido.
String _errorText(Object error) => error is StateError
    ? _tr(error.message)
    : _tr(familyErrorText(error));

/// Las vistas previas requieren una URL firmada; no se expone el JWT en URLs.
Future<void> _openAuthorizedFile(
    BuildContext context, Session session, String archivoId) async {
  try {
    final result = _map(await session.api.get('/archivos/$archivoId/url'));
    final url = Uri.tryParse(result['url']?.toString() ?? '');
    if (url == null || !{'https', 'http'}.contains(url.scheme)) {
      if (context.mounted) {
        showMessage(context, 'La vista previa no está disponible.');
      }
      return;
    }
    final success = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!success && context.mounted) {
      showMessage(context, 'No se pudo abrir el archivo.');
    }
  } catch (e) {
    if (context.mounted) showMessage(context, _errorText(e));
  }
}

/// Confirmación antes de POST /documentos/:id/cancelar.
Future<bool> _confirmCorrectPages(BuildContext context) async =>
    await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const ContigoText('¿Corregir las páginas?'),
              content: const ContigoText(
                  'La captura volverá a quedar abierta: podrás ordenar, quitar o agregar páginas. '
                  'Las páginas ya subidas se conservan, pero el documento quedará pendiente '
                  'hasta que vuelvas a finalizar la captura.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const ContigoText('No, conservar captura')),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const ContigoText('Sí, corregir páginas')),
              ],
            )) ??
    false;

/// Botones compactos para subir o bajar una página.
List<Widget> _moveButtons(
        {required int index,
        required int count,
        required void Function(int from, int to)? onMove}) =>
    [
      IconButton(
          tooltip: ContigoLanguage.translate('Mover página arriba'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.arrow_upward, color: ContigoColors.vino),
          onPressed: onMove == null || index == 0
              ? null
              : () => onMove(index, index - 1)),
      IconButton(
          tooltip: ContigoLanguage.translate('Mover página abajo'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.arrow_downward, color: ContigoColors.vino),
          onPressed: onMove == null || index >= count - 1
              ? null
              : () => onMove(index, index + 1)),
    ];

class _StageHeading extends StatelessWidget {
  final String title, description;
  final IconData icon;
  const _StageHeading(this.title, this.description,
      {this.icon = Icons.description_outlined});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: ContigoColors.vino, size: 27),
            const SizedBox(width: 10),
            Expanded(
                child: ContigoText(title,
                    style: const TextStyle(
                        color: ContigoColors.vinoOscuro,
                        fontSize: 21,
                        fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 6),
          ContigoText(description),
          const SizedBox(height: 14),
        ],
      );
}

/// 22: requisitos reales del caso, calculados según etapa y ruta del backend.
class DocumentsFlowPage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode;
  const DocumentsFlowPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.caseCode});
  @override
  State<DocumentsFlowPage> createState() => _DocumentsFlowPageState();
}

class _DocumentsFlowPageState extends State<DocumentsFlowPage> {
  Map<String, dynamic>? checklist;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.session.api
          .get('/solicitudes/${widget.requestId}/documentos');
      if (mounted) {
        setState(() {
          checklist = _map(result);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = _errorText(e);
          loading = false;
        });
      }
    }
  }

  Future<void> _open(Map<String, dynamic> requirement) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => DocumentDetailPage(
                session: widget.session,
                requestId: widget.requestId,
                requirement: requirement)));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _maps(checklist?['requisitos']);
    final completed = items.where((r) => r['cumplido'] == true).length;
    final captured = items.where((r) => r['estado']?.toString().toUpperCase() == 'CAPTURADO').length;
    return _localized(() => FamilyPrototypeShell(
        title: 'Documentos',
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                const _StageHeading('Documentos requeridos',
                    'Revisa la lista de documentos que necesitas para completar tu solicitud.',
                    icon: Icons.folder_copy_outlined),
                Text('${_tr('Caso')} ${widget.caseCode}',
                    style: const TextStyle(
                        color: ContigoColors.vinoOscuro,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Text('$captured ${captured == 1 ? _tr('documento capturado') : _tr('documentos capturados')} · '
                    '$completed ${completed == 1 ? _tr('aprobado') : _tr('aprobados')} de ${items.length}'),
                const SizedBox(height: 5),
                LinearProgressIndicator(
                    value: items.isEmpty ? 0 : completed / items.length,
                    minHeight: 7,
                    color: ContigoColors.verde,
                    borderRadius: BorderRadius.circular(8)),
                const SizedBox(height: 12),
                if (loading)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator())),
                if (error != null) ...[
                  ErrorNotice(error!),
                  OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar')),
                ],
                if (!loading && error == null && items.isEmpty)
                  const ContigoPanel(
                      color: ContigoColors.azul,
                      child: ContigoText(
                          'El caso todavía no tiene requisitos documentales asignados.')),
                ...items.asMap().entries.map((entry) {
                  final r = entry.value;
                  final type = _map(r['tipoDocumento']);
                  final status = r['estado']?.toString();
                  final success = r['cumplido'] == true;
                  return Card(
                      child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor: success
                            ? const Color(0xFFE5F7ED)
                            : ContigoColors.rosa,
                        child: Icon(
                            success
                                ? Icons.check_circle
                                : Icons.description_outlined,
                            color: success
                                ? ContigoColors.verde
                                : ContigoColors.vino)),
                    title: Text(
                        '${entry.key + 1}. ${type['nombre'] ?? _tr('Documento')}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text('${_tr(documentStatusLabel(status))} · '
                        '${r['obligatorio'] == true ? _tr('Requerido') : _tr('Opcional')}'
                        '${r['cubiertoPorFormulario'] == true ? ' · ${_tr('Cubierto por formulario')}' : ''}'),
                    trailing: const Icon(Icons.chevron_right,
                        color: ContigoColors.vino),
                    onTap: () => _open(r),
                  ));
                }),
                const SizedBox(height: 12),
                if (checklist != null) ...[
                  OutlinedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Actualizar lista de documentos')),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => SubmissionPage(
                                    session: widget.session,
                                    requestId: widget.requestId,
                                    caseCode: widget.caseCode)));
                        if (mounted) await _load();
                      },
                      icon: const Icon(Icons.arrow_forward),
                      label: const ContigoText('Siguiente · Revisar expediente')),
                ],
              ]),
        )));
  }
}

/// 23: ayuda por tipo desde catálogo oficial, y acceso a la captura.
class DocumentDetailPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final Map<String, dynamic> requirement;
  const DocumentDetailPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.requirement});
  @override
  State<DocumentDetailPage> createState() => _DocumentDetailPageState();
}

class _DocumentDetailPageState extends State<DocumentDetailPage> {
  Map<String, dynamic>? info;
  bool loading = true, correcting = false;
  String? error, correctionError;
  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Reabre la captura (POST /documentos/:id/cancelar) y lleva a la familia a
  /// ordenar, quitar o agregar páginas antes de finalizar de nuevo.
  Future<void> _correctPages(
      Map<String, dynamic> type, Map<String, dynamic> document) async {
    final id = document['id']?.toString();
    if (id == null || correcting) return;
    if (!await _confirmCorrectPages(context) || !mounted) return;
    setState(() {
      correcting = true;
      correctionError = null;
    });
    try {
      await widget.session.api.request('POST', '/documentos/$id/cancelar');
      if (!mounted) return;
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => DocumentCapturePage(
                  session: widget.session,
                  requestId: widget.requestId,
                  documentTypeId: type['id']?.toString() ?? '',
                  documentTypeCode: type['codigo']?.toString() ?? '',
                  title: type['nombre']?.toString() ?? _tr('Documento'),
                  existingId: id)));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => correctionError = documentPageErrorText(e));
    } finally {
      if (mounted) setState(() => correcting = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final id = _map(widget.requirement['tipoDocumento'])['id'];
      final result = await widget.session.api.get('/tipos-documento/$id');
      if (mounted) {
        setState(() {
          info = _map(result);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = _errorText(e);
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = info ?? _map(widget.requirement['tipoDocumento']);
    final status = widget.requirement['estado']?.toString();
    final current = _map(widget.requirement['documento']);
    return _localized(() => FamilyPrototypeShell(
        title: 'Detalle del documento',
        child: ListView(padding: const EdgeInsets.all(18), children: [
          const _StageHeading('Detalle del documento',
              'Consulta cómo preparar y fotografiar este documento.',
              icon: Icons.article_outlined),
          ContigoPanel(
              color: ContigoColors.rosa,
              child: Row(children: [
                const Icon(Icons.description_outlined,
                    color: ContigoColors.vino),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(type['nombre']?.toString() ?? _tr('Documento'),
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                      ContigoText(documentStatusLabel(status)),
                    ])),
              ])),
          const SizedBox(height: 14),
          const ContigoText('¿Para qué sirve?',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(type['paraQueSirve']?.toString() ??
              _tr('Consulta las indicaciones del documento en el catálogo.')),
          const SizedBox(height: 14),
          const ContigoText('¿Cómo fotografiarlo?',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 7),
          for (final tip in [
            _tr('Buena iluminación'),
            _tr('Toda la hoja visible'),
            _tr('Evita sombras')
          ])
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  const Icon(Icons.check_circle,
                      size: 18, color: ContigoColors.verde),
                  const SizedBox(width: 8),
                  Text(tip)
                ])),
          if ((type['comoFotografiar']?.toString() ?? '').isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(type['comoFotografiar'].toString())),
          if (loading) const LinearProgressIndicator(),
          if (error != null) ...[
            ErrorNotice(error!),
            TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const ContigoText('Reintentar ayuda')),
          ],
          const SizedBox(height: 18),
          if (!mayCaptureDocument(status))
            const ContigoPanel(
                color: ContigoColors.azul,
                child: ContigoText(
                    'Documento validado. Para sustituirlo se requiere autorización del coordinador.')),
          if (mayCaptureDocument(status)) ...[
            ElevatedButton.icon(
              onPressed: loading
                  ? null
                  : () async {
                      await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => DocumentCapturePage(
                                  session: widget.session,
                                  requestId: widget.requestId,
                                  documentTypeId: type['id']?.toString() ?? '',
                                  documentTypeCode:
                                      type['codigo']?.toString() ?? '',
                                  title:
                                      type['nombre']?.toString() ?? _tr('Documento'),
                                  existingId:
                                      status == 'FALTA' && current.isNotEmpty
                                          ? current['id']?.toString()
                                          : null)));
                      if (context.mounted) Navigator.pop(context);
                    },
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(current.isNotEmpty
                  ? _tr('Continuar o repetir captura')
                  : _tr('Tomar foto o seleccionar archivo')),
            ),
            const SizedBox(height: 8),
          ],
          if (status == 'CAPTURADO' &&
              canCancelCapture(
                  current['estado']?.toString(), ocrStateOf(current))) ...[
            OutlinedButton.icon(
                key: const ValueKey('correct_pages'),
                onPressed:
                    loading || correcting ? null : () => _correctPages(type, current),
                icon: const Icon(Icons.edit_note_outlined),
                label: const ContigoText('Corregir páginas')),
            const ContigoText(
                'Ordena, quita o agrega páginas de esta captura mientras todavía no se procesa.',
                style: TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
          ],
          if (correcting) const LinearProgressIndicator(),
          if (correctionError != null) ErrorNotice(correctionError!),
          OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const ContigoText('Atrás')),
        ])));
  }
}

class _LocalPage {
  final Uint8List bytes;
  final String filename, mime, key;
  const _LocalPage(this.bytes, this.filename, this.mime, this.key);
}

/// 24–27: captura, revisión previa, carga multipart y recepción.
/// OCR: lo inicia el servidor al finalizar; su revisión es tarea del personal.
class DocumentCapturePage extends StatefulWidget {
  final Session session;
  final String requestId, documentTypeId, documentTypeCode, title;
  final String? existingId;

  /// Solo voluntario asignado/coordinador puede crear capturas en jornada.
  final String origin;
  const DocumentCapturePage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.documentTypeId,
      required this.documentTypeCode,
      required this.title,
      this.existingId,
      this.origin = 'app'});
  @override
  State<DocumentCapturePage> createState() => _DocumentCapturePageState();
}

class _DocumentCapturePageState extends State<DocumentCapturePage> {
  final ImagePicker _picker = ImagePicker();
  final List<_LocalPage> _local = [];
  List<Map<String, dynamic>> _remote = [];
  String? _docId, _error, _phase;
  bool _working = false,
      _loading = false,
      _finished = false,
      _allowExit = false;
  String? _ocrStatus;

  /// Estado del documento en el servidor y si es la versión vigente.
  String? _docState;
  bool _current = true;
  int _uploaded = 0;
  final String _createKey = _uuid.v4();

  @override
  void initState() {
    super.initState();
    _docId = widget.existingId;
    if (_docId != null) _loadRemote();
  }

  Future<void> _loadRemote() async {
    if (_docId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = _map(await widget.session.api.get('/documentos/$_docId'));
      if (mounted) {
        setState(() {
          _remote = _maps(detail['paginas']);
          _finished = detail['estado'] != 'FALTA';
          _ocrStatus = _map(detail['extraccion'])['estado']?.toString();
          _docState = detail['estado']?.toString();
          _current = detail['vigente'] != false;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _errorText(e);
          _loading = false;
        });
      }
    }
  }

  Future<void> _take(ImageSource source) async {
    if (_working || _finished) return;
    try {
      final photo = await _picker.pickImage(
          source: source, maxWidth: 2200, imageQuality: 85);
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (bytes.lengthInBytes > 10 * 1024 * 1024) {
        if (mounted) setState(() => _error = _tr('La imagen supera 10 MB.'));
        return;
      }
      final lower = photo.name.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      if (mounted) {
        setState(() {
          _local.add(_LocalPage(bytes, photo.name, mime, _uuid.v4()));
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _errorText(e));
    }
  }

  Future<void> _chooseFile() async {
    if (_working || _finished) return;
    try {
      final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf']);
      if (file == null) return;
      // length() da null si no puede leer el tamaño; entonces se mide al leer.
      const maxBytes = 10 * 1024 * 1024;
      final size = await file.length();
      if (size != null && size > maxBytes) {
        if (mounted) setState(() => _error = _tr('El archivo supera 10 MB.'));
        return;
      }
      final bytes = await file.readAsBytes();
      if (size == null && bytes.length > maxBytes) {
        if (mounted) setState(() => _error = _tr('El archivo supera 10 MB.'));
        return;
      }
      final mime = switch (file.extension?.toLowerCase()) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'pdf' => 'application/pdf',
        _ => 'image/jpeg',
      };
      if (mounted) {
        setState(() {
          _local.add(_LocalPage(bytes, file.name, mime, _uuid.v4()));
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _errorText(e));
    }
  }

  Future<bool> _confirmLeave() async {
    if (_working) return false;
    if (_local.length <= _uploaded || _finished) return true;
    return await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                  title: const ContigoText('Captura sin guardar'),
                  content: const ContigoText(
                      'Las páginas que todavía no subiste se perderán si regresas. '
                      'Las páginas enviadas al servidor se conservarán.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const ContigoText('Seguir aquí')),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const ContigoText('Salir')),
                  ],
                )) ??
        false;
  }

  Future<void> _removeRemote(Map<String, dynamic> page) async {
    if (_docId == null || _finished || _working) return;
    final id = page['id']?.toString();
    if (id == null) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await widget.session.api.delete('/documentos/$_docId/paginas/$id');
      await _loadRemote();
    } catch (e) {
      if (mounted) setState(() => _error = _errorText(e));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// PUT /documentos/:id/paginas/orden con todas las páginas en el orden nuevo.
  Future<void> _moveRemote(int from, int to) async {
    if (_docId == null ||
        _working ||
        !canReorderPages(_docState, _remote.length, current: _current)) {
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final result = _map(await widget.session.api.put(
          '/documentos/$_docId/paginas/orden',
          pageOrderPayload(_remote, from, to)));
      if (mounted) {
        setState(() {
          _remote = _maps(result['paginas']);
          _docState = result['estado']?.toString() ?? _docState;
        });
      }
    } catch (e) {
      // Se recarga primero: _loadRemote limpia el error anterior.
      final message = documentPageErrorText(e);
      await _loadRemote();
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// Las páginas que aún no se suben se ordenan en el teléfono.
  void _moveLocal(int from, int to) {
    if (_working || from < _uploaded || to < _uploaded) return;
    setState(() {
      final moved = movedItem(_local, from, to);
      _local
        ..clear()
        ..addAll(moved);
    });
  }

  /// POST /documentos/:id/cancelar: la captura vuelve a FALTA y se puede
  /// corregir aquí mismo. Si el OCR ya terminó, el backend responde 409.
  Future<void> _correctPages() async {
    if (_docId == null ||
        _working ||
        !canCancelCapture(_docState, _ocrStatus, current: _current)) {
      return;
    }
    if (!await _confirmCorrectPages(context) || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final result = _map(await widget.session.api
          .request('POST', '/documentos/$_docId/cancelar'));
      if (mounted) {
        setState(() {
          _remote = _maps(result['paginas']);
          _docState = result['estado']?.toString();
          _ocrStatus = ocrStateOf(result);
          _finished = _docState != 'FALTA';
          _local.clear();
          _uploaded = 0;
          _phase = null;
        });
      }
    } catch (e) {
      // Se recarga primero: _loadRemote limpia el error anterior.
      final message = documentPageErrorText(e);
      await _loadRemote();
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _upload() async {
    if (_working || _finished || _local.length == _uploaded && _remote.isEmpty) {
      return;
    }
    setState(() {
      _working = true;
      _error = null;
      _phase = _tr('Preparando documento');
    });
    try {
      if (_docId == null) {
        final created = _map(await widget.session.api.request(
            'POST', '/solicitudes/${widget.requestId}/documentos', headers: {
          'Idempotency-Key': _createKey
        }, data: {
          'tipoDocumentoId': widget.documentTypeId,
          'origen': widget.origin
        }));
        _docId = created['id']?.toString();
        if (_docId == null || _docId!.isEmpty) {
          throw StateError('El servidor no devolvió el documento.');
        }
      }
      for (var i = _uploaded; i < _local.length; i++) {
        if (mounted) {
          setState(
              () => _phase =
                  '${_tr('Subiendo página')} ${i + 1} ${_tr('de')} ${_local.length}');
        }
        final page = _local[i];
        await widget.session.api.uploadPage('/documentos/$_docId/paginas',
            page.bytes, page.filename, page.mime, page.key);
        _uploaded = i + 1;
      }
      if (mounted) setState(() => _phase = _tr('Procesando documento'));
      final detail = _map(await widget.session.api.get('/documentos/$_docId'));
      final pages = _maps(detail['paginas']);
      if (pages.isEmpty) throw StateError('El documento no tiene páginas.');
      if (detail['estado'] == 'FALTA') {
        await widget.session.api.post('/documentos/$_docId/finalizar',
            {'paginasDeclaradas': pages.length});
      }
      if (widget.origin == 'app' &&
          widget.documentTypeCode == 'certificacion_medica') {
        await widget.session.api.put(
            '/solicitudes/${widget.requestId}/profesional-salud',
            {'documentoCertificacionId': _docId});
      }
      if (mounted) {
        setState(() {
          _remote = pages;
          _finished = true;
          _phase = _tr('Captura recibida · pendiente de revisión');
        });
      }
      await _loadRemote();
    } catch (e) {
      if (mounted) {
        setState(() => _error =
            '${_errorText(e)}. ${_tr('Puedes volver a intentar sin perder las páginas subidas.')}');
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Widget _thumbnail(_LocalPage page) => page.mime.startsWith('image/')
      ? ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(page.bytes,
              width: 70, height: 88, fit: BoxFit.cover))
      : const SizedBox(
          width: 70,
          height: 88,
          child:
              Icon(Icons.picture_as_pdf, size: 36, color: ContigoColors.vino));

  void _preview(_LocalPage page) {
    showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
              child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(page.filename,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      if (page.mime.startsWith('image/'))
                        ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 380),
                            child: InteractiveViewer(
                                child: Image.memory(page.bytes)))
                      else
                        const Padding(
                            padding: EdgeInsets.all(20),
                            child: ContigoText(
                                'PDF seleccionado. Se conservará el archivo original '
                                'al subirlo.')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const ContigoText('Cerrar')),
                    ],
                  )),
            ));
  }

  @override
  Widget build(BuildContext context) {
    final pending = _local.length - _uploaded;
    return PopScope(
        canPop: _allowExit || (!_working && (pending == 0 || _finished)),
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop || _working) return;
          if (await _confirmLeave() && context.mounted) {
            setState(() => _allowExit = true);
            Navigator.pop(context);
          }
        },
        child: _localized(() => ContigoScaffold(
            title: _finished ? 'Captura recibida' : 'Capturar documento',
            child: ListView(padding: const EdgeInsets.all(18), children: [
              if (!_finished) ...[
                _StageHeading(
                    widget.origin == 'jornada'
                        ? _tr('Captura en jornada')
                        : _tr('Capturar documento'),
                    widget.title,
                    icon: Icons.document_scanner_outlined),
                const ContigoPanel(
                    color: ContigoColors.azul,
                    child: ContigoText(
                        'Buena iluminación · Toda la hoja visible · Evita sombras')),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                    onPressed:
                        _working ? null : () => _take(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const ContigoText('Tomar foto')),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                    onPressed:
                        _working ? null : () => _take(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const ContigoText('Galería')),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                    onPressed: _working ? null : _chooseFile,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const ContigoText('Seleccionar imagen o PDF')),
                const SizedBox(height: 20),
                _StageHeading('Páginas capturadas',
                    'Revisa que estén completas y legibles antes de continuar.',
                    icon: Icons.collections_outlined),
              ] else ...[
                const SizedBox(height: 24),
                const Center(
                    child: Icon(Icons.task_alt_rounded,
                        size: 100, color: ContigoColors.verde)),
                const SizedBox(height: 12),
                const Center(
                    child: ContigoText('Captura recibida',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: ContigoColors.vinoOscuro))),
                const SizedBox(height: 12),
                const ContigoPanel(
                    color: Color(0xFFE6F7ED),
                    child: ContigoText('Documento capturado correctamente. '
                        'El procesamiento OCR se realiza en el servidor. '
                        'Una persona revisará la información antes de validarla.')),
                const SizedBox(height: 10),
                ContigoText(ocrStatusText(_ocrStatus), textAlign: TextAlign.center),
                TextButton.icon(
                    onPressed: _loading ? null : _loadRemote,
                    icon: const Icon(Icons.refresh),
                    label: const ContigoText('Actualizar procesamiento')),
                if (canCancelCapture(_docState, _ocrStatus,
                    current: _current)) ...[
                  OutlinedButton.icon(
                      key: const ValueKey('correct_pages_capture'),
                      onPressed: _working || _loading ? null : _correctPages,
                      icon: const Icon(Icons.edit_note_outlined),
                      label: const ContigoText('Corregir páginas')),
                  const ContigoText(
                      'Si una página quedó en otro orden o falta alguna, puedes corregirla mientras todavía no se procesa.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12)),
                ] else if (_docState == 'CAPTURADO')
                  const ContigoText(
                      'Este documento ya se procesó. Para cambiar sus páginas, vuelve a la lista de documentos y repite la captura.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12)),
              ],
              if (_loading) const LinearProgressIndicator(),
              if (_remote.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('${_tr('Páginas en el servidor')}: ${_remote.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                if (!_finished &&
                    canReorderPages(_docState, _remote.length,
                        current: _current))
                  const ContigoText(
                      'Usa las flechas para cambiar el orden de las páginas.',
                      style: TextStyle(fontSize: 12)),
                ..._remote.asMap().entries.map((entry) {
                  final page = entry.value;
                  return Card(
                      child: ListTile(
                    leading: const Icon(Icons.check_circle,
                        color: ContigoColors.verde),
                    title: Text('${_tr('Página')} ${page['orden'] ?? ''}'),
                    subtitle: const ContigoText('Guardada en el expediente'),
                    onTap: page['archivoId'] == null
                        ? null
                        : () => _openAuthorizedFile(context, widget.session,
                            page['archivoId'].toString()),
                    trailing: !_finished && !_working
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            if (canReorderPages(_docState, _remote.length,
                                current: _current))
                              ..._moveButtons(
                                  index: entry.key,
                                  count: _remote.length,
                                  onMove: _moveRemote),
                            IconButton(
                                tooltip: _tr('Eliminar página del servidor'),
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline,
                                    color: ContigoColors.vino),
                                onPressed: () => _removeRemote(page)),
                          ])
                        : const Icon(Icons.open_in_new),
                  ));
                }),
                if (!_finished && _docState == 'FALTA')
                  const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: ContigoPanel(
                          color: ContigoColors.amarillo,
                          child: ContigoText(
                              'Estas páginas ya están guardadas, pero el documento seguirá pendiente '
                              'hasta que pulses «Subir páginas y finalizar captura».'))),
              ],
              if (!_finished) ...[
                ..._local.asMap().entries.map((entry) => Card(
                        child: ListTile(
                      leading: _thumbnail(entry.value),
                      title: Text('${_tr('Página')} ${entry.key + 1}'),
                      subtitle: Text(
                          entry.key < _uploaded
                              ? _tr('Subida al servidor')
                              : entry.value.filename,
                          maxLines: 2),
                      onTap: () => _preview(entry.value),
                      trailing: entry.key < _uploaded
                          ? const Icon(Icons.check_circle,
                              color: ContigoColors.verde)
                          : Row(mainAxisSize: MainAxisSize.min, children: [
                              if (pending >= 2)
                                ..._moveButtons(
                                    index: entry.key - _uploaded,
                                    count: pending,
                                    onMove: _working
                                        ? null
                                        : (from, to) => _moveLocal(
                                            from + _uploaded, to + _uploaded)),
                              IconButton(
                                  tooltip: _tr('Eliminar página'),
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.delete_outline,
                                      color: ContigoColors.vino),
                                  onPressed: _working
                                      ? null
                                      : () => setState(
                                          () => _local.removeAt(entry.key))),
                            ]),
                    ))),
                if (_local.isEmpty && _remote.isEmpty)
                  const ContigoPanel(
                      color: ContigoColors.amarillo,
                      child:
                          ContigoText('Agrega al menos una página para continuar.')),
              ],
              if (_phase != null) ...[
                const SizedBox(height: 12),
                ContigoPanel(
                    color: ContigoColors.amarillo, child: ContigoText(_phase!)),
              ],
              if (_working) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
                const ContigoText(
                    'No cierres esta pantalla mientras se envía el archivo.'),
              ],
              if (_error != null) ...[
                ErrorNotice(_error!),
                if (_docId != null)
                  TextButton.icon(
                      onPressed: _working ? null : _loadRemote,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Consultar páginas en el servidor')),
              ],
              const SizedBox(height: 14),
              if (!_finished)
                ElevatedButton.icon(
                  onPressed:
                      _working || _loading || (pending == 0 && _remote.isEmpty)
                          ? null
                          : _upload,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const ContigoText('Subir páginas y finalizar captura'),
                )
              else
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_forward),
                  label: const ContigoText('Continuar'),
                ),
            ]))));
  }
}

/// 28–29: resumen real, envío idempotente y seguimiento del caso.
class SubmissionPage extends StatefulWidget {
  final Session session;
  final String requestId, caseCode;
  const SubmissionPage(
      {super.key,
      required this.session,
      required this.requestId,
      required this.caseCode});
  @override
  State<SubmissionPage> createState() => _SubmissionPageState();
}

class _SubmissionPageState extends State<SubmissionPage> {
  Map<String, dynamic>? _data;
  Map<String, dynamic>? _guardian;
  String? _error;
  bool _loading = true, _sending = false, _sent = false;

  /// INFO_ADICIONAL con una corrección abierta de `profesional_salud`.
  bool _professionalCorrection = false;
  final String _sendKey = _uuid.v4();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = _map(
          await widget.session.api.get('/solicitudes/${widget.requestId}'));
      Map<String, dynamic>? guardian;
      final patientId = _map(response['paciente'])['id']?.toString();
      if (patientId != null) {
        try {
          final patient =
              _map(await widget.session.api.get('/pacientes/$patientId'));
          final guardians = _maps(patient['tutores']);
          for (final tutor in guardians) {
            if (tutor['esResponsableLegal'] == true) {
              guardian = tutor;
              break;
            }
          }
        } catch (_) {/* El resumen sigue disponible sin este detalle. */}
      }
      var professionalCorrection = false;
      if (response['estado'] == 'INFO_ADICIONAL') {
        try {
          professionalCorrection = professionalCorrectionOpen(await widget
              .session.api
              .get('/solicitudes/${widget.requestId}/correcciones?estado=abierta'));
        } catch (_) {/* Sin la lista se muestra el aviso de Mensajes. */}
      }
      if (mounted) {
        setState(() {
          _guardian = guardian;
          _professionalCorrection = professionalCorrection;
          _data = response;
          _sent = response['estado'] == 'EN_REVISION';
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _errorText(e);
          _loading = false;
        });
      }
    }
  }

  /// F2: abre la pantalla 19 para completar al profesional antes de enviar.
  /// Con `correction`, la familia responde a la corrección de
  /// `profesional_salud`: se guarda aunque no cambie nada para resolverla.
  Future<void> _completeProfessional({bool correction = false}) async {
    var saved = false;
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (route) => ProfessionalPage(
                session: widget.session,
                requestId: widget.requestId,
                alwaysSave: correction,
                onNext: () {
                  saved = true;
                  Navigator.pop(route);
                },
                onBack: () => Navigator.pop(route))));
    if (!mounted) return;
    await _load();
    if (correction && saved && mounted) {
      // La corrección se resuelve justo después del guardado; no se vuelve a
      // ofrecer aunque la lista todavía no lo refleje.
      setState(() => _professionalCorrection = false);
      showMessage(context, 'Datos del profesional enviados al Equipo CONTIGO.');
    }
  }

  Future<void> _send() async {
    if (_sending || _sent || _data == null) return;
    if (professionalBlocksSubmission(_data)) return;
    if (!canSubmitRequest(_data?['estado']?.toString())) return;
    final pending = _maps(_data?['faltantes']);
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Enviar a revisión?'),
        content: Text(pending.isEmpty
          ? 'Después de enviar no podrás cambiar la información, salvo que el equipo te lo solicite. ¿Deseas enviar?'
          : 'Tu expediente tiene ${pending.length} requisitos pendientes. El equipo puede recibirlo así y solicitarte información adicional. Después de enviar no podrás editarlo libremente. ¿Deseas enviarlo?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Seguir editando')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sí, enviar')),
        ],
      ),
    );
    if (confirmation != true || !mounted) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.session.api.request(
          'POST', '/solicitudes/${widget.requestId}/enviar',
          headers: {'Idempotency-Key': _sendKey});
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      // El envío podría haberse confirmado mientras se perdió la conexión.
      try {
        final current = _map(
            await widget.session.api.get('/solicitudes/${widget.requestId}'));
        if (mounted) {
          setState(() {
            _data = current;
            _sent = current['estado'] == 'EN_REVISION';
          });
        }
      } catch (_) {/* conservar el error original */}
      if (mounted && !_sent) setState(() => _error = _errorText(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = _maps(_data?['secciones']);
    final docs = _maps(_data?['documentos']);
    final missing = _maps(_data?['faltantes']);
    final professional = _map(_data?['profesional']);
    final professionalBlocks = professionalBlocksSubmission(_data);
    final professionalIncomplete = professional['obligatorio'] == true &&
        missingProfessionalFields(professional).isNotEmpty;
    final child = _map(_data?['paciente']);
    final code = _data?['codigo']?.toString() ?? widget.caseCode;
    return _localized(() => FamilyPrototypeShell(
        title: _sent ? 'Envío confirmado' : 'Resumen del expediente',
        child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  if (!_sent) ...[
                    const _StageHeading('Resumen del expediente',
                        'Revisa la información y el estado de tu solicitud antes de enviarla a revisión.',
                        icon: Icons.fact_check_outlined),
                    if (_loading)
                      const Center(child: CircularProgressIndicator()),
                    if (_data != null) ...[
                      ContigoPanel(
                          color: ContigoColors.rosa,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    child['nombreCompleto']?.toString() ??
                                        _tr('Niño o niña'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: ContigoColors.vinoOscuro,
                                        fontSize: 17)),
                                Text('${_tr('Caso')}: $code'),
                              ])),
                      if (_guardian != null) ...[
                        const SizedBox(height: 10),
                        ContigoPanel(
                            color: ContigoColors.rosa,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const ContigoText('Responsable legal',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: ContigoColors.vinoOscuro)),
                                  Text(
                                      '${_guardian!['nombres'] ?? ''} ${_guardian!['apellidos'] ?? ''}'),
                                  Text(
                                      '${familyRelationshipLabel(_guardian!['parentesco'])} · ${familyPhoneLabel(_guardian!['telefono'])}'),
                                ])),
                      ],
                      const SizedBox(height: 16),
                      const ContigoText('Estado de las secciones',
                          style: TextStyle(
                              color: ContigoColors.vinoOscuro,
                              fontWeight: FontWeight.bold,
                              fontSize: 17)),
                      for (final s in sections)
                        ListTile(
                          leading: Icon(
                              s['estado'] == 'completa'
                                  ? Icons.check_circle
                                  : Icons.error_outline,
                              color: s['estado'] == 'completa'
                                  ? ContigoColors.verde
                                  : Colors.orange),
                          title: Text(s['titulo']?.toString() ??
                              s['codigo']?.toString() ??
                              ''),
                          trailing: Text(_tr(followupSectionStatus(s['estado']))),
                        ),
                      const SizedBox(height: 10),
                      const ContigoText('Documentos',
                          style: TextStyle(
                              color: ContigoColors.vinoOscuro,
                              fontWeight: FontWeight.bold,
                              fontSize: 17)),
                      for (final d in docs)
                        ListTile(
                          leading: Icon(
                              d['cumplido'] == true
                                  ? Icons.check_circle
                                  : Icons.error_outline,
                              color: d['cumplido'] == true
                                  ? ContigoColors.verde
                                  : Colors.orange),
                          title: Text(d['nombre']?.toString() ?? ''),
                          subtitle: ContigoText(
                              documentStatusLabel(d['estado']?.toString())),
                        ),
                      const SizedBox(height: 10),
                      if (missing.isNotEmpty)
                        ContigoPanel(
                            color: ContigoColors.amarillo,
                            child: Text(
                                '${_tr('Elementos pendientes')}: ${missing.length}. '
                                'El servidor permite enviar con pendientes, pero el equipo podrá pedirte información adicional después.')),
                      for (final m in missing)
                        Text('• ${familyPendingLabel(m, sections: sections, documents: docs)}: '
                            '${_tr(followupMissingReason(m['motivo']))}'),
                      if (professionalBlocks) ...[
                        const SizedBox(height: 10),
                        const ContigoPanel(
                            key: ValueKey('professional_required'),
                            color: ContigoColors.rosa,
                            child: ContigoText(
                                'Faltan datos del profesional de salud: nombre, especialidad o teléfono. '
                                'Complétalos antes de enviar; después del envío solo podrás cambiarlos si el Equipo CONTIGO te lo pide.',
                                style: TextStyle(
                                    color: ContigoColors.vinoOscuro,
                                    fontWeight: FontWeight.w600))),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                            onPressed: _sending || _loading
                                ? null
                                : _completeProfessional,
                            icon: const Icon(Icons.medical_services_outlined),
                            label: const ContigoText(
                                'Completar datos del profesional')),
                      ] else if (_professionalCorrection) ...[
                        const SizedBox(height: 10),
                        const ContigoPanel(
                            key: ValueKey('professional_correction'),
                            color: ContigoColors.rosa,
                            child: ContigoText(
                                'El Equipo CONTIGO pidió corregir los datos del profesional de salud. '
                                'Revísalos y guárdalos para avisarle.',
                                style: TextStyle(
                                    color: ContigoColors.vinoOscuro,
                                    fontWeight: FontWeight.w600))),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                            onPressed: _sending || _loading
                                ? null
                                : () => _completeProfessional(correction: true),
                            icon: const Icon(Icons.medical_services_outlined),
                            label: const ContigoText(
                                'Corregir datos del profesional')),
                      ] else if (professionalIncomplete &&
                          canSubmitRequest(_data?['estado']?.toString()))
                        const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: ContigoPanel(
                                color: ContigoColors.amarillo,
                                child: ContigoText(
                                    'Faltan datos del profesional de salud. Escribe al Equipo CONTIGO en Mensajes para completarlos.'))),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                          onPressed: _sending || _loading ? null : () async {
                            final pendingSection = missing.any((m) =>
                              ['seccion', 'profesional', 'consentimiento'].contains(m['tipo']?.toString()));
                            if (_data?['modalidad'] == 'app' && pendingSection) {
                              await Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalFlowPage(
                                session: widget.session, requestId: widget.requestId, caseCode: code)));
                            } else {
                              await Navigator.push(context, MaterialPageRoute(builder: (_) => DocumentsFlowPage(
                                session: widget.session, requestId: widget.requestId, caseCode: code)));
                            }
                            if (mounted) await _load();
                          },
                          icon: const Icon(Icons.edit_outlined),
                          label: const ContigoText('Completar requisitos pendientes')),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                          onPressed: _sending ? null : () => Navigator.popUntil(context, (route) => route.isFirst),
                          icon: const Icon(Icons.save_outlined),
                          label: const ContigoText('Conservar borrador y salir')),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                          onPressed: _sending ||
                                  _loading ||
                                  professionalBlocks ||
                                  !canSubmitRequest(
                                      _data?['estado']?.toString())
                              ? null
                              : _send,
                          icon: const Icon(Icons.send_outlined),
                          label: const ContigoText('Enviar a revisión')),
                      if (missing.isNotEmpty && canSubmitRequest(_data?['estado']?.toString()))
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text('Puedes enviar el expediente con requisitos pendientes. El equipo podrá solicitarte que los completes.', style: TextStyle(fontSize: 12))),
                      if (!canSubmitRequest(_data?['estado']?.toString()))
                        Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                                '${_tr('Estado actual')}: ${familyStatusLabel(_data?['estadoFamilia'], internalCode: _data?['estado'])}. '
                                '${_tr('Este expediente no permite un nuevo envío.')}')),
                    ],
                  ] else ...[
                    const SizedBox(height: 28),
                    const Center(
                        child: Icon(Icons.mark_email_read_outlined,
                            size: 110, color: ContigoColors.verde)),
                    const SizedBox(height: 18),
                    const Center(
                        child: ContigoText('¡Recibimos tus documentos!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: ContigoColors.vinoOscuro,
                                fontSize: 25,
                                fontWeight: FontWeight.w800))),
                    const SizedBox(height: 14),
                    const ContigoText(
                        'Nuestro equipo revisará la información y te notificará sobre el avance.',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    ContigoPanel(
                        color: ContigoColors.rosa,
                        child: Column(children: [
                          const ContigoText('Código de caso',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(code,
                              style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: ContigoColors.vinoOscuro)),
                        ])),
                    const SizedBox(height: 16),
                    const ContigoPanel(
                        color: ContigoColors.azul,
                        child: ContigoText(
                            'Este envío corresponde a la entrega de tu información '
                            'a CONTIGO. Aún no es la aceptación médica por parte de Shriners.')),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => CaseFollowupPage(
                                    session: widget.session,
                                    requestId: widget.requestId,
                                    caseCode: code,
                                    childName:
                                        child['nombreCompleto']?.toString() ??
                                            _tr('Niño o niña')))),
                        icon: const Icon(Icons.arrow_forward),
                        label: const ContigoText('Ver seguimiento')),
                  ],
                  if (_sending) const LinearProgressIndicator(),
                  if (_error != null) ...[
                    ErrorNotice(_error!),
                    OutlinedButton.icon(
                        onPressed: _loading ? null : _load,
                        icon: const Icon(Icons.refresh),
                        label: const ContigoText('Consultar estado del expediente')),
                  ],
                ]))));
  }
}
