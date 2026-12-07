import 'package:flutter/material.dart';

import '../services/api.dart';
import 'bookings_view.dart';

class OwnerBookingsPage extends StatelessWidget {
  const OwnerBookingsPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return BookingsView(
      embedded: embedded,
      showCustomer: true,
      loadBookings: ApiService.getOwnerBookings,
      title: 'Booking masuk',
      subtitle: 'Pantau siapa yang memesan lapanganmu dan status pembayarannya.',
      emptyTitle: 'Belum ada booking masuk',
      emptyMessage:
          'Booking dari pengguna akan muncul di sini setelah lapangan dipesan.',
    );
  }
}
