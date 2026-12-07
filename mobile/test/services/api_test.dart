import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile/services/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _expectedApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://5rtjfbbz-5000.asse.devtunnels.ms/api',
);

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

  test(
    'user payment history fetches payments from the authenticated endpoint',
    () async {
      final client = _AuthApiClient();
      ApiService.clientForTesting = client;
      await ApiService.saveToken('user.jwt.token');

      final payments = await ApiService.getMyPayments();

      expect(client.requests.single.method, 'GET');
      expect(client.requests.single.url.path, '/api/payments/me');
      expect(
        client.requests.single.url.origin,
        Uri.parse(_expectedApiBaseUrl).origin,
      );
      expect(
        client.requests.single.headers['Authorization'],
        'Bearer user.jwt.token',
      );
      expect(payments, hasLength(1));
      expect(payments.single['id'], 50);
    },
  );

  test('booking and fun game lists use their resource endpoints', () async {
    final client = _AuthApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('user.jwt.token');

    final myBookings = await ApiService.getMyBookings();
    final ownerBookings = await ApiService.getOwnerBookings();
    final games = await ApiService.getFunGames();

    expect(
      client.requests.map((request) => request.url.path),
      containsAll([
        '/api/bookings/me',
        '/api/owner/bookings',
        '/api/fun-games',
      ]),
    );
    expect(myBookings, hasLength(1));
    expect(ownerBookings, hasLength(1));
    expect(games, hasLength(1));
  });

  test('dummy payment posts to the authenticated payment endpoint', () async {
    final client = _AuthApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('user.jwt.token');

    final response = await ApiService.payDummy(50);

    expect(client.requests.single.method, 'POST');
    expect(client.requests.single.url.path, '/api/payments/50/pay');
    expect(
      client.requests.single.headers['Authorization'],
      'Bearer user.jwt.token',
    );
    expect((response['data'] as Map)['payment']['status'], 'success');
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

  test('court creation uses owner JWT and image multipart field', () async {
    final tempDirectory = await Directory.systemTemp.createTemp(
      'create-court-test',
    );
    final image = File(
      '${tempDirectory.path}${Platform.pathSeparator}court.png',
    );
    await image.writeAsBytes([0x89, 0x50, 0x4e, 0x47]);

    try {
      final client = _AuthApiClient();
      ApiService.clientForTesting = client;
      await ApiService.saveToken('owner.jwt.token');

      final response = await ApiService.createCourt(
        venueId: 7,
        name: 'Court Central',
        sportType: 'badminton',
        pricePerHour: 80000,
        description: 'Court indoor',
        imagePath: image.path,
      );

      final request = client.requests.single as http.MultipartRequest;
      expect(request.url.path, '/api/venues/7/courts');
      expect(request.headers['Authorization'], 'Bearer owner.jwt.token');
      expect(request.fields, {
        'name': 'Court Central',
        'sportType': 'badminton',
        'pricePerHour': '80000',
        'description': 'Court indoor',
      });
      expect(request.files, hasLength(1));
      expect(request.files.single.field, 'image');
      expect(request.files.single.contentType.mimeType, 'image/png');
      expect(
        (response['data'] as Map)['court']['imageUrl'],
        'https://res.cloudinary.com/test/court.png',
      );
    } finally {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('court update and delete use authenticated Court endpoints', () async {
    final client = _AuthApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('owner.jwt.token');

    await ApiService.updateCourt(
      courtId: 3,
      name: 'Court Updated',
      sportType: 'badminton',
      description: 'Updated description',
      pricePerHour: 90000,
      status: 'active',
    );
    await ApiService.deleteCourt(3);

    expect(client.requests, hasLength(2));
    final update = client.requests.first as http.Request;
    expect(update.method, 'PATCH');
    expect(update.url.path, '/api/courts/3');
    expect(update.headers['Authorization'], 'Bearer owner.jwt.token');
    expect(jsonDecode(update.body), {
      'name': 'Court Updated',
      'sportType': 'badminton',
      'description': 'Updated description',
      'pricePerHour': 90000,
      'status': 'active',
    });

    final deletion = client.requests.last;
    expect(deletion.method, 'DELETE');
    expect(deletion.url.path, '/api/courts/3');
    expect(deletion.headers['Authorization'], 'Bearer owner.jwt.token');
  });
}

class _AuthApiClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final isRegister = request.url.path == '/api/auth/register';
    final isVenueCreate = request.url.path == '/api/venues';
    final isCourtCreate = request.url.path == '/api/venues/7/courts';
    final isCourtUpdate =
        request.method == 'PATCH' && request.url.path == '/api/courts/3';
    final isCourtDelete =
        request.method == 'DELETE' && request.url.path == '/api/courts/3';
    final isDummyPayment =
        request.method == 'POST' && request.url.path == '/api/payments/50/pay';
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
        : isCourtCreate
        ? {
            'success': true,
            'message': 'Court created successfully',
            'data': {
              'court': {
                'id': 3,
                'name': 'Court Central',
                'imageUrl': 'https://res.cloudinary.com/test/court.png',
              },
            },
          }
        : isCourtUpdate || isCourtDelete
        ? {
            'success': true,
            'message': isCourtUpdate
                ? 'Court updated successfully'
                : 'Court deleted successfully',
            'data': {
              'court': {
                'id': 3,
                'name': 'Court Updated',
                'sportType': 'badminton',
                'pricePerHour': 90000,
                'status': isCourtDelete ? 'inactive' : 'active',
              },
            },
          }
        : isDummyPayment
        ? {
            'success': true,
            'data': {
              'payment': {'id': 50, 'status': 'success'},
              'booking': {'id': 21, 'status': 'paid'},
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
        : request.url.path == '/api/payments/me'
        ? {
            'success': true,
            'data': {
              'payments': [
                {
                  'id': 50,
                  'status': 'pending',
                  'booking': {'status': 'pending'},
                },
              ],
            },
          }
        : request.url.path == '/api/bookings/me'
        ? {
            'success': true,
            'data': {
              'bookings': [
                {'id': 21, 'status': 'paid'},
              ],
            },
          }
        : request.url.path == '/api/owner/bookings'
        ? {
            'success': true,
            'data': {
              'bookings': [
                {'id': 22, 'status': 'pending'},
              ],
            },
          }
        : request.url.path == '/api/fun-games'
        ? {
            'success': true,
            'data': {
              'games': [
                {'id': 1, 'title': 'Mini Soccer'},
              ],
            },
          }
        : [];
    final statusCode = isRegister || isCourtCreate ? 201 : 200;

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      statusCode,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}
