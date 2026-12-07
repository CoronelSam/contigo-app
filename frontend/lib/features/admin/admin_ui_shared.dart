import 'package:material_ui/material_ui.dart';

import '../../core/i18n/contigo_language.dart';
import '../../core/theme/contigo_theme.dart';
import '../../core/widgets/ui.dart';
import 'admin_route_payloads.dart';

// Piezas comunes de las pantallas de administración de requisitos, configuración,
// proveedores y reglas de ruta.

String adminTr(String spanish) => ContigoLanguage.translate(spanish);

bool get adminEnglish => ContigoLanguage.current.value == 'en';

Map<String, dynamic> adminMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> adminRows(dynamic value) => value is List
    ? value.whereType<Map>().map(adminMap).toList()
    : <Map<String, dynamic>>[];

/// Texto del error del backend: el mensaje traducido y, debajo, el detalle técnico.
String adminErrorText(Object error) {
  final e = adminErrorMessage(error);
  return e.detalle == null
      ? adminTr(e.mensaje)
      : '${adminTr(e.mensaje)}\n${e.detalle}';
}

void adminShowError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 6),
      content: Text(adminErrorText(error)),
    ),
  );
}

/// Fecha ISO del backend en hora local, `AAAA-MM-DD HH:MM`.
String adminDateTime(dynamic iso) {
  final fecha = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (fecha == null) return '';
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${fecha.year}-${dos(fecha.month)}-${dos(fecha.day)} '
      '${dos(fecha.hour)}:${dos(fecha.minute)}';
}

Future<bool> adminConfirm(
  BuildContext context, {
  required String title,
  required String body,
  String confirm = 'Confirmar',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: ContigoText(title),
      content: ContigoText(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const ContigoText('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: ContigoText(confirm),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Error al cargar una lista, con botón para reintentar.
class AdminLoadError extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const AdminLoadError(this.error, this.onRetry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ErrorNotice(adminErrorText(error)),
          TextButton(
            onPressed: onRetry,
            child: const ContigoText('Reintentar'),
          ),
        ],
      ),
    ),
  );
}

/// Etiqueta pequeña de estado (activa, usada, inactivo…).
class AdminBadge extends StatelessWidget {
  final String text;
  final Color color;
  const AdminBadge(this.text, {super.key, this.color = ContigoColors.azul});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: ContigoText(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: ContigoColors.vinoOscuro,
      ),
    ),
  );
}

/// Aviso de validación dentro de un formulario.
class AdminInlineError extends StatelessWidget {
  final String message;
  final String? detail;
  const AdminInlineError(this.message, {super.key, this.detail});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: ContigoPanel(
      color: ContigoColors.rosa,
      child: Text(
        detail == null || detail!.isEmpty
            ? adminTr(message)
            : '${adminTr(message)}: $detail',
        style: const TextStyle(color: ContigoColors.vinoOscuro),
      ),
    ),
  );
}
