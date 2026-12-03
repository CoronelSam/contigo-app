import 'package:shared_preferences/shared_preferences.dart';
import '../../core/auth/session.dart';

/// Conserva solo el identificador del PDF, no los datos del paciente ni el documento.
/// La API vuelve a comprobar el acceso y el estado en cada lectura.
class CoordinatorPackageStore {
  static String _key(Session session, String requestId) =>
      'contigo_package_${session.user?['id'] ?? 'anonymous'}_$requestId';

  static Future<String?> read(Session session, String requestId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key(session, requestId));
  }

  static Future<void> save(Session session, String requestId, String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(session, requestId), id);
  }

  static Future<void> clear(Session session, String requestId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(session, requestId));
  }
}
