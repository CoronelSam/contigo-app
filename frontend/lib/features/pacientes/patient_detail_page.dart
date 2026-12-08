import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/i18n/followup_labels.dart' show familyPhoneLabel;
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import '../familia/widgets/family_prototype_shell.dart';
import 'guardian_rules.dart';
import 'patient_edit_page.dart';
import 'patient_photo.dart';
import 'patients_page.dart' show SecondaryGuardianPage;

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _maps(dynamic value) =>
    value is List ? value.whereType<Map>().map(_map).toList() : [];

/// Datos del niño (F9): foto, y padres, madres y tutores con sus acciones.
/// Desde aquí se sigue a la solicitud con `onOpenRequest`, que decide la lista.
class PatientDetailPage extends StatefulWidget {
  final Session session;
  final String patientId;
  final String initialName;
  final Future<void> Function()? onOpenRequest;
  const PatientDetailPage({
    super.key,
    required this.session,
    required this.patientId,
    required this.initialName,
    this.onOpenRequest,
  });
  @override
  State<PatientDetailPage> createState() => _PatientDetailPageState();
}

class _PatientDetailPageState extends State<PatientDetailPage> {
  final ImagePicker _picker = ImagePicker();
  Map<String, dynamic>? patient;
  List<Map<String, dynamic>> relationships = [];
  bool loading = true, busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = patient == null;
      error = null;
    });
    try {
      final detail = await widget.session.api.get(
        '/pacientes/${widget.patientId}',
      );
      if (mounted) setState(() => patient = _map(detail));
    } catch (e) {
      if (mounted) setState(() => error = guardianErrorText(e));
    }
    try {
      final catalog = await widget.session.api.get(
        '/catalogos/parentesco?idioma=${ContigoLanguage.current.value}',
      );
      if (mounted) setState(() => relationships = _maps(catalog));
    } catch (_) {
      // Sin catálogo se muestra el código del parentesco; no bloquea la pantalla.
    }
    if (mounted) setState(() => loading = false);
  }

  String _relationshipLabel(Object? code) {
    for (final item in relationships) {
      if (item['codigo'] == code) return item['etiqueta']?.toString() ?? '';
    }
    return (code?.toString() ?? '').replaceAll('_', ' ');
  }

  Future<void> _changePhoto() async {
    if (busy) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const ContigoText('Tomar foto'),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const ContigoText('Elegir de la galería'),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final photo = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      final problem = patientPhotoProblem(bytes);
      if (problem != null) {
        if (mounted) setState(() => error = problem);
        return;
      }
      final updated = await uploadPatientPhoto(
        widget.session.api,
        widget.patientId,
        bytes,
      );
      if (!mounted) return;
      setState(() => patient = updated);
      showMessage(context, 'Foto actualizada');
    } catch (e) {
      if (mounted) setState(() => error = patientPhotoErrorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _edit(Map<String, dynamic> guardian) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GuardianEditPage(
          session: widget.session,
          guardian: guardian,
          relationships: relationships,
        ),
      ),
    );
    if (saved == true && mounted) {
      showMessage(context, 'Datos del tutor actualizados');
      await _load();
    }
  }

  Future<void> _editPatient() async {
    final data = patient;
    if (data == null || busy) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PatientEditPage(session: widget.session, patient: data),
      ),
    );
    if (saved == true && mounted) {
      showMessage(context, 'Datos del niño o niña actualizados');
      await _load();
    }
  }

  Future<void> _remove(Map<String, dynamic> guardian) async {
    if (busy) return;
    final name = '${guardian['nombres'] ?? ''} ${guardian['apellidos'] ?? ''}'
        .trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const ContigoText('¿Quitar a este tutor?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const ContigoText(
              'Dejará de estar vinculado a este niño o niña. Sus datos no se borran '
              'y puedes volver a agregarlo después.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const ContigoText('Cancelar'),
          ),
          TextButton(
            key: const ValueKey('confirm_remove_guardian'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const ContigoText('Sí, quitar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.api.delete(
        '/pacientes/${widget.patientId}/tutores/${guardian['id']}',
      );
      if (!mounted) return;
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: ContigoText('Tutor quitado'), behavior: SnackBarBehavior.floating, margin: EdgeInsets.only(bottom: 70, left: 16, right: 16), duration: Duration(seconds: 2)));
    } catch (e) {
      if (mounted) setState(() => error = guardianErrorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _addGuardian() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SecondaryGuardianPage(
          session: widget.session,
          patientId: widget.patientId,
          childName: _name,
          returnOnSave: true,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: ContigoText('Tutor agregado correctamente'), behavior: SnackBarBehavior.floating, margin: EdgeInsets.only(bottom: 70, left: 16, right: 16), duration: Duration(seconds: 2)));
    }
  }

  Future<void> _openRequest() async {
    final open = widget.onOpenRequest;
    if (open == null || busy) return;
    await open();
    if (mounted) await _load();
  }

  String get _name =>
      patient?['nombreCompleto']?.toString() ?? widget.initialName;

  Widget _guardianCard(
    Map<String, dynamic> guardian,
    List<Map<String, dynamic>> guardians,
  ) {
    final lock = guardianRemovalLock(guardian, guardians);
    final editable = canEditGuardian(guardian);
    final name = '${guardian['nombres'] ?? ''} ${guardian['apellidos'] ?? ''}'
        .trim();
    final contact = [
      guardian['telefono'] == null ? null : familyPhoneLabel(guardian['telefono']),
      guardian['correo']?.toString(),
    ].where((v) => v != null && v.isNotEmpty).join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            Text(_relationshipLabel(guardian['parentesco'])),
            if (contact.isNotEmpty)
              Text(contact, style: const TextStyle(color: Color(0xFF55515A))),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (guardian['esResponsableLegal'] == true)
                  const _Badge('Responsable legal', ContigoColors.amarillo),
                if (guardian['esLaCuentaActual'] == true)
                  const _Badge('Tu cuenta', ContigoColors.azul),
              ],
            ),
            if (lock != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 6),
                child: ContigoText(
                  guardianLockText(lock),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF55515A),
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (editable)
                  TextButton.icon(
                    onPressed: busy ? null : () => _edit(guardian),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const ContigoText('Editar'),
                  ),
                if (lock == null)
                  TextButton.icon(
                    key: ValueKey('remove_${guardian['id']}'),
                    onPressed: busy ? null : () => _remove(guardian),
                    icon: const Icon(Icons.person_remove_outlined, size: 18),
                    label: const ContigoText('Quitar'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = patient;
    final guardians = _maps(data?['tutores']);
    final age = _map(data?['edad']);
    final years = age['anios'];
    final place = [
      _map(data?['municipio'])['nombre']?.toString(),
      _map(data?['departamento'])['nombre']?.toString(),
    ].where((v) => v != null && v.isNotEmpty).join(', ');
    final hasPhoto = (data?['fotoArchivoId']?.toString() ?? '').isNotEmpty;
    return FamilyPrototypeShell(
      title: 'Datos del niño o niña',
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  Center(
                    child: PatientPhoto(
                      session: widget.session,
                      photoId: data?['fotoArchivoId']?.toString(),
                      size: 120,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: ContigoColors.vinoOscuro,
                    ),
                  ),
                  if (years is num)
                    Text(
                      '$years ${ContigoLanguage.translate(years == 1 ? 'año' : 'años')}',
                      textAlign: TextAlign.center,
                    ),
                  if (place.isNotEmpty)
                    Text(place, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('edit_patient'),
                        onPressed: busy || data == null ? null : _editPatient,
                        icon: const Icon(Icons.edit_outlined),
                        label: const ContigoText('Editar datos'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('change_photo'),
                        onPressed: busy || data == null ? null : _changePhoto,
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: ContigoText(
                          hasPhoto ? 'Cambiar foto' : 'Agregar foto',
                        ),
                      ),
                    ],
                  ),
                  const ContigoText(
                    'Solo tu familia y el equipo que atiende el caso pueden ver esta foto.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                  if (busy) ...[
                    const SizedBox(height: 10),
                    const LinearProgressIndicator(),
                  ],
                  if (error != null) ...[
                    ErrorNotice(error!),
                    if (data == null)
                      TextButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const ContigoText('Reintentar'),
                      ),
                  ],
                  const SizedBox(height: 18),
                  const ContigoText(
                    'Padres, madres y tutores',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: ContigoColors.vinoOscuro,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (data != null && guardians.isEmpty)
                    const ContigoText(
                      'Todavía no hay un responsable legal registrado.',
                    ),
                  for (final guardian in guardians)
                    _guardianCard(guardian, guardians),
                  if (data != null && hasLegalGuardian(guardians))
                    TextButton.icon(
                      onPressed: busy ? null : _addGuardian,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const ContigoText('Agregar otro padre o tutor'),
                    ),
                  if (widget.onOpenRequest != null && data != null) ...[
                    const SizedBox(height: 16),
                    FamilyPrimaryButton(
                      label: hasLegalGuardian(guardians)
                          ? 'Ver o iniciar solicitud'
                          : 'Registrar responsable legal',
                      onPressed: busy ? null : _openRequest,
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(9),
    ),
    child: ContigoText(
      text,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

/// Foto privada del niño con URL firmada temporal (GET /archivos/:id/url).
class PatientPhoto extends StatefulWidget {
  final Session session;
  final String? photoId;
  final double size;
  const PatientPhoto({
    super.key,
    required this.session,
    this.photoId,
    this.size = 65,
  });
  @override
  State<PatientPhoto> createState() => _PatientPhotoState();
}

class _PatientPhotoState extends State<PatientPhoto> {
  Future<String?>? photoUrl;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PatientPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoId != widget.photoId) _load();
  }

  void _load() {
    final id = widget.photoId;
    photoUrl = id == null || id.isEmpty
        ? Future<String?>.value(null)
        : widget.session.api
              .get('/archivos/$id/url')
              .then((v) => v is Map ? v['url']?.toString() : null)
              .catchError((Object _) => null);
  }

  Widget _placeholder() => ColoredBox(
    color: ContigoColors.azul,
    child: Icon(
      Icons.child_care_rounded,
      size: widget.size * 0.5,
      color: ContigoColors.vino,
    ),
  );

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(widget.size / 5),
    child: SizedBox(
      width: widget.size,
      height: widget.size,
      child: FutureBuilder<String?>(
        future: photoUrl,
        builder: (context, snap) {
          final url = snap.data;
          if (url == null || url.isEmpty) return _placeholder();
          return Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _placeholder(),
          );
        },
      ),
    ),
  );
}

