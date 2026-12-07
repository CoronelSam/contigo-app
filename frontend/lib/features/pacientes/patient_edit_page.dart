import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/family_prototype_shell.dart';
import 'family_errors.dart';

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

String _text(Object? value) => value?.toString().trim() ?? '';

/// Fecha `AAAA-MM-DD` como la espera el backend.
String patientDateText(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Solo lo que cambió respecto de [original] (la respuesta de GET /pacientes/:id),
/// listo para PATCH /pacientes/:id. Los textos vacíos opcionales viajan como
/// `null`; departamento y municipio viajan juntos porque el backend los valida
/// en pareja.
Map<String, dynamic> patientChanges(
  Map<String, dynamic> original, {
  required String names,
  required String fatherSurname,
  required String motherSurname,
  required String birthDate,
  required String sex,
  required String? department,
  required String? town,
  required String address,
}) {
  final changes = <String, dynamic>{};
  void text(String key, String value, {bool optional = false}) {
    final next = value.trim();
    if (next == _text(original[key])) return;
    changes[key] = optional && next.isEmpty ? null : next;
  }

  text('nombres', names);
  text('apellidoPaterno', fatherSurname);
  text('apellidoMaterno', motherSurname, optional: true);
  if (birthDate != _text(original['fechaNacimiento'])) {
    changes['fechaNacimiento'] = birthDate;
  }
  if (sex != _text(original['sexo'])) changes['sexo'] = sex;
  final oldTown = _text(_map(original['municipio'])['codigo']);
  if (town != null && town.isNotEmpty && town != oldTown) {
    changes['departamentoCodigo'] = department;
    changes['municipioCodigo'] = town;
  }
  text('direccion', address, optional: true);
  return changes;
}

/// Mensajes de PATCH /pacientes/:id para la familia.
String patientEditErrorText(Object error) => familyErrorText(error, const {
  'PACIENTE_EDICION_BLOQUEADA':
      'Los datos de este niño o niña ya están en revisión y no se pueden cambiar desde la app. Si hay que corregir algo, escribe al Equipo CONTIGO en Mensajes.',
  'VALIDACION': 'Revisa los datos: hay un campo con un formato que no se acepta.',
  'NO_ENCONTRADO':
      'No encontramos a este niño o niña. Actualiza la pantalla e inténtalo de nuevo.',
});

/// Editar los datos de un niño (PATCH /pacientes/:id). Mismos campos que al
/// registrarlo; solo se envía lo que cambió. La familia puede hacerlo mientras
/// ninguna solicitud del niño pasó a revisión.
class PatientEditPage extends StatefulWidget {
  final Session session;
  final Map<String, dynamic> patient;
  const PatientEditPage({
    super.key,
    required this.session,
    required this.patient,
  });
  @override
  State<PatientEditPage> createState() => _PatientEditPageState();
}

class _PatientEditPageState extends State<PatientEditPage> {
  final form = GlobalKey<FormState>();
  late final names = TextEditingController(
    text: _text(widget.patient['nombres']),
  );
  late final father = TextEditingController(
    text: _text(widget.patient['apellidoPaterno']),
  );
  late final mother = TextEditingController(
    text: _text(widget.patient['apellidoMaterno']),
  );
  late final address = TextEditingController(
    text: _text(widget.patient['direccion']),
  );
  late DateTime? birth = DateTime.tryParse(
    _text(widget.patient['fechaNacimiento']),
  );
  late String sex = widget.patient['sexo'] == 'masculino'
      ? 'masculino'
      : 'femenino';
  late String? department = _nonEmpty(
    _map(widget.patient['departamento'])['codigo'],
  );
  late String? town = _nonEmpty(_map(widget.patient['municipio'])['codigo']);
  List<Map<String, dynamic>> departments = [], towns = [];
  bool saving = false, locked = false;
  bool loadingDepartments = false, loadingTowns = false;
  String? error;
  bool attempted = false;

  static String? _nonEmpty(Object? value) {
    final text = _text(value);
    return text.isEmpty ? null : text;
  }

  @override
  void initState() {
    super.initState();
    for (final c in [names, father, mother, address]) {
      c.addListener(_clearError);
    }
    _departments();
    final code = department;
    if (code != null) _towns(code, keepTown: true);
  }

  void _clearError() {
    if (error != null && mounted) setState(() => error = null);
  }

  @override
  void dispose() {
    for (final c in [names, father, mother, address]) {
      c.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> _list(dynamic value) => value is List
      ? value.whereType<Map>().map(Map<String, dynamic>.from).toList()
      : [];

  Future<void> _departments() async {
    setState(() => loadingDepartments = true);
    try {
      final result = await widget.session.api.get('/catalogos/departamentos');
      if (mounted) setState(() => departments = _list(result));
    } catch (e) {
      if (mounted) setState(() => error = patientEditErrorText(e));
    } finally {
      if (mounted) setState(() => loadingDepartments = false);
    }
  }

  Future<void> _towns(String code, {bool keepTown = false}) async {
    setState(() {
      department = code;
      if (!keepTown) town = null;
      towns = [];
      loadingTowns = true;
    });
    try {
      final result = await widget.session.api.get(
        '/catalogos/departamentos/$code/municipios',
      );
      if (mounted && department == code) setState(() { towns = _list(result); error = null; });
    } catch (e) {
      if (mounted) setState(() => error = patientEditErrorText(e));
    } finally {
      if (mounted && department == code) setState(() => loadingTowns = false);
    }
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: birth ?? DateTime(now.year - 8),
      firstDate: DateTime(1900),
      lastDate: now,
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (picked != null && mounted) setState(() { birth = picked; error = null; });
  }

  Future<void> _save() async {
    if (saving || locked) return;
    setState(() => attempted = true);
    if (!(form.currentState?.validate() ?? false)) return;
    if (birth == null || department == null || town == null) {
      setState(
        () => error =
            'Selecciona fecha de nacimiento, departamento y municipio.',
      );
      return;
    }
    final changes = patientChanges(
      widget.patient,
      names: names.text,
      fatherSurname: father.text,
      motherSurname: mother.text,
      birthDate: patientDateText(birth!),
      sex: sex,
      department: department,
      town: town,
      address: address.text,
    );
    if (changes.isEmpty) {
      setState(() => error = 'No hay cambios para guardar.');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.session.api.patch(
        '/pacientes/${widget.patient['id']}',
        changes,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = patientEditErrorText(e);
        locked =
            e is ApiException && e.code == 'PACIENTE_EDICION_BLOQUEADA';
      });
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool requiredField = true,
    IconData icon = Icons.person_outline,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: !locked,
      textCapitalization: TextCapitalization.words,
      decoration: fieldDecoration(label, icon: icon),
      validator: (v) => requiredField && (v == null || v.trim().isEmpty)
          ? ContigoLanguage.translate('Campo obligatorio')
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final busy = saving || loadingDepartments || loadingTowns;
    // Mientras llegan los catálogos solo se muestra el valor si está en la lista.
    final knownDepartment = departments.any((d) => d['codigo'] == department);
    final knownTown = towns.any((m) => m['codigo'] == town);
    // ContigoLanguage traduce el prefijo «Nacimiento: ».
    final date = birth;
    final birthLabel = date == null
        ? 'Fecha de nacimiento *'
        : 'Nacimiento: ${date.day}/${date.month}/${date.year}';
    return FamilyPrototypeShell(
      title: 'Editar datos del niño o niña',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Form(
            key: form,
            autovalidateMode: attempted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: Column(
              children: [
                _field(names, 'Nombres *'),
                _field(father, 'Apellido paterno *'),
                _field(mother, 'Apellido materno *'),
                Card(
                  child: ListTile(
                    enabled: !locked,
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: ContigoText(birthLabel),
                    trailing: const Icon(
                      Icons.calendar_month_rounded,
                      color: ContigoColors.vino,
                    ),
                    onTap: _pickBirth,
                  ),
                ),
                if (attempted && birth == null)
                  const Padding(padding: EdgeInsets.only(top: 4, bottom: 6),
                    child: ContigoText('Selecciona la fecha de nacimiento', style: TextStyle(color: Colors.red))),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: sex,
                  isExpanded: true,
                  decoration: fieldDecoration('Sexo *', icon: Icons.wc_outlined),
                  items: const [
                    DropdownMenuItem(
                      value: 'femenino',
                      child: ContigoText('Femenino'),
                    ),
                    DropdownMenuItem(
                      value: 'masculino',
                      child: ContigoText('Masculino'),
                    ),
                  ],
                  onChanged: locked
                      ? null
                      : (v) {
                          if (v != null) setState(() { sex = v; error = null; });
                        },
                ),
                const SizedBox(height: 12),
                if (loadingDepartments) const LinearProgressIndicator(),
                DropdownButtonFormField<String>(
                  key: ValueKey('department_${departments.length}'),
                  initialValue: knownDepartment ? department : null,
                  isExpanded: true,
                  validator: (v) => v == null ? ContigoLanguage.translate('Selecciona el departamento') : null,
                  decoration: fieldDecoration(
                    'Departamento *',
                    icon: Icons.location_on_outlined,
                  ),
                  items: [
                    for (final d in departments)
                      DropdownMenuItem(
                        value: d['codigo'].toString(),
                        child: ContigoText(d['nombre'].toString()),
                      ),
                  ],
                  onChanged: locked || loadingDepartments
                      ? null
                      : (v) {
                          if (v != null && v != department) _towns(v);
                        },
                ),
                const SizedBox(height: 12),
                if (loadingTowns) const LinearProgressIndicator(),
                DropdownButtonFormField<String>(
                  key: ValueKey('town_${department}_${towns.length}'),
                  initialValue: knownTown ? town : null,
                  isExpanded: true,
                  validator: (v) => v == null ? ContigoLanguage.translate('Selecciona el municipio') : null,
                  decoration: fieldDecoration(
                    'Municipio *',
                    icon: Icons.location_on_outlined,
                  ),
                  items: [
                    for (final m in towns)
                      DropdownMenuItem(
                        value: m['codigo'].toString(),
                        child: ContigoText(m['nombre'].toString()),
                      ),
                  ],
                  onChanged: locked || loadingTowns
                      ? null
                      : (v) => setState(() { town = v; error = null; }),
                ),
                const SizedBox(height: 12),
                _field(address, 'Dirección (opcional)', requiredField: false, icon: Icons.home_outlined),
              ],
            ),
          ),
          if (error != null) ErrorNotice(error!),
          if (saving) const LinearProgressIndicator(),
          const SizedBox(height: 10),
          FamilyPrimaryButton(
            label: 'Guardar cambios',
            onPressed: busy || locked ? null : _save,
          ),
        ],
      ),
    );
  }
}
