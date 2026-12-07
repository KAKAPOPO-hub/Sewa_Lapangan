import 'package:flutter/material.dart';

import '../services/api.dart';
import 'bookings_view.dart';

class BookingHistoryPage extends StatelessWidget {
  const BookingHistoryPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return BookingsView(
      embedded: embedded,
      loadBookings: ApiService.getMyBookings,
      title: 'Booking saya',
      subtitle: 'Semua booking lapangan dan status pembayarannya.',
      emptyTitle: 'Belum ada booking',
      emptyMessage:
          'Booking lapangan pertamamu akan muncul di sini setelah dibuat.',
    );
  }
}
