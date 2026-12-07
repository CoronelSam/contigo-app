import 'package:material_ui/material_ui.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'coordinator_action_rules.dart';

String _tr(String spanish) => ContigoLanguage.translate(spanish);

String _errorText(Object error) => error is ApiException
    ? _tr(coordinatorActionErrorText(error.code, error.message))
    : _tr(error.toString());

Map<String, dynamic> _obj(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

Widget _localized(Widget Function() build) => ValueListenableBuilder<String>(
  valueListenable: ContigoLanguage.current,
  builder: (context, _, child) => build(),
);

String _actionLabel(CoordinatorCorrectionKind kind) => switch (kind) {
  CoordinatorCorrectionKind.rejectDocument => _tr('Rechazar'),
  CoordinatorCorrectionKind.recaptureDocument => _tr('Pedir nueva captura'),
  CoordinatorCorrectionKind.section => _tr('Pedir corrección'),
};

IconData _actionIcon(CoordinatorCorrectionKind kind) => switch (kind) {
  CoordinatorCorrectionKind.rejectDocument => Icons.block_outlined,
  CoordinatorCorrectionKind.recaptureDocument => Icons.camera_enhance_outlined,
  CoordinatorCorrectionKind.section => Icons.edit_note_outlined,
};

/// F5: estado del caso y correcciones abiertas, arriba de la validación.
/// Se vuelve a crear (con otra `key`) cada vez que la validación se recarga.
class CoordinatorCorrectionsSummary extends StatefulWidget {
  final Session session;
  final String requestId;
  final Map<String, dynamic> validation;
  const CoordinatorCorrectionsSummary({
    super.key,
    required this.session,
    required this.requestId,
    required this.validation,
  });
  @override
  State<CoordinatorCorrectionsSummary> createState() =>
      _CoordinatorCorrectionsSummaryState();
}

class _CoordinatorCorrectionsSummaryState
    extends State<CoordinatorCorrectionsSummary> {
  late final Future<dynamic> open = widget.session.api.get(
    '/solicitudes/${widget.requestId}/correcciones?estado=abierta',
  );

  String _targetTitle(Map<String, dynamic> correction) {
    final type = _obj(correction['tipoDocumento']);
    if (type['nombre'] != null) return type['nombre'].toString();
    final section = correction['seccion']?.toString();
    final blocks = widget.validation['bloques'];
    if (blocks is List) {
      for (final b in blocks.whereType<Map>()) {
        if ((b['tipo'] == 'seccion' || b['tipo'] == 'profesional') &&
            b['codigo'] == section) {
          return (b['titulo'] ?? section).toString();
        }
      }
    }
    return section ?? _tr('Documento');
  }

  @override
  Widget build(BuildContext context) => _localized(() {
    final state = widget.validation['estado']?.toString();
    final accepts = CoordinatorCorrectionRules.caseAcceptsCorrections(state);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ContigoPanel(
        color: accepts ? ContigoColors.azul : ContigoColors.amarillo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_tr('Estado del caso')}: ${_tr(coordinatorCaseStateLabel(state))}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              accepts
                  ? _tr(
                      'Puedes devolver documentos o secciones a la familia para que los corrija.',
                    )
                  : _tr(
                      'En este estado no se pueden devolver documentos ni pedir correcciones.',
                    ),
            ),
            FutureBuilder<dynamic>(
              future: open,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: LinearProgressIndicator(),
                  );
                }
                if (snap.hasError) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _tr('No se pudieron cargar las correcciones abiertas.'),
                    ),
                  );
                }
                final items = snap.data is List
                    ? (snap.data as List).whereType<Map>().map(_obj).toList()
                    : <Map<String, dynamic>>[];
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _tr('No hay correcciones abiertas en este caso.'),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Text(
                      '${_tr('Correcciones abiertas')}: ${items.length}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    ...items.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '• ${_targetTitle(c)} · ${_tr(CoordinatorCorrectionRules.reasonLabel(c['motivo']?.toString()))}'
                          '${c['observaciones'] == null ? '' : '\n  ${c['observaciones']}'}',
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  });
}

