const _closedRequestStatuses = {
  'ACEPTADA',
  'ATENDIDA_HN',
  'DENEGADA',
};

const _editableRequestStatuses = {
  'BORRADOR',
  'CAPTURA',
};

bool isOpenRequest(String? status) {
  final normalized = status?.trim().toUpperCase();
  return normalized != null &&
      normalized.isNotEmpty &&
      !_closedRequestStatuses.contains(normalized);
}

bool canChangeRequestMode(String? status) {
  final normalized = status?.trim().toUpperCase();
  return normalized != null && _editableRequestStatuses.contains(normalized);
}
