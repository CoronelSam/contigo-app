import 'package:material_ui/material_ui.dart';
import 'coordinator_display.dart' show coordinatorDay;
import '../../core/api/api_client.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/step_header.dart';
import 'honduras_rules.dart';
import 'coordinator_errors.dart';

// Ruta Honduras del coordinador (F4): derivar a un proveedor local, seguir las citas del caso,
// registrar su resultado y reabrir la evaluación de ruta. Lenguaje claro, nunca un diagnóstico.

String _t(String text) => ContigoLanguage.translate(text);

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic value) => value is List
    ? value.whereType<Map>().map(_map).toList()
    : <Map<String, dynamic>>[];

String? _text(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

/// Mensaje claro y traducido para un error de la API.
String hondurasErrorText(Object error) => error is ApiException
    ? _t(HondurasRules.errorMessage(error.code, mensajeDeError(error)))
    : mensajeDeError(error);

Future<List<Map<String, dynamic>>> _loadSpecialties(
  Session session,
) async => _list(
  await session.api.get(
    '/catalogos/especialidad_medica?idioma=${ContigoLanguage.current.value}',
  ),
);

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(_t('Volver')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return yes == true;
}

/// Fecha (`YYYY-MM-DD`) y hora de la cita en el formato de la app.
String _when(String date, String? hour) {
  final day = coordinatorDay(date);
  return hour == null ? day : '$day · $hour';
}

String _providerDetails(Map<String, dynamic> provider) {
  final contact = _map(provider['contacto']);
  final place = [
    _text(_map(provider['departamento'])['nombre']),
    _text(_map(provider['municipio'])['nombre']),
  ].whereType<String>().join(', ');
  final address = _text(contact['direccion']);
  final phone = _text(contact['telefono']);
  return [
    [
      _t(HondurasRules.providerTypeLabel(_text(provider['tipo']) ?? '')),
      if (place.isNotEmpty) place,
    ].join(' · '),
    if (address != null) '${_t('Dirección')}: $address',
    if (phone != null) '${_t('Teléfono')}: $phone',
  ].join('\n');
}

/// Tarjeta de una cita en Honduras.
class HondurasAppointmentCard extends StatelessWidget {
  final Map<String, dynamic> appointment;
  final List<Map<String, dynamic>> specialties;

  /// Solo para las citas `actualizable`.
  final VoidCallback? onManage;
  const HondurasAppointmentCard({
    super.key,
    required this.appointment,
    required this.specialties,
    this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final provider = _map(appointment['proveedor']);
    final status = _text(appointment['estado']) ?? '';
    final notes = _text(appointment['observaciones']);
    final color = switch (status) {
      'programada' => ContigoColors.azul,
      'atendida' => const Color(0xFFE4F3EC),
      _ => ContigoColors.rosa,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _text(provider['nombre']) ?? _t('Proveedor local'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _t(HondurasRules.appointmentStatusLabel(status)),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${_t('Especialidad')}: ${_t(HondurasRules.specialtyLabel(_text(appointment['especialidad']) ?? '', specialties))}',
            ),
            Text(
              '${_t('Fecha de la cita')}: ${_when(_text(appointment['fechaCita']) ?? '', _text(appointment['horaCita']))}',
            ),
            if (provider.isNotEmpty) Text(_providerDetails(provider)),
            if (notes != null) Text('${_t('Observaciones')}: $notes'),
            if (_text(appointment['reemplazaA']) != null)
              Text(
                _t('Reemplaza una cita anterior.'),
                style: const TextStyle(fontSize: 12, color: Color(0xFF56535C)),
              ),
            if (onManage != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: onManage,
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: Text(_t('Gestionar cita')),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Sección del detalle del caso (`CoordinatorCasePage`): ruta decidida, citas en Honduras y
/// acciones según el estado. Se actualiza al volver a la pantalla del caso.
class HondurasCaseSection extends StatefulWidget {
  final Session session;
  final String requestId;

  /// Resumen del caso que ya cargó el detalle (`GET /solicitudes/:id`).
  final Map<String, dynamic> caseData;
  const HondurasCaseSection({
    super.key,
    required this.session,
    required this.requestId,
    required this.caseData,
  });

  @override
  State<HondurasCaseSection> createState() => _HondurasCaseSectionState();
}

class _HondurasCaseSectionState extends State<HondurasCaseSection> {
  String state = '';
  String initialState = '';
  String? route;
  List<Map<String, dynamic>> appointments = [];
  List<Map<String, dynamic>> specialties = [];
  bool loading = true;
  String? error;
  bool? _wasCurrent;
  int _ownRoutes = 0;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _readCase(widget.caseData);
    initialState = state;
    _fetch(refreshCase: false);
  }

  @override
  void didUpdateWidget(HondurasCaseSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.caseData, widget.caseData)) {
      _readCase(widget.caseData);
      initialState = state;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Al volver de otra pantalla del caso (por ejemplo, "Confirmar destino"), la ruta o el estado
    // pudieron cambiar: se vuelve a leer. Los diálogos y pantallas propios recargan por su cuenta.
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (_wasCurrent == false && current && _ownRoutes == 0) {
      _fetch(refreshCase: true);
    }
    _wasCurrent = current;
  }

  void _readCase(Map<String, dynamic> data) {
    final nested = _map(data['solicitud']);
    state = _text(data['estado']) ?? _text(nested['estado']) ?? '';
    route = _text(data['rutaDecidida']) ?? _text(nested['rutaDecidida']);
  }

  /// Lee las citas y, si se pide, el caso. No llama a `setState` antes de la primera espera: se
  /// usa también desde `initState` y `didChangeDependencies`. La petición más reciente gana.
  Future<void> _fetch({required bool refreshCase}) async {
    final request = ++_request;
    loading = true;
    error = null;
    final api = widget.session.api;
    try {
      final results = await Future.wait([
        api.get('/solicitudes/${widget.requestId}/derivaciones-locales'),
        if (refreshCase) api.get('/solicitudes/${widget.requestId}'),
      ]);
      appointments = _list(results.first);
      if (refreshCase) _readCase(_map(results[1]));
      if (appointments.isNotEmpty && specialties.isEmpty) {
        try {
          specialties = await _loadSpecialties(widget.session);
        } catch (_) {
          // Sin catálogo se muestra el código de la especialidad.
        }
      }
    } catch (e) {
      error = hondurasErrorText(e);
    }
    if (!mounted || request != _request) return;
    setState(() => loading = false);
  }

  void _reload() {
    _fetch(refreshCase: true);
    setState(() {});
  }

  /// Abre un diálogo o una pantalla propia sin disparar la recarga automática al volver.
  Future<T?> _own<T>(Future<T?> Function() open) async {
    _ownRoutes++;
    try {
      return await open();
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ownRoutes--);
    }
  }

  Future<void> _openPage(Widget page) async {
    final changed = await _own(
      () => Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => page),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _reopen() async {
    final reopened = await _own(
      () => showHondurasReopenDialog(
        context,
        session: widget.session,
        requestId: widget.requestId,
        state: state,
      ),
    );
    if (reopened != true || !mounted) return;
    showMessage(
      context,
      'Evaluación reabierta. Registra una nueva decisión de ruta en "Confirmar destino".',
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    if (!HondurasRules.showsSection(state, route, appointments.length)) {
      return const SizedBox.shrink();
    }
    final updatable = HondurasRules.updatableAppointment(appointments);
    final canRefer = HondurasRules.canCreateReferral(state, route);
    final canSchedule = HondurasRules.canScheduleNewAppointment(state);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ContigoPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.alt_route_outlined, color: ContigoColors.vino),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _t('Ruta de atención'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _t('Actualizar'),
                  onPressed: loading ? null : _reload,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Text(
              '${_t('Ruta decidida')}: ${_t(HondurasRules.routeLabel(route))}',
            ),
            if (state != initialState)
              Text(
                '${_t('Estado actualizado del caso')}: ${_t(HondurasRules.caseStateLabel(state))}',
                style: const TextStyle(
                  color: ContigoColors.vinoOscuro,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: 6),
            Text(
              _t(
                HondurasRules.stageExplanation(state, route, updatable != null),
              ),
            ),
            if (loading) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            if (error != null) ErrorNotice(error!),
            if (canRefer) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: loading
                    ? null
                    : () => _openPage(
                        CoordinatorHondurasReferralPage(
                          session: widget.session,
                          requestId: widget.requestId,
                        ),
                      ),
                icon: const Icon(Icons.event_available_outlined),
                label: Text(_t('Derivar a un proveedor local')),
              ),
            ],
            if (canSchedule) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: loading
                    ? null
                    : () => _openPage(
                        CoordinatorHondurasReferralPage(
                          session: widget.session,
                          requestId: widget.requestId,
                          reschedule: true,
                          replacesCurrent: updatable != null,
                          initialSpecialty: _text(
                            (updatable ??
                                (appointments.isEmpty
                                    ? null
                                    : appointments.first))?['especialidad'],
                          ),
                        ),
                      ),
                icon: const Icon(Icons.edit_calendar_outlined),
                label: Text(
                  _t(
                    updatable == null
                        ? 'Programar nueva cita'
                        : 'Reprogramar con otro proveedor',
                  ),
                ),
              ),
            ],
            if (appointments.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _t('Citas en Honduras'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              ...appointments.map(
                (appointment) => HondurasAppointmentCard(
                  appointment: appointment,
                  specialties: specialties,
                  onManage: HondurasRules.isUpdatable(appointment) && !loading
                      ? () => _openPage(
                          CoordinatorHondurasAppointmentPage(
                            session: widget.session,
                            appointment: appointment,
                            specialties: specialties,
                          ),
                        )
                      : null,
                ),
              ),
            ],
            if (HondurasRules.canReopen(state)) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: loading ? null : _reopen,
                icon: const Icon(Icons.restart_alt),
                label: Text(_t('Reabrir la evaluación de ruta')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Siguiente paso en "Confirmar destino" después de decidir la ruta Honduras.
class HondurasDecisionNextStep extends StatefulWidget {
  final Session session;
  final String requestId;
  const HondurasDecisionNextStep({
    super.key,
    required this.session,
    required this.requestId,
  });

  @override
  State<HondurasDecisionNextStep> createState() =>
      _HondurasDecisionNextStepState();
}

class _HondurasDecisionNextStepState extends State<HondurasDecisionNextStep> {
  bool scheduled = false;

  Future<void> _open() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CoordinatorHondurasReferralPage(
          session: widget.session,
          requestId: widget.requestId,
        ),
      ),
    );
    if (created == true && mounted) setState(() => scheduled = true);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: ContigoPanel(
      color: ContigoColors.azul,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t('Siguiente paso: programar la cita en Honduras'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            _t(
              scheduled
                  ? 'La cita quedó programada y el caso está derivado a un proveedor local.'
                  : 'La ruta Honduras quedó registrada. El caso sigue en evaluación hasta que programes la cita con un proveedor local.',
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: scheduled ? null : _open,
            icon: const Icon(Icons.event_available_outlined),
            label: Text(
              _t(
                scheduled
                    ? 'Cita programada'
                    : 'Programar cita con un proveedor local',
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Derivar a un proveedor local (`POST /solicitudes/:id/derivaciones-locales`). En DERIVADA_HN
/// (`reschedule`) el mismo POST programa una nueva cita y, si hay una vigente
/// (`replacesCurrent`), la cancela. Devuelve `true` al guardar.
class CoordinatorHondurasReferralPage extends StatefulWidget {
  final Session session;
  final String requestId;
  final bool reschedule;
  final bool replacesCurrent;
  final String? initialSpecialty;
  const CoordinatorHondurasReferralPage({
    super.key,
    required this.session,
    required this.requestId,
    this.reschedule = false,
    this.replacesCurrent = false,
    this.initialSpecialty,
  });

  @override
  State<CoordinatorHondurasReferralPage> createState() =>
      _CoordinatorHondurasReferralPageState();
}

class _CoordinatorHondurasReferralPageState
    extends State<CoordinatorHondurasReferralPage> {
  final notes = TextEditingController();
  List<Map<String, dynamic>> specialties = [];
  List<Map<String, dynamic>> departments = [];
  List<Map<String, dynamic>> providers = [];
  String? specialty;
  String department = '';
  String? providerId;
  DateTime? date;
  TimeOfDay? time;
  bool loadingCatalogs = true;
  bool loadingProviders = false;
  bool busy = false;
  String? error;
  String? providersError;
  int _providersRequest = 0;

  @override
  void initState() {
    super.initState();
    specialty = widget.initialSpecialty;
    _loadCatalogs();
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogs() async {
    try {
      final results = await Future.wait([
        _loadSpecialties(widget.session),
        widget.session.api.get('/catalogos/departamentos'),
      ]);
      specialties = _list(results[0]);
      departments = _list(results[1]);
      if (!specialties.any((s) => s['codigo'] == specialty)) specialty = null;
    } catch (e) {
      error = hondurasErrorText(e);
    }
    if (!mounted) return;
    setState(() => loadingCatalogs = false);
    if (specialty != null) await _loadProviders();
  }

  Future<void> _loadProviders() async {
    final request = ++_providersRequest;
    if (specialty == null) {
      setState(() => providers = []);
      return;
    }
    setState(() {
      loadingProviders = true;
      providersError = null;
    });
    try {
      final found = _list(
        await widget.session.api.get(
          HondurasRules.providersPath(
            specialty: specialty,
            department: department,
          ),
        ),
      );
      if (!mounted || request != _providersRequest) return;
      providers = found;
      if (!providers.any((p) => p['id'] == providerId)) providerId = null;
    } catch (e) {
      if (!mounted || request != _providersRequest) return;
      providers = [];
      providersError = hondurasErrorText(e);
    }
    setState(() => loadingProviders = false);
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final chosen = await showDatePicker(
      context: context,
      initialDate: date ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      helpText: _t('Fecha de la cita'),
    );
    if (chosen != null && mounted) setState(() => date = chosen);
  }

  Future<void> _pickTime() async {
    final chosen = await showTimePicker(
      context: context,
      initialTime: time ?? const TimeOfDay(hour: 8, minute: 0),
      helpText: _t('Hora de la cita'),
    );
    if (chosen != null && mounted) setState(() => time = chosen);
  }

  Future<void> _submit() async {
    final chosenDate = date;
    Map<String, dynamic>? provider;
    for (final candidate in providers) {
      if (candidate['id'] == providerId) provider = candidate;
    }
    if (specialty == null || provider == null || chosenDate == null) {
      showMessage(
        context,
        'Elige la especialidad, el proveedor y la fecha de la cita.',
      );
      return;
    }
    final hour = time == null
        ? null
        : HondurasRules.hourMinute(time!.hour, time!.minute);
    final payload = HondurasRules.referralPayload(
      providerId: provider['id'].toString(),
      specialty: specialty!,
      date: chosenDate,
      hour: hour,
      notes: notes.text,
    );
    final summary = [
      '${_t('Proveedor')}: ${_text(provider['nombre']) ?? ''}',
      '${_t('Especialidad')}: ${_t(HondurasRules.specialtyLabel(specialty!, specialties))}',
      '${_t('Fecha de la cita')}: ${_when(payload['fechaCita'] as String, hour)}',
    ].join('\n');
    final consequence = widget.reschedule
        ? widget.replacesCurrent
              ? 'La cita programada actual se cancelará y la familia recibirá un aviso con la nueva fecha y el lugar.'
              : 'La familia recibirá un aviso con la nueva fecha y el lugar de la cita.'
        : 'El caso pasará a "Derivado a atención en Honduras" y la familia recibirá un aviso con la fecha y el lugar de la cita.';
    final ok = await _confirm(
      context,
      title: _t(
        widget.reschedule ? 'Confirmar nueva cita' : 'Confirmar derivación',
      ),
      message: '$summary\n\n${_t(consequence)}',
      action: _t(widget.reschedule ? 'Programar nueva cita' : 'Derivar'),
    );
    if (!ok || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.api.post(
        '/solicitudes/${widget.requestId}/derivaciones-locales',
        payload,
      );
      if (!mounted) return;
      showMessage(
        context,
        widget.reschedule
            ? 'Nueva cita programada. Se avisará a la familia.'
            : 'Cita programada. Se avisará a la familia.',
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = hondurasErrorText(e));
      if (e is ApiException && e.code == 'DERIVACION_PROVEEDOR_INVALIDO') {
        await _loadProviders();
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _providersList() {
    if (specialty == null) {
      return Text(
        _t(
          'Elige primero la especialidad para ver los proveedores que la atienden.',
        ),
      );
    }
    if (loadingProviders) return const LinearProgressIndicator();
    if (providersError != null) {
      return Column(
        children: [
          ErrorNotice(providersError!),
          TextButton(onPressed: _loadProviders, child: Text(_t('Reintentar'))),
        ],
      );
    }
    if (providers.isEmpty) {
      return ContigoPanel(
        color: ContigoColors.amarillo,
        child: Text(
          _t(
            'No hay proveedores locales activos con esa especialidad en el departamento elegido. Prueba con otro departamento. Si no hay ninguno, la evaluación puede cambiar de ruta.',
          ),
        ),
      );
    }
    return RadioGroup<String>(
      groupValue: providerId,
      onChanged: (value) {
        if (!busy) setState(() => providerId = value);
      },
      child: Column(
        children: providers
            .map(
              (p) => Card(
                child: RadioListTile<String>(
                  value: p['id'].toString(),
                  enabled: !busy,
                  isThreeLine: true,
                  title: Text(_text(p['nombre']) ?? ''),
                  subtitle: Text(_providerDetails(p)),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reschedule = widget.reschedule;
    return ContigoScaffold(
      title: _t(reschedule ? 'Nueva cita' : 'Derivar a Honduras'),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          FamilyStepHeader(
            screen: 46,
            title: _t(
              reschedule
                  ? 'Programar nueva cita'
                  : 'Derivar a atención en Honduras',
            ),
            subtitle: _t('Elige un proveedor local y la fecha de la cita.'),
            icon: Icons.local_hospital_outlined,
          ),
          const SizedBox(height: 12),
          ContigoPanel(
            color: ContigoColors.azul,
            child: Text(
              _t(
                'La derivación coordina una cita con un proveedor local. No es un diagnóstico ni una promesa de tratamiento.',
              ),
            ),
          ),
          if (reschedule && widget.replacesCurrent) ...[
            const SizedBox(height: 8),
            ContigoPanel(
              color: ContigoColors.amarillo,
              child: Text(
                _t(
                  'Al guardar, la cita programada actual se cancela y se reemplaza por esta.',
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (loadingCatalogs) const LinearProgressIndicator(),
          if (error != null) ErrorNotice(error!),
          DropdownButtonFormField<String>(
            key: ValueKey('especialidades-${specialties.length}'),
            initialValue: specialty,
            isExpanded: true,
            decoration: fieldDecoration('Especialidad necesaria'),
            items: specialties
                .map(
                  (s) => DropdownMenuItem(
                    value: s['codigo'].toString(),
                    child: Text(
                      _text(s['etiqueta']) ?? s['codigo'].toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: busy
                ? null
                : (value) {
                    setState(() {
                      specialty = value;
                      providerId = null;
                    });
                    _loadProviders();
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('departamentos-${departments.length}'),
            initialValue: department,
            isExpanded: true,
            decoration: fieldDecoration('Departamento del proveedor'),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(_t('Todos los departamentos')),
              ),
              ...departments.map(
                (d) => DropdownMenuItem(
                  value: d['codigo'].toString(),
                  child: Text(_text(d['nombre']) ?? d['codigo'].toString()),
                ),
              ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    setState(() => department = value ?? '');
                    _loadProviders();
                  },
          ),
          const SizedBox(height: 14),
          Text(
            _t('Proveedor local'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          _providersList(),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: busy ? null : _pickDate,
            icon: const Icon(Icons.event),
            label: Text(
              date == null
                  ? _t('Elegir la fecha de la cita')
                  : '${_t('Fecha de la cita')}: ${coordinatorDay(HondurasRules.isoDate(date!))}',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : _pickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    time == null
                        ? _t('Agregar hora (opcional)')
                        : '${_t('Hora de la cita')}: ${HondurasRules.hourMinute(time!.hour, time!.minute)}',
                  ),
                ),
              ),
              if (time != null)
                IconButton(
                  tooltip: _t('Quitar la hora'),
                  onPressed: busy ? null : () => setState(() => time = null),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            enabled: !busy,
            maxLines: 3,
            maxLength: HondurasRules.maxTextLength,
            decoration: fieldDecoration(
              'Observaciones para la cita (opcional)',
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: busy || loadingCatalogs ? null : _submit,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              _t(
                busy
                    ? 'Guardando…'
                    : reschedule
                    ? 'Programar nueva cita'
                    : 'Derivar y programar la cita',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Una cita `actualizable`: cambiar fecha, hora u observaciones, o registrar su resultado
/// (`PATCH /derivaciones-locales/:id`). Devuelve `true` al guardar.
class CoordinatorHondurasAppointmentPage extends StatefulWidget {
  final Session session;
  final Map<String, dynamic> appointment;
  final List<Map<String, dynamic>> specialties;
  const CoordinatorHondurasAppointmentPage({
    super.key,
    required this.session,
    required this.appointment,
    this.specialties = const [],
  });

  @override
  State<CoordinatorHondurasAppointmentPage> createState() =>
      _CoordinatorHondurasAppointmentPageState();
}

class _CoordinatorHondurasAppointmentPageState
    extends State<CoordinatorHondurasAppointmentPage> {
  late DateTime date;
  TimeOfDay? time;
  late final TextEditingController notes;
  String outcome = 'atendida';
  bool backToEvaluation = false;
  bool busy = false;
  String? error;

  Map<String, dynamic> get appointment => widget.appointment;

  @override
  void initState() {
    super.initState();
    date =
        HondurasRules.parseIsoDate(_text(appointment['fechaCita'])) ??
        DateUtils.dateOnly(DateTime.now());
    final hour = HondurasRules.parseHour(_text(appointment['horaCita']));
    time = hour == null
        ? null
        : TimeOfDay(hour: hour.hour, minute: hour.minute);
    notes = TextEditingController(text: _text(appointment['observaciones']));
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  String? get _hour =>
      time == null ? null : HondurasRules.hourMinute(time!.hour, time!.minute);

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final chosen = await showDatePicker(
      context: context,
      initialDate: date.isBefore(today) ? today : date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      helpText: _t('Fecha de la cita'),
    );
    if (chosen != null && mounted) setState(() => date = chosen);
  }

  Future<void> _pickTime() async {
    final chosen = await showTimePicker(
      context: context,
      initialTime: time ?? const TimeOfDay(hour: 8, minute: 0),
      helpText: _t('Hora de la cita'),
    );
    if (chosen != null && mounted) setState(() => time = chosen);
  }

  Future<void> _saveChanges() async {
    final payload = HondurasRules.changePayload(
      date: date,
      hour: _hour,
      notes: notes.text,
      previousDate: _text(appointment['fechaCita']),
      previousHour: _text(appointment['horaCita']),
      previousNotes: _text(appointment['observaciones']),
    );
    if (payload.isEmpty) {
      showMessage(context, 'No hay cambios para guardar.');
      return;
    }
    if (HondurasRules.changesSchedule(payload)) {
      final ok = await _confirm(
        context,
        title: _t('Confirmar cambio de cita'),
        message:
            '${_t('Fecha de la cita')}: ${_when(HondurasRules.isoDate(date), _hour)}\n\n'
            '${_t('La familia recibirá un aviso con la nueva fecha y hora.')}',
        action: _t('Guardar cambios'),
      );
      if (!ok) return;
    }
    await _patch(payload, 'Cita actualizada.');
  }

  Future<void> _saveOutcome() async {
    final back =
        backToEvaluation && HondurasRules.allowsBackToEvaluation(outcome);
    final cancel = outcome == 'cancelada';
    final ok = await _confirm(
      context,
      title: _t(cancel ? 'Cancelar la cita' : 'Registrar el resultado'),
      message: _t(HondurasRules.outcomeConfirmation(outcome, back)),
      action: _t(cancel ? 'Cancelar la cita' : 'Registrar resultado'),
    );
    if (!ok) return;
    await _patch(
      HondurasRules.outcomePayload(
        outcome,
        backToEvaluation: back,
        notes: notes.text,
        previousNotes: _text(appointment['observaciones']),
      ),
      back
          ? 'Resultado registrado. El caso volvió a evaluación.'
          : 'Resultado de la cita registrado.',
    );
  }

  Future<void> _patch(Map<String, dynamic> payload, String success) async {
    if (!mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.api.patch(
        '/derivaciones-locales/${appointment['id']}',
        payload,
      );
      if (!mounted) return;
      showMessage(context, success);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = hondurasErrorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allowsBack = HondurasRules.allowsBackToEvaluation(outcome);
    return ContigoScaffold(
      title: _t('Cita en Honduras'),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          FamilyStepHeader(
            screen: 46,
            title: _t('Cita en Honduras'),
            subtitle: _t(
              'Cambia la fecha u hora, o registra el resultado de la cita.',
            ),
            icon: Icons.event_note_outlined,
          ),
          const SizedBox(height: 12),
          HondurasAppointmentCard(
            appointment: appointment,
            specialties: widget.specialties,
          ),
          if (error != null) ErrorNotice(error!),
          const SizedBox(height: 12),
          TextField(
            controller: notes,
            enabled: !busy,
            maxLines: 3,
            maxLength: HondurasRules.maxTextLength,
            decoration: fieldDecoration('Observaciones de la cita'),
          ),
          const SizedBox(height: 8),
          Text(
            _t('Cambiar fecha u hora'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : _pickDate,
            icon: const Icon(Icons.event),
            label: Text(
              '${_t('Fecha de la cita')}: ${coordinatorDay(HondurasRules.isoDate(date))}',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : _pickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    _hour == null
                        ? _t('Agregar hora (opcional)')
                        : '${_t('Hora de la cita')}: $_hour',
                  ),
                ),
              ),
              if (time != null)
                IconButton(
                  tooltip: _t('Quitar la hora'),
                  onPressed: busy ? null : () => setState(() => time = null),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : _saveChanges,
            icon: const Icon(Icons.save_outlined),
            label: Text(_t('Guardar cambios de la cita')),
          ),
          const Divider(height: 32),
          Text(
            _t('Registrar el resultado'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          RadioGroup<String>(
            groupValue: outcome,
            onChanged: (value) {
              if (busy || value == null) return;
              setState(() {
                outcome = value;
                if (!HondurasRules.allowsBackToEvaluation(value)) {
                  backToEvaluation = false;
                }
              });
            },
            child: Column(
              children: [
                for (final (value, title, subtitle) in const [
                  ('atendida', 'Atendida', 'El niño fue atendido en la cita.'),
                  (
                    'no_asistio',
                    'No asistió',
                    'La familia no llegó a la cita.',
                  ),
                  ('cancelada', 'Cancelada', 'La cita no se realizará.'),
                ])
                  RadioListTile<String>(
                    value: value,
                    enabled: !busy,
                    title: Text(_t(title)),
                    subtitle: Text(_t(subtitle)),
                  ),
              ],
            ),
          ),
          CheckboxListTile(
            value: backToEvaluation,
            onChanged: allowsBack && !busy
                ? (value) => setState(() => backToEvaluation = value ?? false)
                : null,
            title: Text(_t('Volver a evaluar la ruta')),
            subtitle: Text(
              _t(
                'Quita la ruta decidida y el caso vuelve a evaluación. Si no lo marcas, el caso sigue derivado a Honduras para programar otra cita.',
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: busy ? null : _saveOutcome,
            icon: const Icon(Icons.task_alt),
            label: Text(_t(busy ? 'Guardando…' : 'Registrar resultado')),
          ),
        ],
      ),
    );
  }
}

/// Pide el motivo (10 caracteres o más) y reabre la evaluación de ruta. `true` si se reabrió.
Future<bool> showHondurasReopenDialog(
  BuildContext context, {
  required Session session,
  required String requestId,
  required String state,
}) async {
  final reopened = await showDialog<bool>(
    context: context,
    builder: (_) =>
        _ReopenDialog(session: session, requestId: requestId, state: state),
  );
  return reopened == true;
}

class _ReopenDialog extends StatefulWidget {
  final Session session;
  final String requestId;
  final String state;
  const _ReopenDialog({
    required this.session,
    required this.requestId,
    required this.state,
  });

  @override
  State<_ReopenDialog> createState() => _ReopenDialogState();
}

class _ReopenDialogState extends State<_ReopenDialog> {
  final reason = TextEditingController();
  bool busy = false;
  bool touched = false;
  String? error;

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!HondurasRules.isValidReason(reason.text)) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.api.post(
        '/solicitudes/${widget.requestId}/reabrir-evaluacion',
        HondurasRules.reopenPayload(reason.text),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = hondurasErrorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = HondurasRules.isValidReason(reason.text);
    return AlertDialog(
      title: Text(_t('Reabrir la evaluación de ruta')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_t(HondurasRules.reopenWarning(widget.state))),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              enabled: !busy,
              autofocus: true,
              maxLines: 3,
              maxLength: HondurasRules.maxTextLength,
              onChanged: (_) => setState(() => touched = true),
              decoration: fieldDecoration('Motivo de la reapertura').copyWith(
                helperText: _t(
                  'Mínimo 10 caracteres. Queda en la bitácora del caso.',
                ),
                helperMaxLines: 2,
                errorText: touched && !valid
                    ? _t('Escribe al menos 10 caracteres.')
                    : null,
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                error!,
                style: const TextStyle(color: ContigoColors.vinoOscuro),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: Text(_t('Volver')),
        ),
        FilledButton(
          onPressed: busy || !valid ? null : _submit,
          child: Text(_t(busy ? 'Reabriendo…' : 'Reabrir evaluación')),
        ),
      ],
    );
  }
}
