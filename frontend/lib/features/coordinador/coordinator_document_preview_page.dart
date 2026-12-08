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
  Future<void> open(BuildContext context, String fileId) async {
    try {
      final data = followupObject(
        await session.api.get('/archivos/$fileId/url'),
      );
      final url = Uri.tryParse(followupString(data['url']));
      if (url == null ||
          !['http', 'https'].contains(url.scheme) ||
          !await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw StateError('No se pudo abrir el archivo');
      }
    } catch (e) {
      if (context.mounted) showMessage(context, mensajeDeError(e));
    }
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
                    subtitle: Text(followupString(page['mime'])),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: page['archivoId'] == null
                        ? null
                        : () => open(context, page['archivoId'].toString()),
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
