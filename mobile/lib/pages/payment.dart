import 'package:flutter/material.dart';
import 'package:mobile/pages/payment_history.dart';
import 'package:mobile/services/api.dart';
import 'package:mobile/utils/price_format.dart';

class PaymentPage extends StatefulWidget {
  const PaymentPage({required this.paymentId, this.initialPayment, super.key});

  final int paymentId;
  final Map<String, dynamic>? initialPayment;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Future<Map<String, dynamic>> _paymentFuture;
  bool _isPaying = false;

  @override
  void initState() {
    super.initState();
    _paymentFuture = widget.initialPayment == null
        ? ApiService.getPayment(widget.paymentId)
        : Future.value(widget.initialPayment);
  }

  void _reload() {
    setState(() => _paymentFuture = ApiService.getPayment(widget.paymentId));
  }

  Future<void> _pay() async {
    if (_isPaying) return;
    setState(() => _isPaying = true);
    try {
      final result = await ApiService.payDummy(widget.paymentId);
      final data = result['data'];
      final payment = data is Map && data['payment'] is Map
          ? Map<String, dynamic>.from(data['payment'] as Map)
          : await ApiService.getPayment(widget.paymentId);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PaymentSuccessPage(
            paymentId: widget.paymentId,
            payment: payment,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Invoice Pembayaran')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _paymentFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Invoice gagal dimuat: ${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _reload, child: const Text('Coba lagi')),
                  ],
                ),
              ),
            );
          }
          return _buildInvoice(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildInvoice(Map<String, dynamic> payment) {
    final booking = _map(payment, 'booking');
    final venue = _map(payment, 'venue');
    final court = _map(payment, 'court');
    final startHour = _int(booking, 'startHour');
    final duration = _int(booking, 'durationHours');
    final status = _string(payment, 'status');
    final canPay = status == 'pending' && _string(booking, 'status') == 'pending';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InvoiceRow(label: 'Nomor transaksi', value: _string(payment, 'transactionNumber')),
                      _InvoiceRow(label: 'Venue', value: _string(venue, 'name')),
                      _InvoiceRow(label: 'Court', value: _string(court, 'name')),
                      _InvoiceRow(label: 'Tanggal Booking', value: _string(booking, 'bookingDate')),
                      _InvoiceRow(label: 'Jam Booking', value: '${_hour(startHour)} - ${_hour(startHour + duration)}'),
                      _InvoiceRow(label: 'Durasi', value: '$duration jam'),
                      const Divider(),
                      _InvoiceRow(label: 'Total pembayaran', value: 'Rp ${formatPrice(_int(payment, 'amount'))}', emphasized: true),
                      _InvoiceRow(label: 'Status pembayaran', value: status == 'success' ? 'Berhasil' : 'Menunggu pembayaran'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _isPaying || !canPay ? null : _pay,
                child: _isPaying
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(status == 'success' ? 'Sudah Dibayar' : 'Bayar Sekarang'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Map<String, dynamic> _map(Map<String, dynamic> value, String key) {
    final item = value[key];
    return item is Map ? Map<String, dynamic>.from(item) : {};
  }
  String _string(Map<String, dynamic> value, String key) {
    final item = value[key];
    return item is String && item.isNotEmpty ? item : '—';
  }
  int _int(Map<String, dynamic> value, String key) {
    final item = value[key];
    return item is num ? item.toInt() : 0;
  }
  String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}

class PaymentSuccessPage extends StatelessWidget {
  const PaymentSuccessPage({required this.paymentId, required this.payment, super.key});
  final int paymentId;
  final Map<String, dynamic> payment;

  @override
  Widget build(BuildContext context) {
    final booking = payment['booking'] is Map
        ? Map<String, dynamic>.from(payment['booking'] as Map)
        : <String, dynamic>{};
    final court = payment['court'] is Map
        ? Map<String, dynamic>.from(payment['court'] as Map)
        : <String, dynamic>{};
    final startHour = _int(booking, 'startHour');
    final duration = _int(booking, 'durationHours');
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran Berhasil')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Center(child: CircleAvatar(radius: 42, child: Icon(Icons.check, size: 48))),
          const SizedBox(height: 16),
          const Text('Pembayaran Berhasil', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _InvoiceRow(label: 'Nomor transaksi', value: _string(payment, 'transactionNumber')),
                  _InvoiceRow(label: 'Court', value: _string(court, 'name')),
                  _InvoiceRow(label: 'Tanggal', value: _string(booking, 'bookingDate')),
                  _InvoiceRow(label: 'Jam', value: '${_hour(startHour)} - ${_hour(startHour + duration)}'),
                  _InvoiceRow(label: 'Total', value: 'Rp ${formatPrice(_int(payment, 'amount'))}', emphasized: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Kembali ke Beranda'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PaymentHistoryPage()),
            ),
            child: const Text('Lihat Riwayat Booking'),
          ),
        ],
      ),
    );
  }
  String _string(Map<String, dynamic> value, String key) => value[key] is String ? value[key] as String : '—';
  int _int(Map<String, dynamic> value, String key) => value[key] is num ? (value[key] as num).toInt() : 0;
  String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.label, required this.value, this.emphasized = false});
  final String label;
  final String value;
  final bool emphasized;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Expanded(child: Text(value, textAlign: TextAlign.right, style: emphasized ? const TextStyle(fontWeight: FontWeight.bold) : null)),
      ],
    ),
  );
}
