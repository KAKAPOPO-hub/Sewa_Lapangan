import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile/pages/payment_history.dart';
import 'package:mobile/services/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('invoice shows dummy payment details and pay button', (tester) async {
    final client = _PaymentHistoryApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('user.jwt.token');

    await tester.pumpWidget(const MaterialApp(home: PaymentHistoryPage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Court A'), findsOneWidget);
    expect(find.textContaining('Menunggu pembayaran'), findsOneWidget);
    await tester.tap(find.textContaining('Court A'));
    await tester.pumpAndSettle();

    expect(find.text('Invoice Pembayaran'), findsOneWidget);
    expect(find.text('Venue Central'), findsOneWidget);
    expect(find.text('Bayar Sekarang'), findsOneWidget);
    expect(find.textContaining('Bukti transfer'), findsNothing);
  });

  testWidgets('dummy pay button sends backend request and opens success page', (tester) async {
    final client = _PaymentHistoryApiClient();
    ApiService.clientForTesting = client;
    await ApiService.saveToken('user.jwt.token');

    await tester.pumpWidget(const MaterialApp(home: PaymentHistoryPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Court A'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bayar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Pembayaran Berhasil'), findsWidgets);
    final payRequests = client.requests.where(
      (request) => request.url.path == '/api/payments/50/pay',
    );
    expect(payRequests, isNotEmpty);
    expect(payRequests.single.method, 'POST');
  });
}

class _PaymentHistoryApiClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final body = request.method == 'POST'
        ? {
            'success': true,
            'data': {
              'payment': {
                'id': 50,
                'status': 'success',
                'amount': 80000,
                'transactionNumber': 'COURT-TEST-1',
                'booking': {
                  'bookingDate': '2026-12-07',
                  'startHour': 8,
                  'durationHours': 1,
                  'status': 'paid',
                },
                'venue': {'name': 'Venue Central'},
                'court': {'name': 'Court A'},
              },
            },
          }
        : {
            'success': true,
            'data': {
              'payments': [
                {
                  'id': 50,
                  'paymentMethod': 'bank_transfer',
                  'amount': 80000,
                  'status': 'pending',
                  'transactionNumber': 'COURT-TEST-1',
                  'booking': {
                    'bookingDate': '2026-12-07',
                    'startHour': 8,
                    'durationHours': 1,
                    'status': 'pending',
                  },
                  'venue': {'name': 'Venue Central'},
                  'court': {'name': 'Court A'},
                },
              ],
            },
          };
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      request: request,
      headers: {'content-type': 'application/json'},
    );
  }
}