/// Editar los datos de un padre, madre o tutor (PATCH /tutores/:id).
/// Mismos campos y reglas que al agregarlo; solo se envía lo que cambió.
class GuardianEditPage extends StatefulWidget {
  final Session session;
  final Map<String, dynamic> guardian;
  final List<Map<String, dynamic>> relationships;
  const GuardianEditPage({
    super.key,
    required this.session,
    required this.guardian,
    this.relationships = const [],
  });
  @override
  State<GuardianEditPage> createState() => _GuardianEditPageState();
}

class _GuardianEditPageState extends State<GuardianEditPage> {
  final form = GlobalKey<FormState>();
  late final names = TextEditingController(
    text: widget.guardian['nombres']?.toString(),
  );
  late final surnames = TextEditingController(
    text: widget.guardian['apellidos']?.toString(),
  );
  late final phone = TextEditingController(
    text: widget.guardian['telefono']?.toString(),
  );
  late final email = TextEditingController(
    text: widget.guardian['correo']?.toString(),
  );
  late final address = TextEditingController(
    text: widget.guardian['direccion']?.toString(),
  );
  late String? relationship = widget.guardian['parentesco']?.toString();
  late List<Map<String, dynamic>> relationships = widget.relationships;
  bool saving = false, loadingRelationships = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (relationships.isEmpty) _loadRelationships();
  }

  @override
  void dispose() {
    for (final c in [names, surnames, phone, email, address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadRelationships() async {
    setState(() => loadingRelationships = true);
    try {
      final catalog = await widget.session.api.get(
        '/catalogos/parentesco?idioma=${ContigoLanguage.current.value}',
      );
      if (mounted) setState(() => relationships = _maps(catalog));
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No se pudieron cargar los parentescos.');
      }
    } finally {
      if (mounted) setState(() => loadingRelationships = false);
    }
  }

  Future<void> _save() async {
    if (saving) return;
    if (!(form.currentState?.validate() ?? false)) return;
    final changes = guardianChanges(
      widget.guardian,
      names: names.text,
      surnames: surnames.text,
      relationship: relationship,
      phone: phone.text,
      email: email.text,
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
        '/tutores/${widget.guardian['id']}',
        changes,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = guardianErrorText(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon,
    String? Function(String?) validator, {
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      inputFormatters: formatters,
      decoration: fieldDecoration(label, icon: icon),
      validator: (v) {
        final message = validator(v);
        return message == null ? null : ContigoLanguage.translate(message);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final known = relationships.any((r) => r['codigo'] == relationship);
    return FamilyPrototypeShell(
      title: 'Editar datos del tutor',
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Form(
            key: form,
            child: Column(
              children: [
                _field(
                  names,
                  'Nombres *',
                  Icons.person_outline,
                  validateRequiredText,
                ),
                _field(
                  surnames,
                  'Apellidos *',
                  Icons.person_outline,
                  validateRequiredText,
                ),
                if (loadingRelationships) const LinearProgressIndicator(),
                DropdownButtonFormField<String>(
                  key: ValueKey('relationship_${relationships.length}'),
                  initialValue: known ? relationship : null,
                  isExpanded: true,
                  decoration: fieldDecoration(
                    'Parentesco *',
                    icon: Icons.people_outline,
                  ),
                  items: [
                    for (final r in relationships)
                      DropdownMenuItem(
                        value: r['codigo'].toString(),
                        child: Text(r['etiqueta'].toString()),
                      ),
                  ],
                  validator: (v) => (v ?? relationship ?? '').isEmpty
                      ? ContigoLanguage.translate('Campo obligatorio')
                      : null,
                  onChanged: saving
                      ? null
                      : (v) => setState(() => relationship = v),
                ),
                const SizedBox(height: 12),
                _field(
                  phone,
                  'Teléfono *',
                  Icons.phone_outlined,
                  validateGuardianPhone,
                  keyboard: TextInputType.phone,
                  formatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                  ],
                ),
                _field(
                  email,
                  'Correo electrónico *',
                  Icons.mail_outline,
                  validateGuardianEmail,
                  keyboard: TextInputType.emailAddress,
                ),
                _field(
                  address,
                  'Dirección (opcional)',
                  Icons.home_outlined,
                  (_) => null,
                ),
              ],
            ),
          ),
          if (error != null) ErrorNotice(error!),
          if (saving) const LinearProgressIndicator(),
          const SizedBox(height: 10),
          FamilyPrimaryButton(
            label: 'Guardar cambios',
            onPressed: saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
