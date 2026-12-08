import '../../../core/i18n/contigo_language.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/theme/contigo_theme.dart';

/// Estructura de las pantallas 08–12 según el prototipo de familia.
/// El encabezado y la onda inferior son componentes reales, no imágenes.
class FamilyPrototypeShell extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? bottom;
  const FamilyPrototypeShell(
      {super.key, required this.title, required this.child, this.bottom});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: ClipPath(
            clipper: _TopWave(),
            child: Container(
              // Altura fija con el área segura: el título queda por encima de
              // la onda y no se recorta en pantallas con muesca.
              height: 112 + MediaQuery.paddingOf(context).top,
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [ContigoColors.vinoOscuro, Color(0xFFB70D35)],
              )),
              padding: const EdgeInsets.only(bottom: 40),
              child: SafeArea(
                  bottom: false,
                  child: Row(children: [
                    // Sin flecha cuando la pantalla es una pestaña del inicio.
                    if (ModalRoute.of(context)?.canPop ?? false)
                      IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 20, color: Colors.white),
                          tooltip: ContigoLanguage.translate('Volver'))
                    else
                      const SizedBox(width: 48),
                    Expanded(
                        child: ContigoText(title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 18,
                                color: Colors.white,
                                fontWeight: FontWeight.w800))),
                    const SizedBox(width: 48),
                  ])),
            ),
          ),
        ),
        body: SafeArea(top: false, child: child),
        bottomNavigationBar: bottom ??
            const SizedBox(
                height: 30,
                child: ClipPath(
                    clipper: _BottomWave(),
                    child: ColoredBox(color: Color(0xFFFFE8BF)))),
      );
}

class _TopWave extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..lineTo(0, s.height - 15)
    ..cubicTo(s.width * .22, s.height - 45, s.width * .48, s.height - 7,
        s.width * .70, s.height - 22)
    ..quadraticBezierTo(s.width * .88, s.height - 37, s.width, s.height - 17)
    ..lineTo(s.width, 0)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _BottomWave extends CustomClipper<Path> {
  const _BottomWave();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(0, 10)
    ..cubicTo(s.width * .22, -5, s.width * .56, 30, s.width * .78, 12)
    ..quadraticBezierTo(s.width * .9, 1, s.width, 7)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class FamilyPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const FamilyPrimaryButton(
      {super.key, required this.label, required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(49),
              backgroundColor: ContigoColors.vino,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13))),
          child: ContigoText(label,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))));
}

class FamilyInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool requiredField;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  const FamilyInput(
      {super.key,
      required this.controller,
      required this.hint,
      required this.icon,
      this.requiredField = true,
      this.keyboard,
      this.validator});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          textCapitalization: keyboard == TextInputType.emailAddress
              ? TextCapitalization.none
              : TextCapitalization.words,
          validator: validator ??
              (v) => requiredField && (v == null || v.trim().isEmpty)
                  ? ContigoLanguage.translate('Campo obligatorio')
                  : null,
          decoration: InputDecoration(
            labelText: ContigoLanguage.translate(hint),
            isDense: true,
            prefixIcon: Icon(icon, color: const Color(0xFF55515A), size: 20),
            fillColor: Colors.white,
            filled: true,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );
}
