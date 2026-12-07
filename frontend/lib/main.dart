import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'core/i18n/contigo_language.dart';
import 'package:material_ui/material_ui.dart';
import 'core/auth/session.dart';
import 'core/theme/contigo_theme.dart';
import 'features/access/access_screen.dart';
import 'features/access/email_verification_page.dart';
import 'features/home/family_home.dart';
import 'features/voluntario/volunteer_flow.dart';
import 'features/coordinador/coordinator_flow.dart';
import 'features/admin/admin_flow.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ContigoApp());
}

class ContigoApp extends StatefulWidget {
  const ContigoApp({super.key});
  @override
  State<ContigoApp> createState() => _ContigoAppState();
}

class _ContigoAppState extends State<ContigoApp> {
  final Session session = Session();
  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    try {
      await ContigoLanguage.initialize();
    } catch (error, stackTrace) {
      debugPrint(
          'Language preference initialization failed: $error\n$stackTrace');
    }
    await session.initialize();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
      valueListenable: ContigoLanguage.current,
      builder: (context, currentLanguage, child) => MaterialApp(
            locale: Locale(currentLanguage),
            supportedLocales: const [Locale('es'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            title: 'CONTIGO', debugShowCheckedModeBanner: false,
            theme: createContigoTheme(),
            // El backend actual envía vanguardia://restablecer-contrasena?token=...
            // Mantener este esquema por compatibilidad no cambia la marca de la app.
            onGenerateRoute: (settings) {
              final name = settings.name;
              if (name == null) return null;
              final uri = Uri.tryParse(name);
              if (uri == null) return null;
              final destination = uri.pathSegments.isNotEmpty
                  ? uri.pathSegments.last
                  : uri.host;
              if (destination == 'verificar-correo') {
                final token = uri.queryParameters['token'];
                if (token == null || token.trim().isEmpty) return null;
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) =>
                      EmailVerificationPage(session: session, token: token),
                );
              }
              if (destination == 'restablecer-contrasena' ||
                  destination == 'aceptar-invitacion') {
                final token = uri.queryParameters['token'];
                if (token == null || token.trim().isEmpty) return null;
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => AccessScreen(
                    session: session,
                    initialRecoveryToken: token,
                    invitation: destination == 'aceptar-invitacion',
                  ),
                );
              }
              return null;
            },
            home: AnimatedBuilder(
                animation: session,
                builder: (context, _) {
                  if (!session.initialized) {
                    return const Scaffold(
                        body: Center(child: CircularProgressIndicator()));
                  }
                  if (session.initializationError != null) {
                    return Scaffold(
                      body: SafeArea(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.lock_outline, size: 48),
                                const SizedBox(height: 12),
                                Text(
                                  ContigoLanguage.translate(
                                      session.initializationError!),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: session.initialize,
                                  child: Text(
                                      ContigoLanguage.translate('Reintentar')),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  if (!session.authenticated) {
                    return AccessScreen(session: session);
                  }
                  if (session.role == 'familia') {
                    return FamilyHome(session: session);
                  }
                  if (session.role == 'voluntario') {
                    return VolunteerHomePage(session: session);
                  }
                  if (session.role == 'coordinador') {
                    return CoordinatorHomePage(session: session);
                  }
                  if (session.role == 'administrador') {
                    return AdminHomePage(session: session);
                  }
                  return Scaffold(
                      appBar: AppBar(title: const ContigoText('CONTIGO')),
                      body: Center(
                          child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.construction_rounded,
                                      size: 54),
                                  const SizedBox(height: 14),
                                  ContigoText(
                                      '${ContigoLanguage.translate('Módulo')} ${session.role} '
                                      '${ContigoLanguage.translate('pendiente de implementar')}',
                                      textAlign: TextAlign.center),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                      onPressed: session.signOut,
                                      child: const ContigoText('Cerrar sesión')),
                                ],
                              ))));
                }),
          ));
  @override
  void dispose() {
    session.api.dispose();
    session.dispose();
    super.dispose();
  }
}
