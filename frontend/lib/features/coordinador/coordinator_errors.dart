import '../../core/api/api_client.dart';
import '../../core/i18n/contigo_language.dart';
import 'coordinator_action_rules.dart';

/// Nunca muestra el mensaje técnico del servidor en pantallas del coordinador.
String mensajeDeError(Object error) {
  final english = ContigoLanguage.current.value == 'en';
  if (error is ApiException) {
    final known = coordinatorActionErrorText(error.code, '');
    if (known.isNotEmpty) return ContigoLanguage.translate(known);
    if (error.code == 'API_TIMEOUT' || error.code == 'API_NETWORK_ERROR') {
      return english
          ? 'Could not connect. Check your internet connection.'
          : 'No se pudo conectar. Revisa tu conexión.';
    }
    if (error.code == 'API_TLS_ERROR') {
      return english
          ? 'Secure connection failed.'
          : 'No se pudo establecer una conexión segura.';
    }
    final message = switch (error.status) {
      400 || 422 => 'Revisa los datos e inténtalo de nuevo.',
      401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
      403 => 'No tienes permiso para realizar esta acción.',
      404 => 'No se encontró el recurso solicitado.',
      409 =>
        'No se puede hacer en el estado actual del caso. Actualiza e inténtalo de nuevo.',
      429 => 'Demasiados intentos. Intenta más tarde.',
      500 ||
      502 ||
      503 ||
      504 => 'El servidor no pudo completar la operación. Intenta más tarde.',
      _ => 'No se pudo completar la operación. Inténtalo nuevamente.',
    };
    return english
        ? switch (error.status) {
            400 || 422 => 'Check the entered information and try again.',
            401 => 'Your session has expired. Sign in again.',
            403 => 'You do not have permission to do this.',
            404 => 'The requested item could not be found.',
            409 =>
              'This action is not available in the current case state. Refresh and try again.',
            429 => 'Too many attempts. Please try later.',
            _ => 'Could not complete the operation. Please try again later.',
          }
        : message;
  }
  return english
      ? 'Could not complete the operation.'
      : 'No se pudo completar la operación. Inténtalo de nuevo.';
}
