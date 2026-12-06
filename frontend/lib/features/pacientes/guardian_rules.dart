import 'family_errors.dart';

/// Reglas para editar o quitar a un padre, madre o tutor desde la familia.
/// Siguen a PATCH /tutores/:id y DELETE /pacientes/:id/tutores/:tutorId; el
/// backend sigue siendo quien decide.

/// Por qué la familia no puede quitar a un tutor.
enum GuardianLock {
  /// Es el perfil de la cuenta actual (409 TUTOR_VINCULO_PROPIO).
  ownAccount,

  /// Tiene su propia cuenta (409 TUTOR_DE_OTRA_CUENTA).
  otherAccount,

  /// Es el único responsable legal (409 TUTOR_ULTIMO_RESPONSABLE).
  lastLegalGuardian,
}

bool _yes(Object? value) => value == true;

bool hasLegalGuardian(List<Map<String, dynamic>> guardians) =>
    guardians.any((g) => _yes(g['esResponsableLegal']));

/// null si la familia puede quitar el vínculo; si no, el motivo.
GuardianLock? guardianRemovalLock(
  Map<String, dynamic> guardian,
  List<Map<String, dynamic>> guardians,
) {
  if (_yes(guardian['esLaCuentaActual'])) return GuardianLock.ownAccount;
  if (_yes(guardian['tieneCuenta'])) return GuardianLock.otherAccount;
  final legalGuardians = guardians
      .where((g) => _yes(g['esResponsableLegal']))
      .length;
  if (_yes(guardian['esResponsableLegal']) && legalGuardians <= 1) {
    return GuardianLock.lastLegalGuardian;
  }
  return null;
}

/// La familia no edita el perfil de otra cuenta.
bool canEditGuardian(Map<String, dynamic> guardian) =>
    !(_yes(guardian['tieneCuenta']) && !_yes(guardian['esLaCuentaActual']));

String guardianLockText(GuardianLock lock) => switch (lock) {
  GuardianLock.ownAccount =>
    'Eres tú: no puedes quitar tu propio vínculo con el niño o niña.',
  GuardianLock.otherAccount =>
    'Tiene su propia cuenta: solo esa persona o el Equipo Vanguardia pueden cambiar sus datos o quitarla.',
  GuardianLock.lastLegalGuardian =>
    'Es el único responsable legal: agrega otro responsable legal antes de quitarlo.',
};

/// Igual que `normalizarTelefono` del backend. Los tutores solo admiten
/// teléfonos de Honduras (+504 y 8 dígitos).
String normalizeGuardianPhone(String value) {
  final clean = value.trim().replaceAll(RegExp(r'[\s().-]'), '');
  if (RegExp(r'^\d{8}$').hasMatch(clean)) return '+504$clean';
  if (RegExp(r'^504\d{8}$').hasMatch(clean)) return '+$clean';
  return clean;
}

bool isValidGuardianPhone(String value) =>
    RegExp(r'^\+504\d{8}$').hasMatch(normalizeGuardianPhone(value));

String? validateRequiredText(String? value) =>
    (value ?? '').trim().isEmpty ? 'Campo obligatorio' : null;

String? validateGuardianPhone(String? value) {
  final phone = (value ?? '').trim();
  if (phone.isEmpty) return 'Campo obligatorio';
  return isValidGuardianPhone(phone)
      ? null
      : 'Ingresa ocho dígitos (opcional +504)';
}

String? validateGuardianEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Campo obligatorio';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) &&
          email.length <= 254
      ? null
      : 'Correo electrónico inválido';
}

String _clean(Object? value) =>
    (value?.toString() ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');

/// Cuerpo de PATCH /tutores/:id: solo los campos que cambiaron. Un campo
/// opcional que se vacía se envía como null (el backend lo borra). Si el
/// resultado está vacío no hay que llamar al backend (400 SIN_CAMBIOS).
Map<String, dynamic> guardianChanges(
  Map<String, dynamic> original, {
  required String names,
  required String surnames,
  required String? relationship,
  required String phone,
  required String email,
  required String address,
}) {
  final changes = <String, dynamic>{};
  void text(String key, String value, {bool optional = false}) {
    final now = _clean(value);
    if (now != _clean(original[key])) {
      changes[key] = optional && now.isEmpty ? null : now;
    }
  }

  text('nombres', names);
  text('apellidos', surnames);
  if (relationship != null &&
      relationship.isNotEmpty &&
      relationship != original['parentesco']) {
    changes['parentesco'] = relationship;
  }
  final phoneNow = phone.trim().isEmpty ? '' : normalizeGuardianPhone(phone);
  final phoneBefore = _clean(original['telefono']).isEmpty
      ? ''
      : normalizeGuardianPhone(original['telefono'].toString());
  if (phoneNow != phoneBefore) {
    changes['telefono'] = phoneNow.isEmpty ? null : phoneNow;
  }
  final emailNow = email.trim().toLowerCase();
  final emailBefore = _clean(original['correo']).toLowerCase();
  if (emailNow != emailBefore) {
    changes['correo'] = emailNow.isEmpty ? null : emailNow;
  }
  text('direccion', address, optional: true);
  return changes;
}

/// Errores de tutores en palabras para la familia.
String guardianErrorText(Object error) => familyErrorText(error, const {
  'TUTOR_ULTIMO_RESPONSABLE':
      'El niño o niña debe tener al menos un responsable legal. Agrega otro responsable legal antes de quitar a esta persona.',
  'TUTOR_VINCULO_PROPIO':
      'No puedes quitar tu propio vínculo: perderías el acceso a la información del niño o niña.',
  'TUTOR_DE_OTRA_CUENTA':
      'Esta persona tiene su propia cuenta. Solo ella o el Equipo Vanguardia pueden cambiar sus datos.',
  'NO_ENCONTRADO':
      'No encontramos a esta persona entre los tutores del niño o niña. Actualiza la pantalla.',
  'VALIDACION':
      'Revisa los datos: hay un campo con un formato que no se acepta.',
});
