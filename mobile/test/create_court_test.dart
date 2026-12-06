import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile/pages/court_detail.dart';
import 'package:mobile/pages/create_court.dart';
import 'package:mobile/pages/owner_courts.dart';
import 'package:mobile/services/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Create Court validates required fields and image', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateCourtPage(venueId: 7, venueName: 'Venue Central'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Venue: Venue Central'), findsOneWidget);
    await tester.tap(find.text('Simpan Court'));
    await tester.pumpAndSettle();

    expect(find.text('Nama Court wajib diisi'), findsOneWidget);
    expect(find.text('Jenis olahraga wajib diisi'), findsOneWidget);
    expect(find.text('Masukkan harga per jam yang valid'), findsOneWidget);
    expect(find.text('Gambar wajib dipilih'), findsOneWidget);
  });

  testWidgets('Owner Court list displays imageUrl and opens Create Court', (
    tester,
  ) async {
    final client = _OwnerCourtsApiClient();
    ApiService.clientForTesting = client;

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCourtsPage(venueId: 7, venueName: 'Venue Central'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Court A'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as NetworkImage).url,
      'https://res.cloudinary.com/test/court-a.png',
    );

    await tester.tap(find.byTooltip('Tambah Court'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Court'), findsOneWidget);
    expect(find.text('Venue: Venue Central'), findsOneWidget);
    expect(client.requests.first.url.path, '/api/venues/7/courts');
  });

  testWidgets('Court list opens details and shows Court fields', (
    tester,
  ) async {
    final client = _OwnerCourtsApiClient();
    ApiService.clientForTesting = client;

    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCourtsPage(venueId: 7, venueName: 'Venue Central'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Court A'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Court'), findsOneWidget);
    expect(find.text('Jenis olahraga: badminton'), findsOneWidget);
    expect(find.text('Harga per jam: Rp 80,000'), findsOneWidget);
    expect(find.text('Court A description'), findsOneWidget);
    expect(
      client.requests.any(
        (request) =>
            request.method == 'GET' && request.url.path == '/api/courts/3',
      ),
      isTrue,
    );
  });

  testWidgets('User can open booking form from Court detail', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = _OwnerCourtsApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('user.jwt.token');
    await ApiService.saveUser({
      'username': 'user',
      'email': 'user@example.com',
      'role': 'user',
    });

    await tester.pumpWidget(
      const MaterialApp(home: CourtDetailPage(courtId: 3)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Booking Sekarang'), findsOneWidget);
    await tester.tap(find.text('Booking Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Booking Lapangan'), findsOneWidget);
    expect(find.text('Konfirmasi Booking'), findsOneWidget);
    expect(find.text('Waktu bermain'), findsOneWidget);
    expect(find.text('Pilihan: 08:00 - 09:00'), findsOneWidget);
    expect(find.text('Metode pembayaran'), findsOneWidget);
    await tester.tap(find.text('Konfirmasi Booking'));
    await tester.pumpAndSettle();
    expect(find.text('Invoice Pembayaran'), findsOneWidget);
    expect(find.text('Menunggu pembayaran'), findsOneWidget);
    expect(find.text('Bank Transfer'), findsOneWidget);
    expect(
      client.requests.any(
        (request) =>
            request.method == 'POST' &&
            request.url.path == '/api/bookings' &&
            (jsonDecode((request as http.Request).body)
                    as Map<String, dynamic>)['payment_method'] ==
                'bank_transfer',
      ),
      isTrue,
    );
  });

  testWidgets('Owner can edit and deactivate a Court from the list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = _OwnerCourtsApiClient();
    ApiService.clientForTesting = client;
    await tester.pumpWidget(
      const MaterialApp(
        home: OwnerCourtsPage(venueId: 7, venueName: 'Venue Central'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aksi Court A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Court'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('courtName')), 'Court B');
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Court B'), findsOneWidget);
    expect(
      client.requests.any(
        (request) =>
            request.method == 'PATCH' && request.url.path == '/api/courts/3',
      ),
      isTrue,
    );

    await tester.tap(find.byTooltip('Aksi Court B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus Court'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Riwayat booking tetap disimpan'),
      findsOneWidget,
    );
    await tester.tap(find.text('Hapus Court').last);
    await tester.pumpAndSettle();

    expect(find.text('Belum ada Court'), findsOneWidget);
    expect(client.deleted, isTrue);
    expect(
      client.requests.any(
        (request) =>
            request.method == 'DELETE' && request.url.path == '/api/courts/3',
      ),
      isTrue,
    );
  });
}

class _OwnerCourtsApiClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];
  final Map<String, dynamic> court = {
    'id': 3,
    'name': 'Court A',
    'sportType': 'badminton',
    'description': 'Court A description',
    'pricePerHour': 80000,
    'status': 'active',
    'imageUrl': 'https://res.cloudinary.com/test/court-a.png',
  };
  bool deleted = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    Map<String, dynamic> body;
    if (request.url.path == '/api/courts/3/booked-slots') {
      final bookedSlots = [
        {'startHour': 15, 'endHour': 16, 'scope': 'court'},
      ];
      body = {
        'success': true,
        'data': {'slots': bookedSlots},
      };
    } else if (request.url.path == '/api/courts/3/availability') {
      final startTime = request.url.queryParameters['startTime'];
      final endTime = request.url.queryParameters['endTime'];
      final date = request.url.queryParameters['date'];
      final available =
          !(date == '2026-12-06' && startTime == '15:00' && endTime == '16:00');
      body = {
        'success': true,
        'data': {'available': available},
      };
    } else if (request.method == 'POST' &&
        request.url.path == '/api/bookings') {
      final payload =
          jsonDecode((request as http.Request).body) as Map<String, dynamic>;
      final booking = {
        'id': 99,
        'courtId': payload['court_id'],
        'bookingDate': payload['booking_date'],
        'startHour': payload['start_hour'],
        'durationHours': payload['duration_hours'],
        'totalPrice': 80000 * (payload['duration_hours'] as int),
        'status': 'pending',
      };
      body = {
        'success': true,
        'data': {
          'booking': booking,
          'payment': {
            'id': 50,
            'bookingId': 99,
            'paymentMethod': payload['payment_method'],
            'amount': booking['totalPrice'],
            'status': 'pending',
            'transactionNumber': 'COURT-TEST-1',
          },
        },
      };
    } else if (request.url.path == '/api/payments/me/50') {
      body = {
        'success': true,
        'data': {
          'payment': {
            'id': 50,
            'bookingId': 99,
            'paymentMethod': 'bank_transfer',
            'amount': 80000,
            'proofUrl': null,
            'status': 'pending',
            'transactionNumber': 'COURT-TEST-1',
            'rejectionReason': null,
            'booking': {
              'id': 99,
              'bookingDate': '2026-12-07',
              'startHour': 8,
              'durationHours': 1,
              'status': 'pending',
            },
            'venue': {'name': 'Venue Central'},
            'court': {'name': 'Court A'},
            'paymentInstructions': {
              'type': 'bank_transfer',
              'bankName': 'Bank Test',
              'accountName': 'Court',
              'accountNumber': '123456',
            },
          },
        },
      };
    } else if (request.method == 'PATCH') {
      court.addAll(
        jsonDecode((request as http.Request).body) as Map<String, dynamic>,
      );
      body = {
        'success': true,
        'data': {'court': Map<String, dynamic>.from(court)},
      };
    } else if (request.method == 'DELETE') {
      deleted = true;
      body = {'success': true, 'message': 'Court deleted successfully'};
    } else if (request.url.path == '/api/courts/3') {
      body = {
        'success': true,
        'data': {'court': Map<String, dynamic>.from(court)},
      };
    } else {
      body = {
        'success': true,
        'data': {
          'courts': deleted ? [] : [Map<String, dynamic>.from(court)],
        },
      };
    }

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}
