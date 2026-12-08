import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/features/access/legal_demo_documents.dart';
import 'package:contigo_frontend/features/access/legal_documents.dart';

void main() {
  test('sin documentos oficiales usa la versión de demostración', () {
    if (ContigoLegalDocuments.official) return;
    expect(ContigoLegalDocuments.usingDemo, ContigoLegalDocuments.demoAllowed);
    if (ContigoLegalDocuments.usingDemo) {
      expect(ContigoLegalDocuments.version, LegalDemoDocuments.version);
      expect(ContigoLegalDocuments.version.startsWith('demo-'), isTrue);
    } else {
      // Con CONTIGO_LEGAL_DEMO=false no se registra una versión ficticia.
      expect(ContigoLegalDocuments.configured, isFalse);
      expect(ContigoLegalDocuments.version, isEmpty);
    }
  });

  test('la versión de demostración cabe en la columna del backend', () {
    expect(LegalDemoDocuments.version.length, lessThanOrEqualTo(20));
  });

  test('los documentos de demostración existen en español e inglés', () {
    for (final language in ['es', 'en']) {
      for (final doc in [
        LegalDemoDocuments.terms(language),
        LegalDemoDocuments.privacy(language),
      ]) {
        expect(doc.title, isNotEmpty);
        expect(doc.sections, isNotEmpty);
      }
    }
  });

  testWidgets('la aceptación se habilita tras leer los dos documentos demo',
      (tester) async {
    if (!ContigoLegalDocuments.usingDemo) return;
    bool? acceptedValue;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LegalAcceptanceFields(
            onChanged: (value) => acceptedValue = value,
            disabled: false,
          ),
        ),
      ),
    );

    CheckboxListTile checkbox() =>
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile));
    expect(
        find.text('Documentos de demostración: no son los términos oficiales.'),
        findsOneWidget);
    expect(checkbox().onChanged, isNull);

    await tester.tap(find.text('Términos y condiciones'));
    await tester.pumpAndSettle();
    expect(find.text('Términos y condiciones (demostración)'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(checkbox().onChanged, isNull);

    await tester.tap(find.text('Política de privacidad'));
    await tester.pumpAndSettle();
    expect(find.text('Política de privacidad (demostración)'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    expect(checkbox().onChanged, isNotNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(acceptedValue, isTrue);
    expect(find.text('Versión: ${LegalDemoDocuments.version}'), findsOneWidget);
  });

  testWidgets('sin documentos ni demostración presenta aceptación deshabilitada',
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
