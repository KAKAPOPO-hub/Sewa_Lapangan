import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile/pages/fun_game.dart';
import 'package:mobile/services/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Fun Game shows an honest empty state', (tester) async {
    ApiService.clientForTesting = _FunGameApiClient(games: const []);

    await tester.pumpWidget(const MaterialApp(home: FunGamePage()));
    await tester.pumpAndSettle();

    expect(find.text('Fun Game'), findsOneWidget);
    expect(find.text('Belum ada Fun Game'), findsOneWidget);
    expect(find.text('Ikut Kegiatan'), findsNothing);
  });

  testWidgets('Fun Game renders backend activities without a join action', (
    tester,
  ) async {
    ApiService.clientForTesting = _FunGameApiClient(
      games: const [
        {
          'id': 1,
          'title': 'Mini Soccer',
          'category': 'Mini Soccer',
          'playDate': '2026-12-12',
          'startHour': 16,
          'maxPlayers': 20,
          'feePerPerson': 35000,
          'venueName': 'Court Merdeka',
        },
      ],
    );

    await tester.pumpWidget(const MaterialApp(home: FunGamePage()));
    await tester.pumpAndSettle();

    expect(find.text('Mini Soccer'), findsWidgets);
    expect(find.text('Court Merdeka'), findsOneWidget);
    expect(find.text('Pendaftaran belum dibuka'), findsOneWidget);
    expect(find.text('Ikut Kegiatan'), findsNothing);
  });
}

class _FunGameApiClient extends http.BaseClient {
  _FunGameApiClient({required this.games});

  final List<Map<String, dynamic>> games;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = {
      'success': true,
      'message': 'Fun games fetched successfully',
      'data': {'games': games},
    };

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}
