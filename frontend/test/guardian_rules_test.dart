import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/i18n/traducciones/familia_en.dart';
import 'package:contigo_frontend/features/pacientes/guardian_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _guardian(
  String id, {
  bool legal = false,
  bool account = false,
  bool mine = false,
}) => {
  'id': id,
  'nombres': 'Tutor',
  'apellidos': 'Ficticio $id',
  'parentesco': 'madre',
  'telefono': '+50499990000',
  'correo': 'tutor$id@ejemplo.test',
  'direccion': 'Colonia de prueba',
  'esResponsableLegal': legal,
  'tieneCuenta': account || mine,
  'esLaCuentaActual': mine,
};

void main() {
  group('quitar un tutor (DELETE /pacientes/:id/tutores/:tutorId)', () {
    test('nunca deja al niño sin responsable legal', () {
      final own = _guardian('1', legal: true, mine: true);
      final onlyLegal = _guardian('2', legal: true);
      final other = _guardian('3');
      expect(
        guardianRemovalLock(onlyLegal, [onlyLegal, other]),
        GuardianLock.lastLegalGuardian,
      );
      // Con otro responsable legal sí se puede quitar.
      expect(guardianRemovalLock(onlyLegal, [own, onlyLegal, other]), isNull);
      expect(guardianRemovalLock(other, [own, onlyLegal, other]), isNull);
    });

    test('la familia no quita su propio vínculo ni el de otra cuenta', () {
      final own = _guardian('1', legal: true, mine: true);
      final otherAccount = _guardian('2', account: true);
      expect(
        guardianRemovalLock(own, [own, otherAccount]),
        GuardianLock.ownAccount,
      );
      expect(
        guardianRemovalLock(otherAccount, [own, otherAccount]),
        GuardianLock.otherAccount,
      );
    });

    test('solo se editan tutores sin cuenta o el de la cuenta actual', () {
      expect(canEditGuardian(_guardian('1', mine: true)), isTrue);
      expect(canEditGuardian(_guardian('2')), isTrue);
      expect(canEditGuardian(_guardian('3', account: true)), isFalse);
    });

    test('detecta si hay responsable legal', () {
      expect(hasLegalGuardian([_guardian('1')]), isFalse);
      expect(
        hasLegalGuardian([_guardian('1'), _guardian('2', legal: true)]),
        isTrue,
      );
    });
  });

  group('editar un tutor (PATCH /tutores/:id)', () {
    final original = _guardian('1');

    test('solo envía lo que cambió', () {
      expect(
        guardianChanges(
          original,
          names: ' Tutor ',
          surnames: 'Ficticio 1',
          relationship: 'madre',
          phone: '9999-0000',
          email: 'TUTOR1@ejemplo.test',
          address: 'Colonia  de prueba',
        ),
        isEmpty,
      );
      expect(
        guardianChanges(
          original,
          names: 'Tutora',
          surnames: 'Ficticio 1',
          relationship: 'abuela',
          phone: '3333 4444',
          email: 'nuevo@ejemplo.test',
          address: 'Otra colonia',
        ),
        {
          'nombres': 'Tutora',
          'parentesco': 'abuela',
          'telefono': '+50433334444',
          'correo': 'nuevo@ejemplo.test',
          'direccion': 'Otra colonia',
        },
      );
    });

    test('un campo opcional vaciado se borra con null', () {
      final changes = guardianChanges(
        original,
        names: 'Tutor',
        surnames: 'Ficticio 1',
        relationship: 'madre',
        phone: '',
        email: '',
        address: '',
      );
      expect(changes, {'telefono': null, 'correo': null, 'direccion': null});
    });

    test('teléfono de Honduras como lo acepta el backend', () {
      expect(isValidGuardianPhone('9999-0000'), isTrue);
      expect(isValidGuardianPhone('+504 9999 0000'), isTrue);
      expect(isValidGuardianPhone('50499990000'), isTrue);
      expect(isValidGuardianPhone('+52 55 1234 5678'), isFalse);
      expect(isValidGuardianPhone('1234'), isFalse);
      expect(validateGuardianPhone(''), 'Campo obligatorio');
      expect(validateGuardianEmail('malo'), 'Correo electrónico inválido');
      expect(validateGuardianEmail('ok@ejemplo.test'), isNull);
    });
  });

  test('errores y avisos de tutores en palabras para la familia', () {
    for (final code in [
      'TUTOR_ULTIMO_RESPONSABLE',
      'TUTOR_VINCULO_PROPIO',
      'TUTOR_DE_OTRA_CUENTA',
      'NO_ENCONTRADO',
      'VALIDACION',
    ]) {
      final text = guardianErrorText(ApiException('x', 409, code));
      expect(text, isNot('x'), reason: code);
      expect(familiaEnglish.containsKey(text), isTrue, reason: code);
    }
    for (final lock in GuardianLock.values) {
      expect(
        familiaEnglish.containsKey(guardianLockText(lock)),
        isTrue,
        reason: '$lock',
      );
    }
  });
}
