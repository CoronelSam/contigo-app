import '../../core/i18n/contigo_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/family_prototype_shell.dart';
import '../solicitudes/new_request_page.dart';
import '../solicitudes/request_lifecycle.dart';
import 'patient_detail_page.dart';
import 'selected_patient_store.dart';
import '../solicitudes/open_request_repository.dart';

class PatientsPage extends StatefulWidget {
  final Session session;
  final bool startCreate;
  final bool requestFlow;
  const PatientsPage(
      {super.key,
      required this.session,
      this.startCreate = false,
      this.requestFlow = false});
  @override
  State<PatientsPage> createState() => _PatientsPageState();
}

class _PatientsPageState extends State<PatientsPage> {
  late Future<dynamic> patients;
  int currentPage = 1;
  static const int pageSize = 20;
  Map<String, dynamic>? selectedPatient;
  bool restoringSelection = false;
  @override
  void initState() {
    super.initState();
    _reload();
    _restoreSelection();
    if (widget.startCreate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _create();
      });
    }
  }

  Future<void> _restoreSelection() async {
    if (!widget.requestFlow) return;
    setState(() => restoringSelection = true);
    try {
      final id = await SelectedPatientStore.read(widget.session);
      if (id == null || id.isEmpty) return;
      final detail = await widget.session.api.get('/pacientes/$id');
      if (!mounted || detail is! Map) return;
      final patient = Map<String, dynamic>.from(detail);
      if (patient['id']?.toString() != id) {
        await SelectedPatientStore.clear(widget.session);
        return;
      }
      // El detalle no incluye ultimaSolicitud: se consulta al continuar.
      setState(() => selectedPatient = patient);
    } catch (_) {
      // La selección anterior puede haber sido revocada: no bloquea la lista.
      await SelectedPatientStore.clear(widget.session);
    } finally {
      if (mounted) setState(() => restoringSelection = false);
    }
  }

  void _reload() {
    patients =
        widget.session.api.get('/pacientes?page=$currentPage&limit=$pageSize');
    if (mounted) setState(() {});
  }

  Future<void> _create() async {
    await Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) => PatientForm(session: widget.session)));
    if (mounted) _reload();
  }

  Future<void> _select(Map<String, dynamic> patient) async {
    if (widget.requestFlow) {
      setState(() => selectedPatient = patient);
      final id = patient['id']?.toString();
      if (id != null && id.isNotEmpty) {
        await SelectedPatientStore.save(widget.session, id);
      }
      return;
    }
    await _showDetail(patient);
  }

  /// "Mis niños": la pantalla del niño muestra su foto y sus tutores, y desde
  /// ahí se sigue a la solicitud con el mismo recorrido de antes.
  Future<void> _showDetail(Map<String, dynamic> patient) async {
    final id = patient['id']?.toString();
    if (id == null || id.isEmpty) return;
    await Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) => PatientDetailPage(
                session: widget.session,
                patientId: id,
                initialName: patient['nombreCompleto']?.toString() ?? 'Niño',
                onOpenRequest: () => _openPatient(patient))));
    if (mounted) _reload();
  }

  Future<void> _openPatient(Map<String, dynamic> patient) async {
    try {
      final id = patient['id']?.toString();
      if (id == null || id.isEmpty) return;
      final detail = await widget.session.api.get('/pacientes/$id');
      if (!mounted) return;
      final guardians = detail is Map && detail['tutores'] is List
          ? detail['tutores'] as List
          : <dynamic>[];
      final hasGuardian =
          guardians.any((t) => t is Map && t['esResponsableLegal'] == true);
      final name = patient['nombreCompleto']?.toString() ?? 'Niño';
      if (!hasGuardian) {
        await Navigator.push<void>(
            context,
            MaterialPageRoute(
                builder: (_) => GuardianForm(
                    session: widget.session, patientId: id, childName: name)));
      } else {
        final latest = patient['ultimaSolicitud'] is Map
            ? Map<String, dynamic>.from(patient['ultimaSolicitud'] as Map)
            : (await OpenRequestRepository(widget.session).forPatient(id) ??
                <String, dynamic>{});
        if (!mounted) return;
        // El servidor permite una solicitud nueva después de cerrar la anterior.
        // Reutilizar siempre ultimaSolicitud impedía iniciar nuevos expedientes.
        final existingOpenRequest = isOpenRequest(latest['estado']?.toString());
        await Navigator.push<void>(
            context,
            MaterialPageRoute(
                builder: (_) => NewRequestPage(
                    session: widget.session,
                    patientId: id,
                    patientName: name,
                    existingRequestId:
                        existingOpenRequest ? latest['id']?.toString() : null,
                    existingCode: existingOpenRequest
                        ? latest['codigo']?.toString()
                        : null)));
      }
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    }
  }

  Color _statusColor(String state) {
    final s = state.toLowerCase();
    if (s.contains('revisi')) return const Color(0xFFFFE4AB);
    if (s.contains('borrador')) return ContigoColors.lila;
    if (s.contains('pendiente')) return const Color(0xFFFFD8D8);
    return ContigoColors.azul;
  }

  @override
  Widget build(BuildContext context) => FamilyPrototypeShell(
        title: widget.requestFlow ? 'Nueva solicitud de atención' : 'Mis niños',
        child: FutureBuilder<dynamic>(
            future: patients,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(
                    child: Padding(
                        padding: const EdgeInsets.all(20),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          ErrorNotice(snap.error.toString()),
                          TextButton(
                              onPressed: _reload,
                              child: const ContigoText('Reintentar')),
                        ])));
              }
              final response = snap.data is Map
                  ? Map<String, dynamic>.from(snap.data as Map)
                  : <String, dynamic>{};
              final values = response['datos'] is List
                  ? response['datos'] as List
                  : <dynamic>[];
              final pagination = response['paginacion'] is Map
                  ? Map<String, dynamic>.from(response['paginacion'] as Map)
                  : <String, dynamic>{};
              final total = pagination['total'] is num
                  ? (pagination['total'] as num).toInt()
                  : values.length;
              final morePages = currentPage * pageSize < total;
              return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    try {
                      await patients;
                    } catch (_) {/* Error mostrado arriba. */}
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(15, 22, 15, 12),
                    children: [
                      if (widget.requestFlow) ...[
                        const ContigoText(
                            'Selecciona el niño para crear una solicitud',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                color: ContigoColors.vinoOscuro)),
                        const SizedBox(height: 15),
                      ],
                      for (final raw in values)
                        if (raw is Map)
                          _patientCard(Map<String, dynamic>.from(raw)),
                      if (total > pageSize)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton.icon(
                                    onPressed: currentPage > 1
                                        ? () {
                                            setState(() => currentPage--);
                                            _reload();
                                          }
                                        : null,
                                    icon: const Icon(Icons.chevron_left),
                                    label: const ContigoText('Anterior')),
                                ContigoText('Página $currentPage',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                TextButton.icon(
                                    onPressed: morePages
                                        ? () {
                                            setState(() => currentPage++);
                                            _reload();
                                          }
                                        : null,
                                    icon: const Icon(Icons.chevron_right),
                                    label: const ContigoText('Siguiente')),
                              ]),
                        ),
                      if (values.isEmpty) ...[
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: ContigoText(
                                'Aún no hay niños registrados. Registra uno para continuar.',
                                textAlign: TextAlign.center)),
                      ],
                      const SizedBox(height: 12),
                      if (widget.requestFlow) ...[
                        if (restoringSelection) const LinearProgressIndicator(),
                        if (selectedPatient != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ContigoText(
                                'Niño seleccionado: ${selectedPatient!['nombreCompleto'] ?? ''}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: ContigoColors.vinoOscuro)),
                          ),
                        Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: ContigoColors.lila,
                                borderRadius: BorderRadius.circular(14)),
                            child: const Row(children: [
                              Icon(Icons.info_outline,
                                  color: Color(0xFF54348E)),
                              SizedBox(width: 10),
                              Expanded(
                                  child: ContigoText(
                                      'Inicia una solicitud de atención para el niño seleccionado. Te guiaremos paso a paso para completar la información y los documentos necesarios.')),
                            ])),
                        const SizedBox(height: 23),
                        FamilyPrimaryButton(
                            label: 'Crear solicitud',
                            onPressed: selectedPatient == null
                                ? null
                                : () => _openPatient(selectedPatient!)),
                        const SizedBox(height: 12),
                        TextButton.icon(
                            onPressed: _create,
                            icon: const Icon(Icons.person_add_alt_1),
                            label: const ContigoText('Registrar otro niño')),
                      ] else ...[
                        FamilyPrimaryButton(
                            label: 'Registrar niño', onPressed: _create),
                      ],
                    ],
                  ));
            }),
      );

  Widget _patientCard(Map<String, dynamic> patient) {
    final age =
        patient['edad'] is Map ? patient['edad'] as Map : <String, dynamic>{};
    final latest = patient['ultimaSolicitud'] is Map
        ? patient['ultimaSolicitud'] as Map
        : <String, dynamic>{};
    final state = latest['estadoFamilia']?.toString() ?? 'Sin solicitud';
    final name = patient['nombreCompleto']?.toString() ?? 'Niño registrado';
    final selected = selectedPatient?['id'] == patient['id'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
          color: selected ? ContigoColors.amarillo : Colors.white,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () => _select(patient),
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                  border: Border.all(
                      color: selected
                          ? ContigoColors.vino
                          : const Color(0xFFD6D6D6)),
                  borderRadius: BorderRadius.circular(15)),
              child: Row(children: [
                _PatientPortrait(
                    session: widget.session,
                    photoId: patient['fotoArchivoId']?.toString()),
                const SizedBox(width: 11),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      ContigoText(name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      ContigoText('${age['anios'] ?? '—'} años'),
                      if (!widget.requestFlow) ...[
                        const SizedBox(height: 5),
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: _statusColor(state),
                                borderRadius: BorderRadius.circular(9)),
                            child: ContigoText(state,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700))),
                      ],
                    ])),
                widget.requestFlow
                    ? Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: ContigoColors.vino)
                    : const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          )),
    );
  }
}

