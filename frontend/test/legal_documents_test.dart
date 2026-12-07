import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/access/legal_documents.dart';

void main() {
  test('el registro requiere documentos legales vigentes', () {
    // Si CI no proporciona los tres parámetros, NO puede registrarse una
    // aceptación con una versión ficticia.
    if (ContigoLegalDocuments.termsUrl.isEmpty ||
        ContigoLegalDocuments.privacyUrl.isEmpty ||
        ContigoLegalDocuments.version.isEmpty) {
      expect(ContigoLegalDocuments.configured, false);
    }
  });

  testWidgets('sin configuración presenta aceptación deshabilitada',
      (tester) async {
    if (ContigoLegalDocuments.configured) return;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LegalAcceptanceFields(
            onChanged: (_) {},
            disabled: false,
          ),
        ),
      ),
    );

    expect(find.text('Acepto términos y privacidad'), findsOneWidget);
    expect(
      find.text(
          'Configura los documentos legales oficiales para habilitar el registro.'),
      findsOneWidget,
    );
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged,
      isNull,
    );
  });
}
