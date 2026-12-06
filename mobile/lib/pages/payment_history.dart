import 'package:flutter/material.dart';
import 'package:mobile/pages/payment.dart';
import 'package:mobile/services/api.dart';
import 'package:mobile/utils/price_format.dart';

class PaymentHistoryPage extends StatefulWidget {
  const PaymentHistoryPage({super.key});

  @override
  State<PaymentHistoryPage> createState() => _PaymentHistoryPageState();
}

class _PaymentHistoryPageState extends State<PaymentHistoryPage> {
  late Future<List<Map<String, dynamic>>> _paymentsFuture;

  @override
  void initState() {
    super.initState();
    _paymentsFuture = ApiService.getMyPayments();
  }

  void _reload() {
    setState(() {
      _paymentsFuture = ApiService.getMyPayments();
    });
  }

  Future<void> _openInvoice(Map<String, dynamic> payment) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaymentPage(
          paymentId: _intValue(payment, 'id'),
          initialPayment: payment,
        ),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _paymentsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Riwayat pembayaran gagal dimuat: ${snapshot.error}'),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _reload,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          );
        }
        final payments = snapshot.data!;
        if (payments.isEmpty) {
          return const Center(child: Text('Belum ada riwayat pembayaran.'));
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: payments.length,
            itemBuilder: (context, index) {
              final payment = payments[index];
              final booking = _mapValue(payment, 'booking');
              final venue = _mapValue(payment, 'venue');
              final court = _mapValue(payment, 'court');
              final paymentId = _intValue(payment, 'id');
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.receipt_long_outlined),
                  ),
                  title: Text(
                    '${_stringValue(court, 'name')} · ${_formatStatus(payment, booking)}',
                  ),
                  subtitle: Text(
                    '${_stringValue(venue, 'name')} · '
                    '${_stringValue(booking, 'bookingDate')}\n'
                    '${_stringValue(payment, 'transactionNumber')} · '
                    'Rp ${formatPrice(_intValue(payment, 'amount'))}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: paymentId > 0 ? () => _openInvoice(payment) : null,
                ),
              );
            },
          ),
        );
      },
    );
  }

  static Map<String, dynamic> _mapValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  static String _stringValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    return value is String ? value : '—';
  }

  static int _intValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  static String _formatStatus(
    Map<String, dynamic> payment,
    Map<String, dynamic> booking,
  ) {
    if (booking['status'] == 'cancelled') return 'Dibatalkan';
    switch (payment['status']) {
      case 'success':
        return 'Lunas';
      case 'failed':
        return 'Dibatalkan';
      default:
        return 'Menunggu pembayaran';
    }
  }
}
