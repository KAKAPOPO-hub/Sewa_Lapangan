import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile/services/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('register and login use Lapangan auth endpoints and payloads', () async {
    final client = _AuthApiClient();
    ApiService.clientForTesting = client;

    await ApiService.register(
      username: 'tester',
      email: 'tester@example.com',
      password: 'secret123',
    );
    await ApiService.login(email: 'tester@example.com', password: 'secret123');

    expect(client.requests, hasLength(2));
    expect(client.requests[0].url.path, '/api/auth/register');
    expect(jsonDecode((client.requests[0] as http.Request).body), {
      'username': 'tester',
      'email': 'tester@example.com',
      'password': 'secret123',
    });
    expect(client.requests[1].url.path, '/api/auth/login');
    expect(jsonDecode((client.requests[1] as http.Request).body), {
      'email': 'tester@example.com',
      'password': 'secret123',
    });
    expect(await ApiService.getToken(), 'signed.jwt.token');
    expect((await ApiService.getUser())?['role'], 'owner');
  });

  test(
    'protected requests use the stored JWT and logout clears the session',
    () async {
      final client = _AuthApiClient();
      ApiService.clientForTesting = client;
      await ApiService.login(
        email: 'tester@example.com',
        password: 'secret123',
      );

      final session = await ApiService.getSession();
      expect(session?.user['role'], 'owner');
      await ApiService.post('/api/venues', {
        'name': 'Venue test',
        'category': 'futsal',
        'address': 'Test address',
        'openHour': 8,
        'closeHour': 22,
      });
      expect(client.requests.last.url.path, '/api/venues');
      expect(
        client.requests.last.headers['Authorization'],
        'Bearer signed.jwt.token',
      );

      await ApiService.logout();
      expect(await ApiService.getToken(), isNull);
      expect(await ApiService.getUser(), isNull);
      expect(await ApiService.getSession(), isNull);
    },
  );

  test('owner venue request uses the authenticated private endpoint', () async {
    final client = _AuthApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('owner.jwt.token');

    await ApiService.getOwnerVenue();

    expect(client.requests.single.url.path, '/api/venues/me');
    expect(
      client.requests.single.headers['Authorization'],
      'Bearer owner.jwt.token',
    );
  });

  test('venue creation uses owner JWT and backend multipart fields', () async {
    final tempDirectory = await Directory.systemTemp.createTemp(
      'create-venue-test',
    );
    final image = File(
      '${tempDirectory.path}${Platform.pathSeparator}court.jpg',
    );
    await image.writeAsBytes([1, 2, 3]);

    try {
      final client = _AuthApiClient();
      ApiService.clientForTesting = client;
      await ApiService.saveToken('owner.jwt.token');

      await ApiService.createVenue(
        name: 'Court Central',
        category: 'futsal',
        address: 'Jl. Merdeka 1, Bandung',
        imagePath: image.path,
      );

      final request = client.requests.single as http.MultipartRequest;
      expect(request.url.path, '/api/venues');
      expect(request.headers['Authorization'], 'Bearer owner.jwt.token');
      expect(request.fields, {
        'name': 'Court Central',
        'category': 'futsal',
        'address': 'Jl. Merdeka 1, Bandung',
      });
      expect(request.files, hasLength(1));
      expect(request.files.single.field, 'image');
      expect(request.files.single.contentType.mimeType, 'image/jpeg');
    } finally {
      await tempDirectory.delete(recursive: true);
    }
  });
}

class _AuthApiClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final isRegister = request.url.path == '/api/auth/register';
    final isVenueCreate = request.url.path == '/api/venues';
    final body = isRegister
        ? {
            'success': true,
            'message': 'Register successful',
            'data': {
              'user': {
                'id': 42,
                'username': 'tester',
                'email': 'tester@example.com',
                'role': 'user',
              },
            },
          }
        : isVenueCreate
        ? {
            'success': true,
            'message': 'Venue created successfully',
            'data': {
              'venue': {'id': 1, 'name': 'Court Central'},
            },
          }
        : request.url.path == '/api/auth/login'
        ? {
            'success': true,
            'message': 'Login successful',
            'data': {
              'token': 'signed.jwt.token',
              'user': {
                'id': 42,
                'username': 'tester',
                'email': 'tester@example.com',
                'role': 'owner',
              },
            },
          }
        : [];
    final statusCode = isRegister ? 201 : 200;

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      statusCode,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}
