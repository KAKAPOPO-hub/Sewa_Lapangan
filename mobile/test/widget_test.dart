// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

    await ApiService.saveToken('test.jwt.token');
    await ApiService.saveUser({
      'username': 'tester',
      'email': 'tester@example.com',
      'role': 'community',
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Role: community'), findsOneWidget);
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
