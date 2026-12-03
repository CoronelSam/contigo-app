import '../i18n/contigo_language.dart';
import 'package:flutter/material.dart';
import '../theme/contigo_theme.dart';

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
            const Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('CONTIGO',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6)),
              const Text('Shriners Honduras',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w400)),
            ]),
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

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: ContigoText(text)));
}

InputDecoration fieldDecoration(String label, {IconData? icon}) =>
    InputDecoration(
      labelText: ContigoLanguage.translate(label),
      prefixIcon: icon == null ? null : Icon(icon, color: ContigoColors.vino),
    );
