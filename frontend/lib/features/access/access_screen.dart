import 'legal_documents.dart';
import '../../core/i18n/contigo_language.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/auth/session.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';

/// Pantallas oficiales 01–05 de CONTIGO. Los formularios utilizan la API real.
class AccessScreen extends StatefulWidget {
  final Session session;
  // El correo de recuperación abre esta vista con un token de un solo uso.
  final String? initialRecoveryToken;
  final bool invitation;
  final int initialStep;
  const AccessScreen(
      {super.key,
      required this.session,
      this.initialRecoveryToken,
      this.invitation = false,
      this.initialStep = 0});

  @override
  State<AccessScreen> createState() => _AccessScreenState();
}

class _AccessScreenState extends State<AccessScreen> {
  int step = 0;
  String language = ContigoLanguage.current.value;
  bool loading = false;
  bool accepts = false;
  bool showPassword = false;
  bool showConfirm = false;
  // Tras el primer intento de envío, los errores se actualizan al escribir
  // (el "Campo obligatorio" desaparece en cuanto el campo tiene texto).
  bool attempted = false;
  String? error;

  final formKey = GlobalKey<FormState>();
  final mail = TextEditingController();
  final pass = TextEditingController();
  final names = TextEditingController();
  final surnames = TextEditingController();
  final phone = TextEditingController();
  final confirm = TextEditingController();
  final recoveryToken = TextEditingController();
  final newPassword = TextEditingController();

  @override
  void initState() {
    super.initState();
    step = widget.initialStep;
    final token = widget.initialRecoveryToken;
    if (token != null && token.trim().isNotEmpty) {
      recoveryToken.text = token.trim();
      step = 5;
    }
  }

  @override
  void dispose() {
    for (final controller in [
      mail,
      pass,
      names,
      surnames,
      phone,
      confirm,
      recoveryToken,
      newPassword,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void go(int target) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      error = null;
      attempted = false;
      step = target;
    });
  }

  bool _validate() {
    if (!attempted) setState(() => attempted = true);
    return formKey.currentState?.validate() ?? false;
  }

  Future<void> submit(Future<void> Function() operation) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await operation();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String? requiredField(String? value) =>
      (value == null || value.trim().isEmpty)
          ? ContigoLanguage.translate('Campo obligatorio')
          : null;
  String? emailField(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return ContigoLanguage.translate('Campo obligatorio');
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
        ? null
        : ContigoLanguage.translate('Correo electrónico inválido');
  }

  String? passwordField(String? value) =>
      (value ?? '').length >= 10 && (value ?? '').length <= 128
          ? null
          : ContigoLanguage.translate(
              'La contraseña debe tener entre 10 y 128 caracteres');

