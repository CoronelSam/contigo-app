import 'contigo_language.dart';

/// Estado único y orientado a la familia. Nunca muestra códigos técnicos.
/// El backend agrupa CAPTURA e INFO_ADICIONAL bajo DOCUMENTOS_PENDIENTES.
String familyStatusCode(Object? familyCode, [Object? internalCode]) {
  final code = (familyCode?.toString().trim().isNotEmpty == true
          ? familyCode.toString()
          : internalCode?.toString() ?? '')
      .trim().toUpperCase();
  if (code == 'CAPTURA' || code == 'INFO_ADICIONAL') {
    return 'DOCUMENTOS_PENDIENTES';
  }
  return code;
}

String familyStatusLabel(Object? familyCode,
    {Object? internalCode, String? language}) {
  final code = familyStatusCode(familyCode, internalCode);
  final english = (language ?? ContigoLanguage.current.value) == 'en';
  const es = <String, String>{
    'BORRADOR': 'Borrador',
    'DOCUMENTOS_PENDIENTES': 'Faltan documentos',
    'EN_REVISION': 'En revisión',
    'EN_EVALUACION': 'En evaluación',
    'PAQUETE_EXTERIOR': 'Preparando documentación',
    'COMPLETA': 'Expediente completo',
    'ENVIADA': 'Enviada',
    'ACEPTADA': 'Aceptada',
    'DENEGADA': 'No aprobada',
    'DERIVADA_HN': 'Derivada en Honduras',
    'ATENDIDA_HN': 'Atendida en Honduras',
  };
  const en = <String, String>{
    'BORRADOR': 'Draft',
    'DOCUMENTOS_PENDIENTES': 'Documents needed',
    'EN_REVISION': 'Under review',
    'EN_EVALUACION': 'Under evaluation',
    'PAQUETE_EXTERIOR': 'Preparing documents',
    'COMPLETA': 'Case file complete',
    'ENVIADA': 'Sent',
    'ACEPTADA': 'Accepted',
    'DENEGADA': 'Not approved',
    'DERIVADA_HN': 'Referred in Honduras',
    'ATENDIDA_HN': 'Treated in Honduras',
  };
  if (code.isEmpty) return english ? 'No request' : 'Sin solicitud';
  return (english ? en : es)[code] ??
      (english ? 'Status unavailable' : 'Estado no disponible');
}
