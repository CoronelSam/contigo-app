import '../i18n/contigo_language.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/contigo_theme.dart';

/// Logo de CONTIGO sobre un círculo blanco, para que se lea igual sobre los
/// fondos vino que sobre los claros. El dibujo ya trae su propio margen.
class ContigoLogo extends StatelessWidget {
  final double size;
  const ContigoLogo({super.key, required this.size});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Logo de CONTIGO',
        image: true,
        child: ClipOval(
          child: ColoredBox(
            color: Colors.white,
            child: Image.asset(
              'assets/imagenes/logoCONTIGO.png',
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth:
                  (size * MediaQuery.devicePixelRatioOf(context)).round(),
            ),
          ),
        ),
      );
}

class ContigoScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? bottomNavigationBar;
  const ContigoScaffold(
      {super.key,
      required this.title,
      required this.child,
      this.actions,
      this.bottomNavigationBar});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Row(mainAxisSize: MainAxisSize.min, children: [
            const ContigoLogo(size: 30),
            const SizedBox(width: 8),
            Flexible(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('CONTIGO · Shriners Honduras',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4)),
                  ContigoText(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                ])),
          ]),
          actions: actions,
          flexibleSpace: const DecoratedBox(
              decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [ContigoColors.vinoOscuro, ContigoColors.vino]),
          )),
        ),
        body: SafeArea(child: child),
        bottomNavigationBar: bottomNavigationBar,
      );
}

class ContigoPanel extends StatelessWidget {
  final Widget child;
  final Color color;
  const ContigoPanel(
      {super.key, required this.child, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(16)),
        child: child,
      );
}

class ErrorNotice extends StatelessWidget {
  final String text;
  const ErrorNotice(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: ContigoPanel(
            color: ContigoColors.rosa,
            child: ContigoText(text,
                style: const TextStyle(color: ContigoColors.vinoOscuro))),
      );
}

/// Igual que `showDialog`, pero libera [controllers] cuando el diálogo deja de
/// dibujarse. `showDialog` vuelve en cuanto se llama a `pop`, mientras el diálogo
/// todavía se desvanece; liberarlos ahí hace fallar la app con
/// "A TextEditingController was used after being disposed".
Future<T?> showDialogDisposing<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required List<ChangeNotifier> controllers,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<T>(
    context: context,
    builder: builder,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
  );
  // `completed` se resuelve cuando la ruta se libera, después de la animación.
  route.completed.whenComplete(() {
    for (final c in controllers) {
      c.dispose();
    }
  });
  return navigator.push(route);
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: ContigoText(text)));
}

InputDecoration fieldDecoration(String label, {IconData? icon}) =>
    InputDecoration(
      labelText: ContigoLanguage.translate(label),
      prefixIcon: icon == null ? null : Icon(icon, color: ContigoColors.vino),
    );
