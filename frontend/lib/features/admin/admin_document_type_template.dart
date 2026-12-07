import 'package:material_ui/material_ui.dart';

import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import 'admin_route_payloads.dart';
import 'admin_ui_shared.dart';

/// Vincula (o desvincula) la plantilla oficial de un tipo de documento con
/// `PATCH /admin/tipos-documento/:id` y `{ plantillaId }`. Sin plantilla con zonas
/// de OCR, el OCR no corre en los documentos de ese tipo.
/// Devuelve `true` si guardó un cambio.
Future<bool> showAdminDocumentTypeTemplateDialog(
  BuildContext context,
  Session session,
  Map<String, dynamic> type,
) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _TemplateLinkDialog(session: session, type: type),
  );
  if (saved == true && context.mounted) {
    showMessage(context, 'Plantilla del tipo de documento actualizada');
  }
  return saved == true;
}

class _TemplateLinkDialog extends StatefulWidget {
  final Session session;
  final Map<String, dynamic> type;
  const _TemplateLinkDialog({required this.session, required this.type});
  @override
  State<_TemplateLinkDialog> createState() => _TemplateLinkDialogState();
}

class _TemplateLinkDialogState extends State<_TemplateLinkDialog> {
  late Future<dynamic> _templates;
  String? _selected;
  bool _saving = false;
  String? _error;

  String? get _original {
    final id = widget.type['plantillaId'];
    return id == null || '$id'.isEmpty ? null : '$id';
  }

  @override
  void initState() {
    super.initState();
    _selected = _original;
    _templates = widget.session.api.get('/admin/plantillas');
  }

  Future<void> _save() async {
    if (_selected == _original) {
      Navigator.pop(context, false);
      return;
    }
    if (_selected == null &&
        !await adminConfirm(
          context,
          title: 'Quitar plantilla',
          body:
              'Sin plantilla, el OCR deja de correr en los documentos nuevos de este tipo. Los datos ya extraídos no cambian. ¿Continuar?',
          confirm: 'Quitar',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.session.api.patch(
        '/admin/tipos-documento/${widget.type['id']}',
        {'plantillaId': _selected},
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = adminErrorText(e);
        });
      }
    }
  }

  Widget _option({
    required String? id,
    required String title,
    required String subtitle,
    List<Widget> badges = const [],
  }) => ListTile(
    contentPadding: EdgeInsets.zero,
    enabled: !_saving,
    leading: Icon(
      _selected == id
          ? Icons.radio_button_checked
          : Icons.radio_button_unchecked,
      color: ContigoColors.vino,
    ),
    title: Text(title),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(subtitle),
        if (badges.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(spacing: 6, runSpacing: 4, children: badges),
          ),
      ],
    ),
    onTap: () => setState(() => _selected = id),
  );

  Widget _templateOption(Map<String, dynamic> t) {
    final zones = t['zonasOcr'] is List ? (t['zonasOcr'] as List).length : 0;
    final package = adminRouteLabels['${t['paquete']}'];
    return _option(
      id: '${t['id']}',
      title: '${t['nombre'] ?? t['codigo']}',
      subtitle: [
        '${t['codigo']}',
        '${adminTr('Versión')} ${t['version']}',
        if (package != null) adminTr(package),
        '$zones ${adminTr('zonas de OCR')}',
      ].join(' · '),
      badges: [
        if (t['activa'] != true)
          const AdminBadge('Versión inactiva', color: ContigoColors.amarillo),
        if (zones == 0)
          const AdminBadge(
            'Sin zonas de OCR: el OCR no correrá',
            color: ContigoColors.rosa,
          ),
        if ('${t['id']}' == _original)
          const AdminBadge('Vinculada ahora', color: ContigoColors.azul),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final name =
        '${(adminEnglish ? widget.type['nombreEn'] : widget.type['nombreEs']) ?? widget.type['codigo'] ?? ''}';
    return AlertDialog(
      title: const ContigoText('Plantilla para OCR'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const ContigoPanel(
                color: ContigoColors.azul,
                child: ContigoText(
                  'El OCR solo corre en los documentos de este tipo si tienen una plantilla vinculada con zonas de OCR. Sin vínculo, la captura funciona pero los datos no se extraen automáticamente. Si la versión vinculada se reemplaza, el OCR usa la versión activa del mismo código. Cambiar la plantilla sube la versión del tipo de documento.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
              FutureBuilder<dynamic>(
                future: _templates,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: LinearProgressIndicator(),
                    );
                  }
                  if (snap.hasError) {
                    return ErrorNotice(adminErrorText(snap.error!));
                  }
                  final templates = adminRows(snap.data)
                    ..sort((a, b) {
                      final byCode = '${a['codigo']}'.compareTo(
                        '${b['codigo']}',
                      );
                      return byCode != 0
                          ? byCode
                          : ((b['version'] as num?) ?? 0).compareTo(
                              (a['version'] as num?) ?? 0,
                            );
                    });
                  return Column(
                    children: [
                      _option(
                        id: null,
                        title: adminTr('Sin plantilla'),
                        subtitle: adminTr(
                          'El OCR no corre para este tipo de documento.',
                        ),
                      ),
                      if (templates.isEmpty)
                        const ContigoPanel(
                          color: ContigoColors.rosa,
                          child: ContigoText(
                            'No hay plantillas registradas. Regístralas en Plantillas oficiales (55).',
                          ),
                        ),
                      ...templates.map(_templateOption),
                    ],
                  );
                },
              ),
              if (_error != null) ErrorNotice(_error!),
              if (_saving) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const ContigoText('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const ContigoText('Guardar'),
        ),
      ],
    );
  }
}
