import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../core/api/api_client.dart';
import 'family_errors.dart';

/// Foto del niño: PUT /pacientes/:id/foto, multipart con el campo `foto`.
/// El backend acepta JPEG, PNG o WebP (lo detecta por el contenido) de hasta
/// ARCHIVOS_MAX_MB, 10 MB por defecto.
const patientPhotoMaxBytes = 10 * 1024 * 1024;

bool _starts(Uint8List bytes, List<int> prefix, [int offset = 0]) {
  if (bytes.length < offset + prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[offset + i] != prefix[i]) return false;
  }
  return true;
}

/// Tipo real de la imagen por sus primeros bytes, como lo hace el backend.
String? patientPhotoMime(Uint8List bytes) {
  if (bytes.length > 3 && _starts(bytes, const [0xff, 0xd8, 0xff])) {
    return 'image/jpeg';
  }
  if (_starts(bytes, const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) {
    return 'image/png';
  }
  if (_starts(bytes, ascii.encode('RIFF')) &&
      _starts(bytes, ascii.encode('WEBP'), 8)) {
    return 'image/webp';
  }
  return null;
}

/// Problema de la imagen antes de subirla, o null si se puede enviar.
String? patientPhotoProblem(Uint8List bytes) {
  if (bytes.isEmpty) {
    return 'No se pudo leer la imagen. Toma otra foto o elige otra imagen.';
  }
  if (bytes.length > patientPhotoMaxBytes) {
    return 'La foto es demasiado grande. Elige una imagen de menos de 10 MB.';
  }
  if (patientPhotoMime(bytes) == null) {
    return 'La foto debe ser una imagen JPG, PNG o WebP.';
  }
  return null;
}

/// Sube la foto y devuelve el niño actualizado (con `fotoArchivoId` nuevo).
/// `client` permite simular el transporte en pruebas.
Future<Map<String, dynamic>> uploadPatientPhoto(
  ApiClient api,
  String patientId,
  Uint8List bytes, {
  http.Client? client,
  bool retry = true,
}) async {
  final mime = patientPhotoMime(bytes) ?? 'image/jpeg';
  final parts = mime.split('/');
  final transport = client ?? http.Client();
  try {
    final request = http.MultipartRequest(
      'PUT',
      api.resolveUri('/pacientes/$patientId/foto'),
    );
    request.headers['Accept'] = 'application/json';
    if (api.accessToken != null) {
      request.headers['Authorization'] = 'Bearer ${api.accessToken}';
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'foto',
        bytes,
        filename: 'foto.${parts[1] == 'jpeg' ? 'jpg' : parts[1]}',
        contentType: MediaType(parts[0], parts[1]),
      ),
    );
    http.Response response;
    try {
      response = await http.Response.fromStream(
        await transport.send(request).timeout(const Duration(seconds: 60)),
      );
    } on TimeoutException {
      throw const ApiException(
        'No se pudo subir la foto. Revisa tu conexión.',
        0,
        'UPLOAD_TIMEOUT',
      );
    } on http.ClientException {
      throw const ApiException(
        'No se pudo subir la foto. Revisa tu conexión.',
        0,
        'UPLOAD_NETWORK_ERROR',
      );
    } on IOException {
      throw const ApiException(
        'No se pudo subir la foto. Revisa tu conexión.',
        0,
        'UPLOAD_NETWORK_ERROR',
      );
    }
    if (response.statusCode == 401 &&
        retry &&
        api.refresh != null &&
        await api.refresh!()) {
      return await uploadPatientPhoto(
        api,
        patientId,
        bytes,
        client: client,
        retry: false,
      );
    }
    dynamic body;
    try {
      body = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      body = null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = body is Map ? body : const <String, dynamic>{};
      throw ApiException(
        error['mensaje']?.toString() ??
            'Error al subir la foto (${response.statusCode})',
        response.statusCode,
        error['codigo']?.toString(),
      );
    }
    if (body is! Map) {
      throw ApiException(
        'El servidor devolvió una respuesta inválida.',
        response.statusCode,
        'RESPUESTA_INVALIDA',
      );
    }
    return Map<String, dynamic>.from(body);
  } finally {
    if (client == null) transport.close();
  }
}

/// Errores de la foto en palabras para la familia.
String patientPhotoErrorText(Object error) {
  if (error is ApiException && error.status == 413) {
    return 'La foto es demasiado grande. Elige una imagen de menos de 10 MB.';
  }
  return familyErrorText(error, const {
    'ARCHIVO_TIPO_NO_PERMITIDO': 'La foto debe ser una imagen JPG, PNG o WebP.',
    'ARCHIVO_DANADO':
        'No se pudo leer la imagen. Toma otra foto o elige otra imagen.',
    'ARCHIVO_DEMASIADO_GRANDE':
        'La foto es demasiado grande. Elige una imagen de menos de 10 MB.',
    'SUBIDA_INVALIDA': 'No se pudo recibir la foto. Inténtalo de nuevo.',
    'VALIDACION': 'No se pudo recibir la foto. Inténtalo de nuevo.',
    'NO_ENCONTRADO':
        'No encontramos los datos de este niño o niña. Actualiza la pantalla.',
  });
}
