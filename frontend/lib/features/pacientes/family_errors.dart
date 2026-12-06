import '../../core/api/api_client.dart';

/// Mensaje claro para la familia a partir del `codigo` que devuelve el backend.
/// `byCode` agrega los códigos propios de cada pantalla; los textos están en
/// español y se traducen al mostrarlos con `ContigoText` o `ErrorNotice`.
String familyErrorText(Object error, [Map<String, String> byCode = const {}]) {
  if (error is! ApiException) return error.toString();
  final code = error.code;
  if (code != null && byCode.containsKey(code)) return byCode[code]!;
  switch (code) {
    case 'API_TIMEOUT':
    case 'API_NETWORK_ERROR':
    case 'UPLOAD_TIMEOUT':
    case 'UPLOAD_NETWORK_ERROR':
      return 'No se pudo conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.';
    case 'NO_AUTENTICADO':
      return 'Tu sesión terminó. Vuelve a iniciar sesión.';
    case 'SIN_PERMISO':
      return 'Tu cuenta no tiene permiso para hacer este cambio.';
    case 'DEMASIADOS_INTENTOS':
      return 'Hiciste demasiados intentos. Espera unos minutos e inténtalo de nuevo.';
  }
  return error.message;
}
