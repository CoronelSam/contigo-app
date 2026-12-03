import 'dart:convert';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeClient extends http.BaseClient {
  _FakeClient({this.body = '{"ok":true}', this.failure});

  final String body;
  final Object? failure;
  int requestCount = 0;
  Uri? lastUri;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requestCount++;
    lastUri = request.url;
    if (failure != null) throw failure!;
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  test('release configuration rejects remote HTTP before sending requests',
      () async {
    final transport = _FakeClient();
    final api = ApiClient(
      baseUrl: 'http://api.example.test/api/v1',
      client: transport,
      allowInsecureDevelopment: false,
    );
    addTearDown(api.dispose);

    await expectLater(
      api.get('/health'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.status, 'status', 0)
            .having((error) => error.code, 'code', 'API_URL_INSEGURA'),
      ),
    );
    expect(transport.requestCount, 0);
  });

  test('development configuration allows HTTP for a LAN backend', () async {
    final transport = _FakeClient();
    final api = ApiClient(
      baseUrl: 'http://192.168.1.25:3000/api/v1',
      client: transport,
      allowInsecureDevelopment: true,
    );
    addTearDown(api.dispose);

    expect(await api.get('/health'), {'ok': true});
    expect(transport.lastUri?.host, '192.168.1.25');
    expect(transport.requestCount, 1);
  });

  test('base URLs cannot embed credentials or a query string', () {
    for (final baseUrl in [
      'https://user:secret@api.example.test/api/v1',
      'https://api.example.test/api/v1?token=secret',
    ]) {
      final api = ApiClient(baseUrl: baseUrl, client: _FakeClient());
      addTearDown(api.dispose);

      expect(
        () => api.resolveUri('/health'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.code,
            'code',
            'API_URL_INVALIDA',
          ),
        ),
      );
    }
  });

  test('remote HTTPS and local emulator HTTP APIs remain usable', () async {
    for (final baseUrl in [
      'https://api.example.test/api/v1',
      'http://10.0.2.2:3000/api/v1',
    ]) {
      final transport = _FakeClient();
      final api = ApiClient(baseUrl: baseUrl, client: transport);
      addTearDown(api.dispose);

      final path =
          baseUrl.startsWith('https://') ? '/health?status=open' : '/health';
      expect(await api.get(path), {'ok': true});
      expect(transport.requestCount, 1);
      if (baseUrl.startsWith('https://')) {
        expect(transport.lastUri?.queryParameters, {'status': 'open'});
      }
    }
  });

  test('malformed success responses and unexpected transport errors surface',
      () async {
    final malformedApi = ApiClient(
      baseUrl: 'https://api.example.test/api/v1',
      client: _FakeClient(body: '<html>gateway error</html>'),
    );
    addTearDown(malformedApi.dispose);

    await expectLater(
      malformedApi.get('/health'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.status, 'status', 200)
            .having(
              (error) => error.code,
              'code',
              'RESPUESTA_INVALIDA',
            ),
      ),
    );

    final brokenApi = ApiClient(
      baseUrl: 'https://api.example.test/api/v1',
      client: _FakeClient(failure: StateError('unexpected transport failure')),
    );
    addTearDown(brokenApi.dispose);

    await expectLater(
      brokenApi.get('/health'),
      throwsA(isA<StateError>()),
    );
  });
}
