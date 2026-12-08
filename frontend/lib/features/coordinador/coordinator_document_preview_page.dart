import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/widgets/ui.dart';
import '../seguimiento/followup_data.dart';
import 'coordinator_errors.dart';

String _tr(String value) => ContigoLanguage.translate(value);

/// Visualización de solo lectura: no expone los comandos del voluntario.
class CoordinatorDocumentPreviewPage extends StatelessWidget {
  final Session session;
  final String documentId, title;
  const CoordinatorDocumentPreviewPage({
    super.key,
    required this.session,
    required this.documentId,
    required this.title,
  });
  /// Abre la página dentro de la app: las imágenes en un visor con zoom y
  /// los PDF en la vista de navegador integrada, nunca en Safari externo
  /// (un documento médico no debe quedar en el historial del navegador).
  void open(BuildContext context, Map<String, dynamic> page) {
    final fileId = page['archivoId']?.toString();
    if (fileId == null || fileId.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CoordinatorPageViewer(
          session: session,
          fileId: fileId,
          mime: followupString(page['mime']),
          title: '${_tr('Página')} ${page['orden'] ?? ''}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: ContigoLanguage.current,
    builder: (_, __, ___) => ContigoScaffold(
      title: 'Ver documento',
      child: FutureBuilder<dynamic>(
        future: session.api.get('/documentos/$documentId'),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done)
            return const Center(child: CircularProgressIndicator());
          if (snap.hasError)
            return Center(child: ErrorNotice(mensajeDeError(snap.error!)));
          final doc = followupObject(snap.data);
          final pages = followupObjects(doc['paginas']);
          final extraction = followupObject(doc['extraccion']);
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              Text('${_tr('Páginas')}: ${pages.length}'),
              if (pages.isEmpty) Text(_tr('No hay páginas disponibles.')),
              ...pages.map(
                (page) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text('${_tr('Página')} ${page['orden'] ?? ''}'),
                    subtitle: Text(coordinatorMimeLabel(page['mime'])),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: page['archivoId'] == null
                        ? null
                        : () => open(context, page),
                  ),
                ),
              ),
              if (extraction['id'] != null)
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CoordinatorOcrPreviewPage(
                        session: session,
                        extractionId: extraction['id'].toString(),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.text_snippet_outlined),
                  label: Text(_tr('Ver resultados OCR')),
                ),
            ],
          );
        },
      ),
    ),
  );
}

/// Nombre legible del tipo de archivo en lugar del MIME crudo ("image/png").
String coordinatorMimeLabel(Object? mime) {
  final value = (mime ?? '').toString().toLowerCase();
  if (value.contains('pdf')) return _tr('Documento PDF');
  if (value.startsWith('image/')) return _tr('Imagen');
  return _tr('Archivo');
}

/// Visor de una página dentro de la app, con indicador de carga.
class CoordinatorPageViewer extends StatefulWidget {
  final Session session;
  final String fileId, mime, title;
  const CoordinatorPageViewer({
    super.key,
    required this.session,
    required this.fileId,
    required this.mime,
    required this.title,
  });
  @override
  State<CoordinatorPageViewer> createState() => _CoordinatorPageViewerState();
}

class _CoordinatorPageViewerState extends State<CoordinatorPageViewer> {
  late final Future<dynamic> _url = widget.session.api.get(
    '/archivos/${widget.fileId}/url',
  );

  bool get _isPdf => widget.mime.toLowerCase().contains('pdf');

  Future<void> _openPdf(Uri url) async {
    try {
      if (!await launchUrl(url, mode: LaunchMode.inAppBrowserView)) {
        throw StateError('No se pudo abrir el archivo');
      }
    } catch (e) {
      if (mounted) showMessage(context, mensajeDeError(e));
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: widget.title,
    child: FutureBuilder<dynamic>(
      future: _url,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (snap.hasError)
          return Center(child: ErrorNotice(mensajeDeError(snap.error!)));
        final url = Uri.tryParse(
          followupString(followupObject(snap.data)['url']),
        );
        if (url == null || !['http', 'https'].contains(url.scheme))
          return Center(child: ErrorNotice(_tr('No se pudo abrir el archivo')));
        if (_isPdf)
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FilledButton.icon(
                onPressed: () => _openPdf(url),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_tr('Abrir PDF')),
              ),
            ),
          );
        return InteractiveViewer(
          minScale: 0.5,
          maxScale: 5,
          child: Center(
            child: Image.network(
              url.toString(),
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(child: CircularProgressIndicator()),
              errorBuilder: (_, __, ___) =>
                  ErrorNotice(_tr('No se pudo abrir el archivo')),
            ),
          ),
        );
      },
    ),
  );
}

class CoordinatorOcrPreviewPage extends StatelessWidget {
  final Session session;
  final String extractionId;
  const CoordinatorOcrPreviewPage({
    super.key,
    required this.session,
    required this.extractionId,
  });
  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: 'OCR',
    child: FutureBuilder<dynamic>(
      future: session.api.get('/extracciones/$extractionId'),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (snap.hasError)
          return Center(child: ErrorNotice(mensajeDeError(snap.error!)));
        final data = followupObject(snap.data);
        final fields = followupObjects(data['campos']);
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              _tr('Resultados OCR'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (fields.isEmpty) Text(_tr('No hay campos OCR disponibles.')),
            ...fields.map(
              (f) => Card(
                child: ListTile(
                  title: Text(
                    followupString(
                      f['etiqueta'],
                      followupString(f['campo'], _tr('Campo')),
                    ),
                  ),
                  subtitle: Text(
                    followupString(
                      f['valorFinal'],
                      followupString(f['valorLeido'], _tr('No disponible')),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