  Widget input(TextEditingController controller, String title, IconData icon,
      {bool secret = false,
      TextInputType? keyboard,
      String? Function(String?)? validator,
      bool? visibility,
      VoidCallback? toggle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: secret && !(visibility ?? false),
        textInputAction: TextInputAction.next,
        autofillHints: keyboard == TextInputType.emailAddress
            ? const [AutofillHints.email]
            : null,
        validator: validator,
        decoration: InputDecoration(
          hintText: ContigoLanguage.translate(title),
          labelText: null,
          isDense: true,
          prefixIcon: Icon(icon, size: 21, color: const Color(0xFF46434A)),
          suffixIcon: secret
              ? IconButton(
                  tooltip: visibility == true
                      ? ContigoLanguage.translate('Ocultar contraseña')
                      : ContigoLanguage.translate('Mostrar contraseña'),
                  onPressed: toggle,
                  icon: Icon(
                      visibility == true
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 21),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD9D6D7))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: ContigoColors.vino, width: 1.5)),
        ),
      ),
    );
  }

  /// [onImage]: botón blanco con texto vino, para ir encima de una foto.
  Widget primary(String title, VoidCallback? action,
          {IconData? icon, bool onImage = false}) =>
      SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: loading ? null : action,
            style: ElevatedButton.styleFrom(
              backgroundColor: onImage ? Colors.white : null,
              foregroundColor: onImage ? ContigoColors.vino : null,
              elevation: onImage ? 4 : null,
              shadowColor: onImage ? Colors.black54 : null,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ContigoText(title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (icon != null) ...[
                    const SizedBox(width: 12),
                    Icon(icon, size: 20)
                  ],
                ]),
          ));

  Widget secondary(String title, VoidCallback action) => SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: loading ? null : action,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: ContigoColors.vinoOscuro,
          side: const BorderSide(color: ContigoColors.vino),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: ContigoText(title,
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ));

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: step == 1 ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: step == 0 ? _welcome() : step == 1 ? _languages() : _formScreen(),
    );
  }

  Widget _welcome() => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          const DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              ContigoColors.vinoOscuro,
              ContigoColors.vino,
              Color(0xFFBA2049)
            ],
          ))),
          // Sin margen inferior: la foto llega al borde y el botón se separa
          // del indicador de inicio con su propio relleno.
          SafeArea(
              bottom: false,
              child: LayoutBuilder(builder: (context, constraints) {
            return Column(children: [
              Expanded(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(26, 30, 26, 8),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const ContigoLogo(size: 96),
                          const SizedBox(height: 8),
                          const FittedBox(
                              child: ContigoText('CONTIGO',
                                  style: TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1,
                                      color: Colors.white))),
                          const ContigoText('Shriners Honduras',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 16),
                          const ContigoText(
                              'Digitalización y gestión de solicitudes para niños en Honduras.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  height: 1.35)),
                        ]),
                  )),
              Expanded(
                  flex: 5,
                  child: ColoredBox(
                    color: ContigoColors.vinoOscuro,
                    child: Stack(fit: StackFit.expand, children: [
                      ClipPath(
                        clipper: _WelcomeImageClipper(),
                        child: Image.asset(
                          'assets/imagenes/bienvenida_familia.jpg',
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                        ),
                      ),
                      const IgnorePointer(
                        child: CustomPaint(painter: _WelcomeImageEdgePainter()),
                      ),
                      // El botón va directo sobre la foto, con un degradado
                      // oscuro detrás para que se lea, sin franja blanca.
                      Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                                20,
                                56,
                                20,
                                16 + MediaQuery.paddingOf(context).bottom),
                            decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                  ContigoColors.vinoOscuro.withValues(alpha: 0),
                                  ContigoColors.vinoOscuro
                                      .withValues(alpha: 0.85),
                                ])),
                            child: primary('Comenzar', () => go(ContigoLanguage.chosen ? 2 : 1),
                                icon: Icons.arrow_forward_rounded,
                                onImage: true),
                          )),
                    ]),
                  )),
            ]);
          })),
        ]),
      );

  Widget _languages() => Scaffold(
        backgroundColor: Colors.white,
        body: Stack(children: [
          const Positioned.fill(
              child: Align(
                  alignment: Alignment.bottomCenter,
                  child: ContigoBottomWave())),
          // La altura mínima descuenta exactamente los márgenes: con un valor
          // aproximado el contenido sobraba unos puntos, la pantalla rebotaba
          // y el primer toque en "Continuar" solo detenía el rebote (Flutter
          // ignora los toques del contenido mientras el desplazamiento anima).
          LayoutBuilder(builder: (context, viewport) {
            final insets = MediaQuery.paddingOf(context);
            final padding =
                EdgeInsets.fromLTRB(18, 26 + insets.top, 18, 44 + insets.bottom);
            return SingleChildScrollView(
            padding: padding,
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    minHeight: (viewport.maxHeight - padding.vertical)
                        .clamp(0, double.infinity)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: ContigoBrand(dark: true)),
                      const SizedBox(height: 55),
                      const ContigoText('Selecciona tu\nidioma',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: ContigoColors.vinoOscuro,
                              fontSize: 31,
                              height: 1.06,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 31),
                      _languageChoice('es', '🇪🇸', 'Español'),
                      const SizedBox(height: 8),
                      _languageChoice('en', '🇺🇸', 'English'),
                      const SizedBox(height: 21),
                      Container(
                          height: 170,
                          alignment: Alignment.center,
                          child: Stack(children: [
                            Center(
                                child: Icon(Icons.public,
                                    size: 148,
                                    color: const Color(0xFF63C5C2)
                                        .withValues(alpha: 0.75))),
                            const Align(
                                alignment: Alignment(0.55, -0.25),
                                child: Icon(Icons.favorite_border_rounded,
                                    size: 58, color: ContigoColors.vino)),
                          ])),
                      const SizedBox(height: 12),
                      primary('Continuar', () async {
                        await ContigoLanguage.set(language);
                        if (mounted) go(2);
                      }),
                    ])),
          );
          }),
        ]),
      );

  Widget _languageChoice(String code, String flag, String label) => InkWell(
        onTap: () => setState(() => language = code),
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
          decoration: BoxDecoration(
              color: language == code
                  ? ContigoColors.rosa
                  : const Color(0xFFF6F4F4),
              borderRadius: BorderRadius.circular(15)),
          child: Row(children: [
            ContigoText(flag, style: const TextStyle(fontSize: 29)),
            const SizedBox(width: 15),
            Expanded(
                child: ContigoText(label,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.bold))),
            if (language == code)
              const Icon(Icons.check_circle,
                  color: ContigoColors.vino, size: 27),
          ]),
        ),
      );

  Widget _formScreen() {
    final title = switch (step) {
      2 => 'Iniciar sesión',
      3 => 'Crear cuenta',
      4 => 'Recuperar contraseña',
      _ => widget.invitation ? 'Activar cuenta' : 'Nueva contraseña',
    };
    final page = switch (step) {
      2 => _loginFields(),
      3 => _registerFields(),
      4 => _forgotFields(),
      _ => _resetFields(),
    };
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(children: [
        // Se oculta con Offstage (sin sacarla del árbol) para que abrir el
        // teclado no reorganice el Stack mientras se enfoca un campo.
        Positioned.fill(
            child: IgnorePointer(
                child: Offstage(
                    offstage: MediaQuery.viewInsetsOf(context).bottom > 0,
                    child: const Align(
                        alignment: Alignment.bottomCenter,
                        child: ContigoBottomWave())))),
        Column(children: [
          ContigoWaveHeader(
              title: title,
              onBack: () => go(step == 3 || step == 4
                  ? 2
                  : step == 5
                      ? 4
                      : 1)),
          Expanded(
              child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 75),
            child: Form(
                key: formKey,
                autovalidateMode: attempted
                    ? AutovalidateMode.always
                    : AutovalidateMode.disabled,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (step != 3) ...[
                        _AccessIllustration(
                          icon: step == 2
                              ? Icons.family_restroom_outlined
                              : step == 4
                                  ? Icons.lock_open_rounded
                                  : Icons.lock_reset_rounded,
                        ),
                        const SizedBox(height: 24),
                      ],
                      page,
                      if (error != null) ErrorNotice(error!),
                      if (loading)
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: LinearProgressIndicator()),
                    ])),
          )),
        ]),
      ]),
    );
  }

  Widget _loginFields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        input(mail, 'Correo electrónico', Icons.mail_outline,
            keyboard: TextInputType.emailAddress, validator: emailField),
        input(pass, 'Contraseña', Icons.lock_outline_rounded,
            secret: true,
            visibility: showPassword,
            toggle: () => setState(() => showPassword = !showPassword),
            validator: requiredField),
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => go(4),
                child: const ContigoText('Olvidé mi contraseña'))),
        const SizedBox(height: 18),
        primary('Iniciar sesión', () {
          if (_validate()) {
            submit(() => widget.session.signIn(mail.text.trim(), pass.text));
          }
        }),
        const SizedBox(height: 10),
        secondary('Crear cuenta', () => go(3)),
      ]);

  Widget _registerFields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        input(names, 'Nombres', Icons.person_outline, validator: requiredField),
        input(surnames, 'Apellidos', Icons.person_outline,
            validator: requiredField),
        input(phone, 'Teléfono (+504)', Icons.phone_outlined,
            keyboard: TextInputType.phone,
            validator: (s) => RegExp(r'^(\+504|504)?\d{8}$')
                    .hasMatch((s ?? '').replaceAll(RegExp(r'[\s().-]'), ''))
                ? null
                : ContigoLanguage.translate(
                    'Ingresa un teléfono hondureño válido')),
        input(mail, 'Correo electrónico', Icons.mail_outline,
            keyboard: TextInputType.emailAddress, validator: emailField),
        input(pass, 'Contraseña', Icons.lock_outline,
            secret: true,
            visibility: showPassword,
            toggle: () => setState(() => showPassword = !showPassword),
            validator: passwordField),
        input(confirm, 'Confirmar contraseña', Icons.lock_outline,
            secret: true,
            visibility: showConfirm,
            toggle: () => setState(() => showConfirm = !showConfirm),
            validator: (s) => s == pass.text
                ? null
                : ContigoLanguage.translate('Las contraseñas no coinciden')),
        LegalAcceptanceFields(
            disabled: loading,
            onChanged: (value) => setState(() => accepts = value)),
        const SizedBox(height: 8),
        primary(
            'Crear cuenta',
            ContigoLegalDocuments.configured && accepts
                ? () {
                    if (!(_validate())) return;
                    submit(() => widget.session.signUp({
                          'nombres': names.text.trim(),
                          'apellidos': surnames.text.trim(),
                          'telefono': phone.text.trim(),
                          'correo': mail.text.trim(),
                          'contrasena': pass.text,
                          'idioma': language,
                          'aceptaTerminos': true,
                          'terminosVersion': ContigoLegalDocuments.version,
                        }));
                  }
                : null),
        TextButton(
            onPressed: () => go(2),
            child: const ContigoText('Ya tengo una cuenta')),
      ]);

  Widget _forgotFields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const ContigoText(
            'Ingresa tu correo electrónico y te enviaremos un enlace para restablecer tu contraseña.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.4)),
        const SizedBox(height: 25),
        input(mail, 'Correo electrónico', Icons.mail_outline,
            keyboard: TextInputType.emailAddress, validator: emailField),
        const SizedBox(height: 20),
        primary('Solicitar recuperación', () {
          if (!(_validate())) return;
          submit(() async {
            await widget.session.api
                .post('/auth/password/forgot', {'correo': mail.text.trim()});
            if (mounted) {
              showMessage(context,
                  'Si la cuenta existe, recibirás instrucciones por correo.');
            }
          });
        }),
        TextButton(
            onPressed: () => go(5),
            child: const ContigoText(
                'Ya tengo el enlace o token de recuperación')),
      ]);

  Widget _resetFields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ContigoText(
            widget.invitation
                ? 'Crea la contraseña para activar tu cuenta de personal.'
                : 'Ingresa el token recibido por correo y crea una contraseña nueva.',
            textAlign: TextAlign.center),
        const SizedBox(height: 24),
        input(recoveryToken, 'Token de recuperación', Icons.key_outlined,
            validator: (s) =>
                (s ?? '').trim().length >= 20 ? null
                    : ContigoLanguage.translate('Token inválido')),
        input(newPassword, 'Contraseña nueva', Icons.lock_outline,
            secret: true, validator: passwordField),
        const SizedBox(height: 12),
        primary(widget.invitation ? 'Activar cuenta' : 'Cambiar contraseña',
            () {
          if (!(_validate())) return;
          submit(() async {
            await widget.session.api.post('/auth/password/reset', {
              'token': recoveryToken.text.trim(),
              'contrasena': newPassword.text,
            });
            if (!mounted) return;
            recoveryToken.clear();
            newPassword.clear();
            go(2);
            showMessage(
                context,
                widget.invitation
                    ? 'Cuenta activada. Inicia sesión.'
                    : 'Contraseña actualizada. Inicia sesión.');
          });
        }),
      ]);
}

