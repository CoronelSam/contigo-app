import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException, Platform, SocketException;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ApiException implements Exception {
  final String message;
  final String? code;
  final int status;
  const ApiException(this.message, this.status, [this.code]);
  @override
  String toString() => message;
}

class ApiClient {
  // Android Emulator usa 10.0.2.2; iOS Simulator/Mac usan loopback local.
  // Para dispositivos físicos, define API_BASE_URL en flutter run o en CI.
  static const _configuredRoot =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  static String get root => _configuredRoot.isNotEmpty
      ? _configuredRoot
      : (kIsWeb || !Platform.isAndroid
          ? 'http://127.0.0.1:3000/api/v1'
          : 'http://10.0.2.2:3000/api/v1');

  ApiClient({
    String? baseUrl,
    http.Client? client,
    this.allowInsecureDevelopment = kDebugMode,
  })  : baseUrl = baseUrl ?? root,
        _client = client ?? http.Client();

  final String baseUrl;
  final bool allowInsecureDevelopment;
  final http.Client _client;
  String? accessToken;
  Future<bool> Function()? refresh;

  Uri resolveUri(String path) {
    final baseUri = Uri.parse(baseUrl);
    final uri = Uri.parse('$baseUrl$path');
    const localHosts = {'localhost', '127.0.0.1', '::1', '10.0.2.2'};
    if (baseUri.host.isEmpty ||
        baseUri.userInfo.isNotEmpty ||
        baseUri.hasQuery ||
        baseUri.hasFragment ||
        uri.host != baseUri.host ||
        uri.scheme != baseUri.scheme ||
        uri.hasFragment) {
      throw const ApiException(
        'La URL base de la API no es válida.',
        0,
        'API_URL_INVALIDA',
      );
    }
    final isLocalHttp =
        baseUri.scheme == 'http' && localHosts.contains(baseUri.host);
    final isInsecureDevelopmentHttp =
        baseUri.scheme == 'http' && allowInsecureDevelopment;
    if (baseUri.scheme != 'https' &&
        !isLocalHttp &&
        !isInsecureDevelopmentHttp) {
      throw const ApiException(
        'La API remota debe usar HTTPS fuera del modo de desarrollo.',
        0,
        'API_URL_INSEGURA',
      );
    }
    return uri;
  }

  Future<dynamic> get(String path) => request('GET', path);
  Future<dynamic> post(String path, Map<String, dynamic> data) =>
      request('POST', path, data: data);
  Future<dynamic> put(String path, Map<String, dynamic> data,
          {Map<String, String>? headers}) =>
      request('PUT', path, data: data, headers: headers);
  Future<dynamic> delete(String path) => request('DELETE', path);
  Future<dynamic> patch(String path, Map<String, dynamic> data) =>
      request('PATCH', path, data: data);

  Future<dynamic> request(String method, String path,
      {Map<String, dynamic>? data,
      bool retry = true,
      Map<String, String>? headers}) async {
    final url = resolveUri(path);
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json'
    };
    if (accessToken != null) {
      requestHeaders['Authorization'] = 'Bearer $accessToken';
    }
    if (headers != null) requestHeaders.addAll(headers);
    final req = http.Request(method, url)..headers.addAll(requestHeaders);
    if (data != null) req.body = jsonEncode(data);
    http.Response response;
    try {
      final streamed =
          await _client.send(req).timeout(const Duration(seconds: 20));
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(
          'No se pudo conectar con el servidor. Revisa tu conexión y la URL de la API.',
          0,
          'API_TIMEOUT');
    } on SocketException {
      throw const ApiException(
          'No se pudo conectar con el servidor. Revisa tu conexión y la URL de la API.',
          0,
          'API_NETWORK_ERROR');
    } on HandshakeException {
      throw const ApiException(
          'No se pudo establecer una conexión segura con la API.',
          0,
          'API_TLS_ERROR');
    } on http.ClientException {
      throw const ApiException(
          'No se pudo conectar con el servidor. Revisa tu conexión y la URL de la API.',
          0,
          'API_NETWORK_ERROR');
    }
    if (response.statusCode == 401 && retry && refresh != null) {
      if (await refresh!()) {
        return request(method, path,
            data: data, retry: false, headers: headers);
      }
    }
    final body = _decodeBody(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final obj = body is Map<String, dynamic> ? body : <String, dynamic>{};
      throw ApiException(
          obj['mensaje']?.toString() ??
              'Error del servidor (${response.statusCode})',
          response.statusCode,
          obj['codigo']?.toString());
    }
    return body;
  }

  /// Carga una página real como multipart; el backend exige el campo "archivo".
  Future<dynamic> uploadPage(String path, Uint8List bytes, String filename,
      String mime, String idempotencyKey,
      {bool retry = true}) async {
    final url = resolveUri(path);
    final req = http.MultipartRequest('POST', url);
    req.headers['Accept'] = 'application/json';
    req.headers['Idempotency-Key'] = idempotencyKey;
    if (accessToken != null) {
      req.headers['Authorization'] = 'Bearer $accessToken';
    }
    final split = mime.split('/');
    req.files.add(http.MultipartFile.fromBytes('archivo', bytes,
        filename: filename, contentType: MediaType(split[0], split[1])));
    http.Response response;
    try {
      final streamed =
          await _client.send(req).timeout(const Duration(seconds: 60));
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(
          'No se pudo subir la página. Revisa tu conexión.',
          0,
          'UPLOAD_TIMEOUT');
    } on SocketException {
      throw const ApiException(
          'No se pudo subir la página. Revisa tu conexión.',
          0,
          'UPLOAD_NETWORK_ERROR');
    } on HandshakeException {
      throw const ApiException(
          'No se pudo establecer una conexión segura con la API.',
          0,
          'API_TLS_ERROR');
    } on http.ClientException {
      throw const ApiException(
          'No se pudo subir la página. Revisa tu conexión.',
          0,
          'UPLOAD_NETWORK_ERROR');
    }
    if (response.statusCode == 401 &&
        retry &&
        refresh != null &&
        await refresh!()) {
      return uploadPage(path, bytes, filename, mime, idempotencyKey,
          retry: false);
    }
    final body = _decodeBody(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final obj = body is Map ? body : <String, dynamic>{};
      throw ApiException(
          obj['mensaje']?.toString() ??
              'Error al subir (${response.statusCode})',
          response.statusCode,
          obj['codigo']?.toString());
    }
    return body;
  }

  dynamic _decodeBody(http.Response response) {
    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw ApiException(
          'El servidor devolvió una respuesta inválida.',
          response.statusCode,
          'RESPUESTA_INVALIDA',
        );
      }
      return null;
    }
  }

  void dispose() => _client.close();
}
