import 'package:material_ui/material_ui.dart';
import '../../core/auth/session.dart';
import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import 'access_screen.dart';

/// La URL procede del correo del backend: verificar-correo?token=...
/// Nunca se confía en el resultado hasta que el servidor consume el token.
class EmailVerificationPage extends StatefulWidget {
  const EmailVerificationPage({
    super.key,
    required this.session,
    required this.token,
  });

  final Session session;
  final String token;

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  bool waiting = true;
  bool success = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  Future<void> _verify() async {
    setState(() {
      waiting = true;
      error = null;
    });
    try {
      await widget.session.api.post('/auth/correo/verificar', {
        'token': widget.token,
      });
      if (!mounted) return;
      setState(() => success = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => waiting = false);
    }
  }

  void _openLogin() {
    Navigator.pushReplacement<void, void>(
      context,
      MaterialPageRoute(
        builder: (_) => AccessScreen(session: widget.session, initialStep: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const ContigoText('Verificar correo')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                    success
                        ? Icons.mark_email_read_outlined
                        : Icons.mark_email_unread_outlined,
                    color: ContigoColors.vino,
                    size: 70),
                const SizedBox(height: 20),
                if (waiting) ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  const ContigoText('Verificando tu correo...'),
                ] else if (success) ...[
                  const ContigoText('Correo verificado correctamente',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _openLogin,
                    child: const ContigoText('Iniciar sesión'),
                  ),
                ] else ...[
                  const ContigoText('No se pudo verificar tu correo.',
                      textAlign: TextAlign.center),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!, textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 18),
                  OutlinedButton(
                    onPressed: _verify,
                    child: const ContigoText('Reintentar'),
                  ),
                  TextButton(
                    onPressed: _openLogin,
                    child: const ContigoText('Iniciar sesión'),
                  ),
                ],
              ]),
            ),
          ),
        ),
      );
}
