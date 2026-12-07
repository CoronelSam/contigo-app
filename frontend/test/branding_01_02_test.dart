import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:contigo_frontend/core/auth/session.dart';
import 'package:contigo_frontend/features/access/access_screen.dart';

void main() {
  testWidgets('La selección de idioma muestra CONTIGO, no Vanguardia',
      (tester) async {
    final session = Session();
    addTearDown(() {
      session.api.dispose();
      session.dispose();
    });

    await tester.pumpWidget(MaterialApp(
      home: AccessScreen(session: session, initialStep: 1),
    ));

    expect(find.text('CONTIGO'), findsOneWidget);
    expect(find.textContaining('Vanguardia'), findsNothing);
    expect(find.text('Español'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });
}
