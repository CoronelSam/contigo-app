/// Reglas de navegación del módulo coordinador. Sin dependencias de Flutter.
class CoordinatorRules {
  static const int pageSize = 20;

  static Map<String, String> boardQuery({
    required int page,
    String query = '',
    String state = '',
    String destination = '',
  }) {
    final result = <String, String>{
      'page': '${page < 1 ? 1 : page}',
      'limit': '$pageSize',
    };
    if (query.trim().length >= 2) result['q'] = query.trim();
    if (state.isNotEmpty) result['estado'] = state;
    if (destination.isNotEmpty) result['destino'] = destination;
    return result;
  }

  static bool hasMore(int page, int total) => page * pageSize < total;

  static bool canRegisterShipment(Map<String, dynamic> bundle) =>
      bundle['tipo'] == 'final' &&
      bundle['estado'] == 'listo' &&
      bundle['revision'] is Map &&
      (bundle['paquete'] == 'MEXICO' || bundle['paquete'] == 'INTERNACIONAL');

  static bool isFinalState(String state) =>
      state == 'ACEPTADA' || state == 'DENEGADA' || state == 'ATENDIDA_HN';

  /// Destino o ruta (`rutaDecidida`, `paquete`), en palabras.
  static String routeLabel(String? route) => switch (route) {
        'MEXICO' => 'Hospital Shriners México',
        'INTERNACIONAL' => 'Programa internacional',
        'HONDURAS' => 'Atención en Honduras',
        null || '' => 'Sin decidir',
        final other => other,
      };

  /// Estado del paquete PDF (`paquetes_pdf.estado`), en palabras.
  static String packageStateLabel(String? state) => switch (state) {
        null || 'en_cola' => 'En cola',
        'generando' => 'Generando',
        'listo' => 'Listo',
        'fallido' => 'Falló',
        final other => other,
      };
}
