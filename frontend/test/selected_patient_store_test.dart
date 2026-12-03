import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:contigo_frontend/core/auth/session.dart';
import 'package:contigo_frontend/features/pacientes/selected_patient_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('la selección persiste solo el ID y queda aislada por cuenta', () async {
    final familyA = Session()..user = {'id': 'account-a'};
    final familyB = Session()..user = {'id': 'account-b'};
    try {
      await SelectedPatientStore.save(familyA, 'child-123');
      expect(await SelectedPatientStore.read(familyA), 'child-123');
      expect(await SelectedPatientStore.read(familyB), isNull);
      await SelectedPatientStore.clear(familyA);
      expect(await SelectedPatientStore.read(familyA), isNull);
    } finally {
      familyA.api.dispose();
      familyA.dispose();
      familyB.api.dispose();
      familyB.dispose();
    }
  });
}