/// F5: botones de corrección de un bloque de la validación (45). No muestra
/// nada si el bloque o el estado del caso no admiten correcciones.
class CoordinatorCorrectionActions extends StatelessWidget {
  final Session session;
  final String requestId;
  final String? caseState;
  final Map<String, dynamic> block;
  final bool enabled;
  final VoidCallback onDone;
  const CoordinatorCorrectionActions({
    super.key,
    required this.session,
    required this.requestId,
    required this.caseState,
    required this.block,
    required this.onDone,
    this.enabled = true,
  });

  Future<void> _open(
    BuildContext context,
    CoordinatorCorrectionKind kind,
  ) async {
    final isSection = kind == CoordinatorCorrectionKind.section;
    final newState = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => CoordinatorCorrectionPage(
          session: session,
          kind: kind,
          targetId: isSection ? requestId : block['documentoId'].toString(),
          targetTitle: (block['titulo'] ?? block['codigo'] ?? '').toString(),
          section: isSection ? block['codigo']?.toString() : null,
          caseState: caseState,
        ),
      ),
    );
    if (newState == null || !context.mounted) return;
    showMessage(
      context,
      _tr(CoordinatorCorrectionRules.resultMessage(caseState, newState)),
    );
    onDone();
  }

  @override
  Widget build(BuildContext context) {
    final kinds = CoordinatorCorrectionRules.actionsFor(block, caseState);
    if (kinds.isEmpty) return const SizedBox.shrink();
    return _localized(
      () => Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
        child: Wrap(
          spacing: 4,
          children: kinds
              .map(
                (kind) => TextButton.icon(
                  onPressed: enabled ? () => _open(context, kind) : null,
                  icon: Icon(_actionIcon(kind)),
                  label: Text(_actionLabel(kind)),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

/// F5: motivo e indicaciones para rechazar un documento, pedir una nueva
/// captura o pedir la corrección de una sección. Devuelve el estado del caso
/// que informa el backend.
class CoordinatorCorrectionPage extends StatefulWidget {
  final Session session;
  final CoordinatorCorrectionKind kind;
  final String targetId, targetTitle;
  final String? section, caseState;
  const CoordinatorCorrectionPage({
    super.key,
    required this.session,
    required this.kind,
    required this.targetId,
    required this.targetTitle,
    this.section,
    this.caseState,
  });
  @override
  State<CoordinatorCorrectionPage> createState() =>
      _CoordinatorCorrectionPageState();
}

class _CoordinatorCorrectionPageState extends State<CoordinatorCorrectionPage> {
  final notes = TextEditingController();
  String? reason;
  bool sending = false;
  String? error;

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  String get _title => switch (widget.kind) {
    CoordinatorCorrectionKind.rejectDocument => _tr('Rechazar documento'),
    CoordinatorCorrectionKind.recaptureDocument => _tr('Pedir nueva captura'),
    CoordinatorCorrectionKind.section => _tr('Corregir sección'),
  };

  String get _explanation => switch (widget.kind) {
    CoordinatorCorrectionKind.rejectDocument => _tr(
      'El documento quedará rechazado y la familia recibirá un aviso para enviarlo de nuevo. Rechazar un documento no es rechazar la solicitud.',
    ),
    CoordinatorCorrectionKind.recaptureDocument => _tr(
      'La familia recibirá un aviso para volver a fotografiar o subir este documento.',
    ),
    CoordinatorCorrectionKind.section => _tr(
      'La familia podrá editar solo esta sección y recibirá un aviso. La corrección se cierra cuando la familia guarda la sección.',
    ),
  };

  String get _confirmTitle => switch (widget.kind) {
    CoordinatorCorrectionKind.rejectDocument => _tr(
      '¿Rechazar este documento?',
    ),
    CoordinatorCorrectionKind.recaptureDocument => _tr(
      '¿Pedir una nueva captura?',
    ),
    CoordinatorCorrectionKind.section => _tr(
      '¿Pedir la corrección de esta sección?',
    ),
  };

  String get _submitLabel => switch (widget.kind) {
    CoordinatorCorrectionKind.rejectDocument => _tr('Rechazar documento'),
    CoordinatorCorrectionKind.recaptureDocument => _tr('Enviar solicitud'),
    CoordinatorCorrectionKind.section => _tr('Pedir corrección'),
  };

  Future<void> _send() async {
    if (sending) return;
    final problem = CoordinatorCorrectionRules.validate(
      widget.kind,
      reason,
      notes.text,
      section: widget.section,
    );
    if (problem != null) {
      setState(() => error = _tr(problem));
      return;
    }
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(_confirmTitle),
        content: Text(
          '${_tr('Motivo')}: ${_tr(CoordinatorCorrectionRules.reasonLabel(reason))}\n\n'
          '${widget.caseState == 'EN_REVISION' ? _tr('El caso pasará a Información adicional y la familia recibirá un aviso.') : _tr('La familia recibirá un aviso.')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(_tr('Cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(_submitLabel),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() {
      sending = true;
      error = null;
    });
    try {
      final response = await widget.session.api.post(
        CoordinatorCorrectionRules.path(widget.kind, widget.targetId),
        CoordinatorCorrectionRules.payload(
          widget.kind,
          reason!,
          notes.text,
          section: widget.section,
        ),
      );
      if (!mounted) return;
      Navigator.pop(
        context,
        CoordinatorCorrectionRules.resultingState(response) ??
            widget.caseState ??
            '',
      );
    } catch (e) {
      if (mounted) setState(() => error = _errorText(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => ContigoScaffold(
    title: _tr('Corrección'),
    child: _localized(() {
      final required =
          reason != null &&
          CoordinatorCorrectionRules.requiresObservations(reason!);
      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          FamilyStepHeader(
            screen: 45,
            title: _title,
            subtitle: _tr(
              'Indica a la familia qué debe corregir, en lenguaje claro.',
            ),
            icon: _actionIcon(widget.kind),
          ),
          const SizedBox(height: 14),
          ContigoPanel(
            color: ContigoColors.rosa,
            child: Text(
              widget.targetTitle,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          ContigoPanel(
            color: ContigoColors.azul,
            child: Text(
              widget.caseState == 'EN_REVISION'
                  ? '$_explanation ${_tr('Al enviarla, el caso pasará a Información adicional.')}'
                  : _explanation,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            _tr('Motivo'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          RadioGroup<String>(
            groupValue: reason,
            onChanged: (v) {
              if (!sending && v != null) {
                setState(() {
                  reason = v;
                  error = null;
                });
              }
            },
            child: Column(
              children: CoordinatorCorrectionRules.reasonsFor(widget.kind)
                  .map(
                    (code) => RadioListTile<String>(
                      value: code,
                      enabled: !sending,
                      title: Text(
                        _tr(CoordinatorCorrectionRules.reasonLabel(code)),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            enabled: !sending,
            maxLines: 4,
            maxLength: CoordinatorCorrectionRules.maxObservations,
            decoration: InputDecoration(
              labelText: required
                  ? _tr('Indicaciones para la familia (obligatorias)')
                  : _tr('Indicaciones para la familia (opcional)'),
            ),
          ),
          if (error != null) ErrorNotice(error!),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: sending ? null : _send,
            icon: Icon(_actionIcon(widget.kind)),
            label: Text(sending ? _tr('Enviando…') : _submitLabel),
          ),
          const SizedBox(height: 10),
          ContigoPanel(
            color: ContigoColors.amarillo,
            child: Text(
              _tr(
                'Una corrección no es una decisión médica ni rechaza la atención del niño.',
              ),
            ),
          ),
        ],
      );
    }),
  );
}