class PatientForm extends StatefulWidget {
  final Session session;
  const PatientForm({super.key, required this.session});
  @override
  State<PatientForm> createState() => _PatientFormState();
}

class _PatientFormState extends State<PatientForm> {
  final form = GlobalKey<FormState>();
  final names = TextEditingController();
  final father = TextEditingController();
  final mother = TextEditingController();
  final address = TextEditingController();
  DateTime? birth;
  String sex = 'femenino';
  String? department, town, error;
  List<Map<String, dynamic>> departments = [], towns = [];
  bool saving = false, loadingTowns = false, loadingDepartments = false;

  @override
  void initState() {
    super.initState();
    _departments();
  }

  @override
  void dispose() {
    names.dispose();
    father.dispose();
    mother.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> _departments() async {
    if (loadingDepartments) return;
    setState(() {
      loadingDepartments = true;
      error = null;
    });
    try {
      final result = await widget.session.api.get('/catalogos/departamentos');
      if (!mounted) return;
      setState(() => departments = (result as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList());
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loadingDepartments = false);
    }
  }

  Future<void> _towns(String code) async {
    setState(() {
      department = code;
      town = null;
      towns = [];
      loadingTowns = true;
      error = null;
    });
    try {
      final result = await widget.session.api
          .get('/catalogos/departamentos/$code/municipios');
      if (mounted && department == code)
        setState(() => towns = (result as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList());
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted && department == code) setState(() => loadingTowns = false);
    }
  }

  String _date(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _save({bool confirmDuplicate = false}) async {
    if (saving || loadingDepartments || loadingTowns || departments.isEmpty)
      return;
    if (!form.currentState!.validate()) return;
    if (birth == null || department == null || town == null) {
      setState(() => error = ContigoLanguage.translate(
          'Selecciona fecha de nacimiento, departamento y municipio.'));
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = await widget.session.api.post('/pacientes', {
        'nombres': names.text.trim(),
        'apellidoPaterno': father.text.trim(),
        'apellidoMaterno': mother.text.trim(),
        'fechaNacimiento': _date(birth!),
        'sexo': sex,
        'departamentoCodigo': department,
        'municipioCodigo': town,
        'direccion': address.text.trim(),
        if (confirmDuplicate) 'confirmarDuplicado': true,
      });
      if (!mounted) return;
      final id = (result as Map)['id'].toString();
      await Navigator.pushReplacement<void, void>(
          context,
          MaterialPageRoute(
            builder: (_) => GuardianForm(
                session: widget.session,
                patientId: id,
                childName: '${names.text.trim()} ${father.text.trim()}'),
          ));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 409 &&
          e.code == 'PACIENTE_POSIBLE_DUPLICADO' &&
          !confirmDuplicate) {
        final another = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                    title: const ContigoText('Posible registro duplicado'),
                    content:
                        const ContigoText('Ya hay un niño con datos similares. '
                            'Revisa antes de crear otro registro.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const ContigoText('Cancelar')),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const ContigoText('Es otro niño')),
                    ]));
        if (another == true && mounted) {
          setState(() => saving = false);
          await _save(confirmDuplicate: true);
        }
      } else {
        setState(() => error = e.message);
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _field(TextEditingController controller, String label,
          {bool mandatory = true}) =>
      FamilyInput(
          controller: controller,
          hint: label,
          icon: Icons.person_outline,
          requiredField: mandatory);

  @override
  Widget build(BuildContext context) => FamilyPrototypeShell(
        title: 'Registrar niño',
        child: ListView(padding: const EdgeInsets.all(18), children: [
          Form(
              key: form,
              child: Column(children: [
                _field(names, 'Nombres *'),
                _field(father, 'Apellido paterno *'),
                _field(mother, 'Apellido materno *'),
                Card(
                    child: ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: ContigoText(birth == null
                      ? 'Fecha de nacimiento *'
                      : 'Nacimiento: ${birth!.day}/${birth!.month}/${birth!.year}'),
                  trailing: const Icon(Icons.calendar_month_rounded,
                      color: ContigoColors.vino),
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                        context: context,
                        initialDate: birth ?? DateTime(now.year - 8),
                        firstDate: DateTime(1900),
                        lastDate: now);
                    if (picked != null && mounted)
                      setState(() => birth = picked);
                  },
                )),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                    initialValue: sex,
                    decoration:
                        fieldDecoration('Sexo *', icon: Icons.wc_outlined),
                    items: const [
                      DropdownMenuItem(
                          value: 'femenino', child: ContigoText('Femenino')),
                      DropdownMenuItem(
                          value: 'masculino', child: ContigoText('Masculino')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => sex = v);
                    }),
                const SizedBox(height: 12),
                if (loadingDepartments) const LinearProgressIndicator(),
                if (!loadingDepartments && departments.isEmpty) ...[
                  const ContigoText('No se pudieron cargar los departamentos.',
                      textAlign: TextAlign.center),
                  TextButton.icon(
                      onPressed: _departments,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar')),
                ],
                DropdownButtonFormField<String>(
                    initialValue: department,
                    isExpanded: true,
                    decoration: fieldDecoration('Departamento *',
                        icon: Icons.location_on_outlined),
                    items: [
                      for (final d in departments)
                        DropdownMenuItem(
                            value: d['codigo'].toString(),
                            child: ContigoText(d['nombre'].toString()))
                    ],
                    onChanged: loadingDepartments
                        ? null
                        : (v) {
                            if (v != null) _towns(v);
                          }),
                const SizedBox(height: 12),
                if (loadingTowns) const LinearProgressIndicator(),
                if (!loadingTowns && department != null && towns.isEmpty) ...[
                  const ContigoText('No se pudieron cargar los municipios.',
                      textAlign: TextAlign.center),
                  TextButton.icon(
                      onPressed: () => _towns(department!),
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar')),
                ],
                DropdownButtonFormField<String>(
                    key: ValueKey(department),
                    initialValue: town,
                    isExpanded: true,
                    decoration: fieldDecoration('Municipio *',
                        icon: Icons.location_on_outlined),
                    items: [
                      for (final m in towns)
                        DropdownMenuItem(
                            value: m['codigo'].toString(),
                            child: ContigoText(m['nombre'].toString()))
                    ],
                    onChanged:
                        loadingTowns ? null : (v) => setState(() => town = v)),
                const SizedBox(height: 12),
                FamilyInput(
                    controller: address,
                    hint: 'Dirección *',
                    icon: Icons.home_outlined),
              ])),
          if (error != null) ErrorNotice(error!),
          if (saving) const LinearProgressIndicator(),
          const SizedBox(height: 10),
          FamilyPrimaryButton(
              label: 'Continuar',
              onPressed: saving ||
                      loadingTowns ||
                      loadingDepartments ||
                      departments.isEmpty
                  ? null
                  : _save),
        ]),
      );
}

