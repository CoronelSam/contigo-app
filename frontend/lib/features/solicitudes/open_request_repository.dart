import '../../core/auth/session.dart';
import 'request_lifecycle.dart';

/// Vuelve a consultar las solicitudes desde el backend cuando un POST devuelve
/// un conflicto. No fabrica IDs ni presupone el número de expedientes.
class OpenRequestRepository {
  const OpenRequestRepository(this.session);
  final Session session;

  Future<Map<String, dynamic>?> forPatient(String patientId) async {
    const limit = 20;
    for (var page = 1; page <= 100; page++) {
      final result =
          await session.api.get('/pacientes?page=$page&limit=$limit');
      if (result is! Map) return null;
      final children = result['datos'];
      if (children is! List) return null;
      for (final item in children) {
        if (item is! Map || item['id']?.toString() != patientId) continue;
        final current = item['ultimaSolicitud'];
        if (current is Map && isOpenRequest(current['estado']?.toString())) {
          return Map<String, dynamic>.from(current);
        }
        return null;
      }
      if (children.length < limit) return null;
      final pagination = result['paginacion'];
      if (pagination is Map &&
          pagination['total'] is num &&
          page * limit >= (pagination['total'] as num).toInt()) {
        return null;
      }
    }
    return null;
  }
}
