import 'package:shared_preferences/shared_preferences.dart';
import '../../core/auth/session.dart';

/// Solo persiste el identificador de la selección, nunca datos clínicos.
/// Cada cuenta tiene su propia clave para evitar mezclar niños de familias.
class SelectedPatientStore {
  static String _key(Session session) =>
      'contigo_selected_child_${session.user?['id'] ?? 'anonymous'}';

  static Future<void> save(Session session, String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(session), id);
  }

  static Future<String?> read(Session session) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key(session));
  }

  static Future<void> clear(Session session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(session));
  }
}
