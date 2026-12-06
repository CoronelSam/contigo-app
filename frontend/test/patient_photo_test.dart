import 'dart:convert';
import 'dart:typed_data';

import 'package:contigo_frontend/core/api/api_client.dart';
import 'package:contigo_frontend/core/i18n/traducciones/familia_en.dart';
import 'package:contigo_frontend/features/pacientes/patient_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

final _jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4]);
final _png = Uint8List.fromList([
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  0,
  0,
  0,
  0,
]);
final _webp = Uint8List.fromList([
  ...ascii.encode('RIFF'),
  0,
  0,
  0,
  0,
  ...ascii.encode('WEBP'),
]);

/// Transporte simulado: guarda la última petición y responde en orden.
class _FakeClient extends http.BaseClient {
  _FakeClient(this.responses);
  final List<(int, String)> responses;
  final requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final (status, body) = responses[requests.length - 1];
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  test('reconoce JPEG, PNG y WebP por su contenido', () {
    expect(patientPhotoMime(_jpeg), 'image/jpeg');
    expect(patientPhotoMime(_png), 'image/png');
    expect(patientPhotoMime(_webp), 'image/webp');
    expect(
      patientPhotoMime(Uint8List.fromList(ascii.encode('%PDF-1.7'))),
      isNull,
    );
  });

  test('rechaza en el teléfono lo que el backend no aceptaría', () {
    expect(patientPhotoProblem(_jpeg), isNull);
    expect(patientPhotoProblem(Uint8List(0)), isNotNull);
    expect(
      patientPhotoProblem(Uint8List.fromList(ascii.encode('%PDF-1.7'))),
      'La foto debe ser una imagen JPG, PNG o WebP.',
    );
    final big = Uint8List(patientPhotoMaxBytes + 1)
      ..setRange(0, 3, [0xff, 0xd8, 0xff]);
    expect(patientPhotoProblem(big), contains('10 MB'));
  });

  test('PUT /pacientes/:id/foto es multipart con el campo foto', () async {
    final transport = _FakeClient([
      (200, '{"id":"p1","fotoArchivoId":"a1","tutores":[]}'),
    ]);
    final api = ApiClient(baseUrl: 'https://api.example.test/api/v1')
      ..accessToken = 'token-de-prueba';
    addTearDown(api.dispose);

    final patient = await uploadPatientPhoto(
      api,
      'p1',
      _png,
      client: transport,
    );

    expect(patient['fotoArchivoId'], 'a1');
    final request = transport.requests.single as http.MultipartRequest;
    expect(request.method, 'PUT');
    expect(request.url.path, '/api/v1/pacientes/p1/foto');
    expect(request.headers['Authorization'], 'Bearer token-de-prueba');
    expect(request.files.single.field, 'foto');
    expect(request.files.single.contentType.mimeType, 'image/png');
    expect(request.files.single.length, _png.length);
  });

  test('renueva la sesión una vez ante 401', () async {
    final transport = _FakeClient([
      (401, '{"codigo":"NO_AUTENTICADO","mensaje":"Token vencido"}'),
      (200, '{"id":"p1","fotoArchivoId":"a2","tutores":[]}'),
    ]);
    var refreshed = 0;
    final api = ApiClient(baseUrl: 'https://api.example.test/api/v1')
      ..refresh = () async {
        refreshed++;
        return true;
      };
    addTearDown(api.dispose);

    final patient = await uploadPatientPhoto(
      api,
      'p1',
      _jpeg,
      client: transport,
    );
    expect(patient['fotoArchivoId'], 'a2');
    expect(refreshed, 1);
    expect(transport.requests, hasLength(2));
  });

  test(
    'los errores del backend llegan con su código y en palabras claras',
    () async {
      final transport = _FakeClient([
        (413, '{"codigo":"ARCHIVO_DEMASIADO_GRANDE","mensaje":"Muy grande"}'),
      ]);
      final api = ApiClient(baseUrl: 'https://api.example.test/api/v1');
      addTearDown(api.dispose);

      Object? failure;
      try {
        await uploadPatientPhoto(api, 'p1', _jpeg, client: transport);
      } catch (e) {
        failure = e;
      }
      expect(
        failure,
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'ARCHIVO_DEMASIADO_GRANDE',
        ),
      );
      expect(patientPhotoErrorText(failure!), contains('10 MB'));
      for (final code in [
        'ARCHIVO_TIPO_NO_PERMITIDO',
        'ARCHIVO_DANADO',
        'SUBIDA_INVALIDA',
        'NO_ENCONTRADO',
      ]) {
        final text = patientPhotoErrorText(ApiException('x', 400, code));
        expect(familiaEnglish.containsKey(text), isTrue, reason: code);
      }
    },
  );
}