class GuardianForm extends StatefulWidget {
  final Session session;
  final String patientId;
  final String childName;
  const GuardianForm(
      {super.key,
      required this.session,
      required this.patientId,
      required this.childName});
  @override
  State<GuardianForm> createState() => _GuardianFormState();
}

class _GuardianFormState extends State<GuardianForm> {
  final form = GlobalKey<FormState>();
  final names = TextEditingController();
  final surnames = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final address = TextEditingController();
  String? relationship, error;
  List<Map<String, dynamic>> relationships = [];
  bool confirmLegal = false, busy = false, loadingRelationships = false;
  bool addOtherGuardian = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    names.dispose();
    surnames.dispose();
    phone.dispose();
    email.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (loadingRelationships) return;
    setState(() {
      loadingRelationships = true;
      error = null;
    });
    try {
      final profile = await widget.session.api.get('/me');
      final catalog = await widget.session.api.get('/catalogos/parentesco');
      if (!mounted) return;
      names.text = profile['nombres']?.toString() ?? '';
      surnames.text = profile['apellidos']?.toString() ?? '';
      phone.text = profile['telefono']?.toString() ?? '';
      email.text = profile['correo']?.toString() ?? '';
      setState(() => relationships = (catalog as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList());
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loadingRelationships = false);
    }
  }

  Widget _entry(TextEditingController controller, String label,
          {bool mandatory = true, TextInputType? keyboard}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
              controller: controller,
              keyboardType: keyboard,
              decoration: fieldDecoration(label,
                  icon: controller == phone
                      ? Icons.phone_outlined
                      : controller == email
                          ? Icons.mail_outline
                          : controller == address
                              ? Icons.home_outlined
                              : Icons.person_outline),
              inputFormatters: controller == phone
                  ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))]
                  : null,
              validator: (v) {
                final value = v?.trim() ?? '';
                if (mandatory && value.isEmpty)
                  return ContigoLanguage.translate('Campo obligatorio');
                if (controller == phone &&
                    value.isNotEmpty &&
                    !RegExp(r'^(\+504)?[0-9]{8}$').hasMatch(value)) {
                  return ContigoLanguage.translate(
                      'Ingresa ocho dígitos (opcional +504)');
                }
                if (controller == email &&
                    value.isNotEmpty &&
                    !RegExp(r'^[^@ ]+@[^@ ]+\.[^@ ]+$').hasMatch(value)) {
                  return ContigoLanguage.translate(
                      'Correo electrónico inválido');
                }
                return null;
              }));

  Future<void> _save() async {
    if (busy || loadingRelationships || relationships.isEmpty) return;
    if (!form.currentState!.validate()) return;
    if (relationship == null || !confirmLegal) {
      setState(() => error = ContigoLanguage.translate(
          'Selecciona el parentesco y confirma tu responsabilidad legal.'));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.api.post('/pacientes/${widget.patientId}/tutores', {
        'esLaCuentaActual': true,
        'nombres': names.text.trim(),
        'apellidos': surnames.text.trim(),
        'parentesco': relationship,
        'telefono': phone.text.trim(),
        'correo': email.text.trim(),
        'direccion': address.text.trim(),
        'esResponsableLegal': true,
        'confirmoResponsableLegal': true,
      });
      if (!mounted) return;
      if (addOtherGuardian) {
        await Navigator.pushReplacement<void, void>(
            context,
            MaterialPageRoute(
                builder: (_) => SecondaryGuardianPage(
                    session: widget.session,
                    patientId: widget.patientId,
                    childName: widget.childName)));
      } else {
        await Navigator.pushReplacement<void, void>(
            context,
            MaterialPageRoute(
                builder: (_) => NewRequestPage(
                    session: widget.session,
                    patientId: widget.patientId,
                    patientName: widget.childName)));
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FamilyPrototypeShell(
        title: 'Registrar responsable legal',
        child: ListView(padding: const EdgeInsets.all(18), children: [
          const SizedBox(height: 8),
          Form(
              key: form,
              child: Column(children: [
                _entry(names, 'Nombres *'),
                _entry(surnames, 'Apellidos *'),
                if (loadingRelationships) const LinearProgressIndicator(),
                if (!loadingRelationships && relationships.isEmpty) ...[
                  const ContigoText('No se pudieron cargar los parentescos.'),
                  TextButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar')),
                ],
                DropdownButtonFormField<String>(
                    initialValue: relationship,
                    isExpanded: true,
                    decoration: fieldDecoration('Parentesco *'),
                    items: [
                      for (final r in relationships)
                        DropdownMenuItem(
                            value: r['codigo'].toString(),
                            child: ContigoText(r['etiqueta'].toString()))
                    ],
                    onChanged: loadingRelationships
                        ? null
                        : (v) => setState(() => relationship = v)),
                const SizedBox(height: 12),
                _entry(phone, 'Teléfono (+504) *',
                    keyboard: TextInputType.phone),
                _entry(email, 'Correo electrónico *',
                    keyboard: TextInputType.emailAddress),
                _entry(address, 'Dirección *'),
              ])),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: confirmLegal,
            onChanged: (v) => setState(() => confirmLegal = v ?? false),
            title: const ContigoText(
                'Confirmo que soy responsable legal del niño o niña.'),
          ),
          TextButton.icon(
            onPressed: busy
                ? null
                : () => setState(() => addOtherGuardian = !addOtherGuardian),
            icon: Icon(addOtherGuardian ? Icons.check_circle : Icons.add),
            label: const ContigoText('Agregar otro padre o tutor'),
            style: TextButton.styleFrom(
                backgroundColor: ContigoColors.rosa,
                foregroundColor: ContigoColors.vino),
          ),
          if (addOtherGuardian)
            const ContigoText(
                'Al guardar este responsable, podrás registrar el otro tutor.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12)),
          if (error != null) ErrorNotice(error!),
          if (busy) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          FamilyPrimaryButton(
              label: 'Guardar y continuar',
              onPressed: busy || loadingRelationships || relationships.isEmpty
                  ? null
                  : _save),
        ]),
      );
}

/// Tutor adicional: se crea un vínculo real, nunca reemplaza al responsable legal.
class SecondaryGuardianPage extends StatefulWidget {
  final Session session;
  final String patientId;
  final String childName;

  /// Desde la pantalla del niño: al guardar regresa con `true` en lugar de
  /// seguir a la solicitud.
  final bool returnOnSave;
  const SecondaryGuardianPage(
      {super.key,
      required this.session,
      required this.patientId,
      required this.childName,
      this.returnOnSave = false});
  @override
  State<SecondaryGuardianPage> createState() => _SecondaryGuardianPageState();
}

class _SecondaryGuardianPageState extends State<SecondaryGuardianPage> {
  final form = GlobalKey<FormState>();
  final names = TextEditingController();
  final surnames = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final address = TextEditingController();
  List<Map<String, dynamic>> relationships = [];
  String? relationship, error;
  bool busy = false, loadingRelationships = false;
  bool additionalLegal = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (loadingRelationships) return;
    setState(() {
      loadingRelationships = true;
      error = null;
    });
    try {
      final result = await widget.session.api.get('/catalogos/parentesco');
      if (!mounted) return;
      setState(() => relationships = (result as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList());
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loadingRelationships = false);
    }
  }

  @override
  void dispose() {
    names.dispose();
    surnames.dispose();
    phone.dispose();
    email.dispose();
    address.dispose();
    super.dispose();
  }

  void _next() {
    if (widget.returnOnSave) {
      Navigator.pop(context, true);
      return;
    }
    Navigator.pushReplacement<void, void>(
        context,
        MaterialPageRoute(
            builder: (_) => NewRequestPage(
                session: widget.session,
                patientId: widget.patientId,
                patientName: widget.childName)));
  }

  Future<void> _save() async {
    if (busy || loadingRelationships || relationships.isEmpty) return;
    if (!(form.currentState?.validate() ?? false)) return;
    if (relationship == null) {
      setState(
          () => error = ContigoLanguage.translate('Selecciona el parentesco.'));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.api.post('/pacientes/${widget.patientId}/tutores', {
        'esLaCuentaActual': false,
        'nombres': names.text.trim(),
        'apellidos': surnames.text.trim(),
        'parentesco': relationship,
        'telefono': phone.text.trim(),
        'correo': email.text.trim(),
        'direccion': address.text.trim(),
        'esResponsableLegal': additionalLegal,
        if (additionalLegal) 'confirmoResponsableLegal': true,
      });
      if (mounted) _next();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FamilyPrototypeShell(
        title: 'Agregar otro padre o tutor',
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const ContigoText('Datos del tutor adicional',
              style: TextStyle(
                  color: ContigoColors.vinoOscuro,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Form(
              key: form,
              child: Column(children: [
                FamilyInput(
                    controller: names,
                    hint: 'Nombres *',
                    icon: Icons.person_outline),
                FamilyInput(
                    controller: surnames,
                    hint: 'Apellidos *',
                    icon: Icons.person_outline),
                if (loadingRelationships) const LinearProgressIndicator(),
                if (!loadingRelationships && relationships.isEmpty) ...[
                  const ContigoText('No se pudieron cargar los parentescos.'),
                  TextButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const ContigoText('Reintentar')),
                ],
                DropdownButtonFormField<String>(
                    initialValue: relationship,
                    decoration: fieldDecoration('Parentesco *',
                        icon: Icons.people_outline),
                    isExpanded: true,
                    items: [
                      for (final item in relationships)
                        DropdownMenuItem(
                            value: item['codigo'].toString(),
                            child: ContigoText(item['etiqueta'].toString()))
                    ],
                    onChanged: busy || loadingRelationships
                        ? null
                        : (v) => setState(() => relationship = v)),
                const SizedBox(height: 10),
                FamilyInput(
                    controller: phone,
                    hint: 'Teléfono (+504) *',
                    icon: Icons.phone_outlined,
                    keyboard: TextInputType.phone,
                    validator: (v) =>
                        RegExp(r'^(\+504)?[0-9]{8}$').hasMatch(v?.trim() ?? '')
                            ? null
                            : 'Ingresa un teléfono válido'),
                FamilyInput(
                    controller: email,
                    hint: 'Correo electrónico *',
                    icon: Icons.mail_outline,
                    keyboard: TextInputType.emailAddress,
                    validator: (v) => RegExp(r'^[^@ ]+@[^@ ]+\.[^@ ]+$')
                            .hasMatch(v?.trim() ?? '')
                        ? null
                        : 'Correo inválido'),
                FamilyInput(
                    controller: address,
                    hint: 'Dirección *',
                    icon: Icons.home_outlined),
              ])),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: additionalLegal,
            onChanged: busy
                ? null
                : (value) => setState(() => additionalLegal = value ?? false),
            title: const ContigoText(
                'Confirmo que este tutor también es responsable legal del niño o niña.'),
          ),
          if (error != null) ErrorNotice(error!),
          if (busy) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          FamilyPrimaryButton(
              label: widget.returnOnSave
                  ? 'Guardar tutor'
                  : 'Guardar tutor y continuar',
              onPressed: busy || loadingRelationships || relationships.isEmpty
                  ? null
                  : _save),
          if (!widget.returnOnSave)
            TextButton(
                onPressed: busy ? null : _next,
                child: const ContigoText('Omitir tutor adicional')),
        ]),
      );
}

/// Utiliza la foto privada real del niño cuando el backend la haya registrado.
/// La API autoriza el acceso y devuelve una URL firmada temporal.
class _PatientPortrait extends StatefulWidget {
  final Session session;
  final String? photoId;
  const _PatientPortrait({required this.session, this.photoId});
  @override
  State<_PatientPortrait> createState() => _PatientPortraitState();
}

class _PatientPortraitState extends State<_PatientPortrait> {
  Future<String?>? photoUrl;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _PatientPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoId != widget.photoId) _load();
  }

  void _load() {
    final id = widget.photoId;
    if (id == null || id.isEmpty) {
      photoUrl = Future<String?>.value(null);
    } else {
      photoUrl = widget.session.api
          .get('/archivos/$id/url')
          .then((v) => v is Map ? v['url']?.toString() : null)
          .catchError((Object _) => null);
    }
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
            width: 65,
            height: 66,
            child: FutureBuilder<String?>(
                future: photoUrl,
                builder: (context, snap) {
                  final url = snap.data;
                  if (url == null || url.isEmpty) {
                    return const ColoredBox(
                        color: ContigoColors.azul,
                        child: Icon(Icons.child_care_rounded,
                            size: 34, color: ContigoColors.vino));
                  }
                  return Image.network(url,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const ColoredBox(
                              color: ContigoColors.azul,
                              child: Icon(Icons.child_care_rounded,
                                  color: ContigoColors.vino)));
                })),
      );
}
