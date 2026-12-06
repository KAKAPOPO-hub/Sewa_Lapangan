import 'package:flutter/material.dart';
import 'package:mobile/utils/price_format.dart';

class PaymentPage extends StatelessWidget {
  const PaymentPage({
    required this.booking,
    required this.courtName,
    required this.pricePerHour,
    super.key,
  });

  final Map<String, dynamic> booking;
  final String courtName;
  final int pricePerHour;

  @override
  Widget build(BuildContext context) {
    final bookingDate = _stringValue(booking, 'bookingDate');
    final startHour = _intValue(booking, 'startHour');
    final durationHours = _intValue(booking, 'durationHours');
    final totalPrice = _intValue(booking, 'totalPrice');
    final endHour = startHour + durationHours;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.check_circle, size: 64, color: Color(0xFF176B4D)),
          const SizedBox(height: 12),
          Text(
            'Booking berhasil dibuat',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PaymentRow(label: 'Lapangan', value: courtName),
                  _PaymentRow(label: 'Tanggal', value: bookingDate),
                  _PaymentRow(
                    label: 'Waktu',
                    value:
                        '${_formatHour(startHour)} - ${_formatHour(endHour)}',
                  ),
                  _PaymentRow(label: 'Durasi', value: '$durationHours jam'),
                  _PaymentRow(
                    label: 'Harga per jam',
                    value: 'Rp ${formatPrice(pricePerHour)}',
                  ),
                  const Divider(),
                  _PaymentRow(
                    label: 'Total',
                    value: 'Rp ${formatPrice(totalPrice)}',
                    emphasized: true,
                  ),
                  _PaymentRow(
                    label: 'Status',
                    value: _stringValue(booking, 'status'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Kembali'),
          ),
        ],
      ),
    );
  }

  String _formatHour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  String _stringValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    return value is String ? value : '-';
  }

  int _intValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: emphasized
                  ? const TextStyle(fontWeight: FontWeight.w700)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