/// Encabezado vino con curva inferior como en los prototipos 03–06.
class ContigoWaveHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  const ContigoWaveHeader({super.key, required this.title, this.onBack});

  @override
  Widget build(BuildContext context) => ClipPath(
        clipper: _WaveClipper(),
        child: Container(
          height: 104 + MediaQuery.paddingOf(context).top,
          decoration: const BoxDecoration(
              gradient: LinearGradient(
            colors: [ContigoColors.vinoOscuro, ContigoColors.vino],
          )),
          padding: EdgeInsets.fromLTRB(8, 4 + MediaQuery.paddingOf(context).top, 18, 22),
          child: Row(children: [
            // Sin flecha cuando no hay a dónde volver (p. ej., una pestaña del inicio).
            if (onBack != null || (ModalRoute.of(context)?.canPop ?? false))
              IconButton(
                  tooltip: ContigoLanguage.translate('Volver'),
                  onPressed: onBack ?? () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white))
            else
              const SizedBox(width: 48),
            Expanded(
                child: ContigoText(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white))),
            const SizedBox(width: 44),
          ]),
        ),
      );
}

class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..lineTo(0, size.height - 14)
    ..quadraticBezierTo(
        size.width * .22, size.height - 40, size.width * .52, size.height - 25)
    ..quadraticBezierTo(
        size.width * .78, size.height - 9, size.width, size.height - 24)
    ..lineTo(size.width, 0)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class ContigoBottomWave extends StatelessWidget {
  const ContigoBottomWave({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
          child: SizedBox(
        width: double.infinity,
        height: 72,
        child: CustomPaint(painter: _BottomWavePainter()),
      ));
}

class _BottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pale = Paint()..color = const Color(0xFFFFF4DF);
    final amber = Paint()..color = const Color(0xFFFFE2AD);
    final path = Path()
      ..moveTo(0, 22)
      ..quadraticBezierTo(size.width * .28, -8, size.width * .55, 28)
      ..quadraticBezierTo(size.width * .77, 55, size.width, 9)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, pale);
    final second = Path()
      ..moveTo(0, 46)
      ..quadraticBezierTo(size.width * .20, 4, size.width * .53, 48)
      ..quadraticBezierTo(size.width * .77, 69, size.width, 32)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(second, amber);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ContigoBrand extends StatelessWidget {
  final bool dark;
  const ContigoBrand({super.key, this.dark = false});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        const ContigoLogo(size: 48),
        const SizedBox(width: 8),
        Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ContigoText('CONTIGO',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: dark ? Colors.black87 : ContigoColors.vino,
                      fontSize: 23,
                      letterSpacing: .3)),
              const ContigoText('Shriners Honduras',
                  style: TextStyle(fontSize: 13)),
            ]),
      ]);
}

class _AccessIllustration extends StatelessWidget {
  final IconData icon;
  const _AccessIllustration({required this.icon});

  @override
  Widget build(BuildContext context) => Container(
        width: 96,
        height: 96,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFFFCE9ED),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: ContigoColors.vino, size: 62),
      );
}

class _WelcomeImageClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 20)
    ..quadraticBezierTo(size.width * .24, -10, size.width * .52, 16)
    ..quadraticBezierTo(size.width * .8, 39, size.width, 13)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _WelcomeImageEdgePainter extends CustomPainter {
  const _WelcomeImageEdgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Paint()
      ..color = const Color(0xFFFFDFA9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    final path = Path()
      ..moveTo(0, 20)
      ..quadraticBezierTo(size.width * .24, -10, size.width * .52, 16)
      ..quadraticBezierTo(size.width * .8, 39, size.width, 13);
    canvas.drawPath(path, edge);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
