// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile/main.dart';
import 'package:mobile/pages/create.dart';
import 'package:mobile/services/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  testWidgets('login page opens registration page', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Sign in Your Account'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('X'), findsNWidgets(2));

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Create Your Account'), findsOneWidget);
    expect(find.text('Confirm Your Password'), findsOneWidget);
  });

  testWidgets('login form validates required fields', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Email tidak boleh kosong'), findsOneWidget);
    expect(find.text('Password tidak boleh kosong'), findsOneWidget);
  });

  testWidgets('restores a cached session with its backend role', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = _HomeApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('test.jwt.token');
    await ApiService.saveUser({
      'username': 'tester',
      'email': 'tester@example.com',
      'role': 'community',
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Court Owner 1'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(BottomBar), findsOneWidget);
    expect(find.text('Cari'), findsNothing);
    expect(client.requests.first.path, '/api/venues');
    expect(find.text('Cari lapangan olahraga...'), findsOneWidget);

    await tester.tap(find.text('Fun Game').first);
    await tester.pumpAndSettle();
    expect(find.text('Mini Soccer'), findsWidgets);

    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lapangan yang tidak ada');
    await tester.pumpAndSettle();
    expect(find.textContaining('Lapangan tidak ditemukan'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lihat lapangan'));
    await tester.tap(find.text('Lihat lapangan'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Court'), findsOneWidget);
    expect(client.requests.last.path, '/api/courts/3');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil').first);
    await tester.pumpAndSettle();
    expect(find.text('tester@example.com'), findsOneWidget);
  });

  testWidgets('owner dashboard loads its venue and opens its Court list', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = _HomeApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('owner.jwt.token');
    await ApiService.saveUser({
      'username': 'owner',
      'email': 'owner@example.com',
      'role': 'owner',
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Court Merdeka'), findsOneWidget);
    expect(find.text('Distribusi Court'), findsOneWidget);
    expect(find.text('Total Court: 1'), findsOneWidget);
    expect(find.text('Daftarkan Venue'), findsNothing);
    expect(client.requests.first.path, '/api/venues/me');

    await tester.tap(find.widgetWithText(FilledButton, 'Kelola Court'));
    await tester.pumpAndSettle();

    expect(find.text('Court Owner 1'), findsOneWidget);
    expect(client.requests.last.path, '/api/venues/7/courts');
  });

  testWidgets('admin dashboard displays the Court category chart', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = _HomeApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('admin.jwt.token');
    await ApiService.saveUser({
      'username': 'admin',
      'email': 'admin@example.com',
      'role': 'admin',
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Admin'), findsOneWidget);
    expect(find.text('Distribusi Court'), findsOneWidget);
    expect(find.text('Total Court: 1'), findsOneWidget);
    expect(client.requests.first.path, '/api/venues');
    expect(client.requests.last.path, '/api/venues/7/courts');
  });

  testWidgets('owner without a venue sees the one-time setup action', (
    WidgetTester tester,
  ) async {
    final client = _HomeApiClient(ownerVenueExists: false);
    ApiService.clientForTesting = client;
    await ApiService.saveToken('owner.jwt.token');
    await ApiService.saveUser({
      'username': 'owner',
      'email': 'owner@example.com',
      'role': 'owner',
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Daftarkan Venue'), findsOneWidget);
    expect(find.text('Create Venue'), findsNothing);
    expect(client.requests.single.path, '/api/venues/me');
  });

  testWidgets('create venue form is limited to owner sessions', (
    WidgetTester tester,
  ) async {
    await ApiService.saveToken('owner.jwt.token');
    await ApiService.saveUser({
      'username': 'owner',
      'email': 'owner@example.com',
      'role': 'owner',
    });

    await tester.pumpWidget(const MaterialApp(home: CreateVenuePage()));
    await tester.pumpAndSettle();
    expect(find.text('Nama Venue'), findsOneWidget);
    expect(find.text('Harga per Jam (Rp)'), findsNothing);
    expect(find.text('Simpan Venue'), findsOneWidget);

    await ApiService.saveUser({
      'username': 'user',
      'email': 'user@example.com',
      'role': 'user',
    });
    await tester.pumpWidget(
      const MaterialApp(home: CreateVenuePage(key: ValueKey('user'))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Halaman ini hanya untuk akun owner.'), findsOneWidget);
    expect(find.text('Simpan Venue'), findsNothing);
  });

  test('saves and clears JWT session in shared preferences', () async {
    await ApiService.saveToken('test.jwt.token');
    await ApiService.saveUser({
      'username': 'tester',
      'email': 'tester@example.com',
    });

    expect(await ApiService.getToken(), 'test.jwt.token');
    expect((await ApiService.getUser())?['username'], 'tester');

    await ApiService.logout();
    expect(await ApiService.getToken(), isNull);
  });
}

class _HomeApiClient extends http.BaseClient {
  _HomeApiClient({this.ownerVenueExists = true});

  final bool ownerVenueExists;
  final List<Uri> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    final isVenueList = request.url.path == '/api/venues';
    final isVenueDetail = request.url.path == '/api/venues/7';
    final isOwnerVenue = request.url.path == '/api/venues/me';
    final isCourtList = request.url.path == '/api/venues/7/courts';
    final isCourtDetail = request.url.path == '/api/courts/3';
    final venue = {
      'id': 7,
      'ownerId': 42,
      'name': 'Court Merdeka',
      'category': 'futsal',
      'address': 'Jl. Merdeka, Bandung',
      'openHour': 6,
      'closeHour': 23,
      'imageUrl': null,
      'imagePublicId': null,
      'createdAt': '2026-12-05T00:00:00.000Z',
    };
    final body = isVenueList
        ? {
            'success': true,
            'message': 'Venues fetched successfully',
            'data': {
              'venues': [venue],
            },
          }
        : isVenueDetail
        ? {
            'success': true,
            'message': 'Venue fetched successfully',
            'data': {'venue': venue},
          }
        : isOwnerVenue
        ? {
            'success': true,
            'message': 'Owner venue fetched successfully',
            'data': {'venue': ownerVenueExists ? venue : null},
          }
        : isCourtList
        ? {
            'success': true,
            'message': 'Courts fetched successfully',
            'data': {
              'courts': [
                {
                  'id': 3,
                  'venueId': 7,
                  'name': 'Court Owner 1',
                  'sportType': 'futsal',
                  'description': 'Court indoor',
                  'pricePerHour': 100000,
                  'status': 'active',
                },
              ],
            },
          }
        : isCourtDetail
        ? {
            'success': true,
            'message': 'Court fetched successfully',
            'data': {
              'court': {
                'id': 3,
                'venueId': 7,
                'name': 'Court Owner 1',
                'sportType': 'futsal',
                'description': 'Court indoor',
                'pricePerHour': 100000,
                'status': 'active',
                'imageUrl': null,
              },
            },
          }
        : {'success': false, 'message': 'Route tidak ditemukan'};

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      isVenueList ||
              isVenueDetail ||
              isOwnerVenue ||
              isCourtList ||
              isCourtDetail
          ? 200
          : 404,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}
