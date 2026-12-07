import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';
import 'booking_history.dart';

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
      appBar: AppBar(),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _paymentFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _PaymentLoading(label: 'Memuat invoice...');
          }
          if (snapshot.hasError) {
            return _PaymentState(
              icon: Icons.cloud_off_outlined,
              title: 'Invoice gagal dimuat',
              message: snapshot.error.toString(),
              onRetry: _reload,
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
    final canPay =
        status == 'pending' && _string(booking, 'status') == 'pending';
    final paymentMethod = _optionalString(payment, 'paymentMethod');
    final isSuccess = status == 'success';
    final isFailed = status == 'failed';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                'Invoice Pembayaran',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: CourtSpacing.large),
              _PaymentStatusHeader(
                status: status,
                amount: _int(payment, 'amount'),
              ),
              const SizedBox(height: CourtSpacing.large),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(CourtSpacing.large),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rincian booking',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: CourtSpacing.medium),
                      _InvoiceRow(
                        label: 'Nomor transaksi',
                        value: _string(payment, 'transactionNumber'),
                      ),
                      _InvoiceRow(
                        label: 'Venue',
                        value: _string(venue, 'name'),
                      ),
                      _InvoiceRow(
                        label: 'Court',
                        value: _string(court, 'name'),
                      ),
                      _InvoiceRow(
                        label: 'Tanggal booking',
                        value: _string(booking, 'bookingDate'),
                      ),
                      _InvoiceRow(
                        label: 'Jam booking',
                        value:
                            '${_hour(startHour)} - ${_hour(startHour + duration)}',
                      ),
                      _InvoiceRow(
                        label: 'Durasi',
                        value: '$duration jam',
                      ),
                      if (paymentMethod != null)
                        _InvoiceRow(
                          label: 'Metode pembayaran',
                          value: _paymentMethodLabel(paymentMethod),
                        ),
                      const Divider(height: CourtSpacing.large),
                      _InvoiceRow(
                        label: 'Total pembayaran',
                        value: 'Rp ${formatPrice(_int(payment, 'amount'))}',
                        emphasized: true,
                      ),
                      _InvoiceRow(
                        label: 'Status pembayaran',
                        value: _statusLabel(status),
                        valueColor: isSuccess
                            ? CourtColors.success
                            : isFailed
                            ? CourtColors.error
                            : CourtColors.warning,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: CourtSpacing.medium),
              Container(
                padding: const EdgeInsets.all(CourtSpacing.medium),
                decoration: BoxDecoration(
                  color: CourtColors.surface,
                  border: Border.all(color: CourtColors.border),
                  borderRadius: BorderRadius.circular(CourtRadius.control),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: CourtColors.secondaryText,
                    ),
                    SizedBox(width: CourtSpacing.small),
                    Expanded(
                      child: Text(
                        'Status dan nominal mengikuti data terbaru dari backend.',
                        style: TextStyle(
                          color: CourtColors.secondaryText,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: CourtColors.background,
            border: Border(top: BorderSide(color: CourtColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _isPaying || !canPay ? null : _pay,
                  child: _isPaying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isSuccess ? 'Sudah Dibayar' : 'Bayar Sekarang',
                        ),
                ),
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
    return item is String && item.isNotEmpty ? item : 'Tidak tersedia';
  }

  String? _optionalString(Map<String, dynamic> value, String key) {
    final item = value[key];
    return item is String && item.isNotEmpty ? item : null;
  }

  int _int(Map<String, dynamic> value, String key) {
    final item = value[key];
    return item is num ? item.toInt() : 0;
  }

  String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  String _statusLabel(String status) {
    return switch (status) {
      'success' => 'Berhasil',
      'failed' => 'Gagal',
      _ => 'Menunggu pembayaran',
    };
  }

  String _paymentMethodLabel(String method) {
    return switch (method) {
      'bank_transfer' => 'Transfer bank',
      'cash' => 'Tunai',
      _ => method.replaceAll('_', ' '),
    };
  }
}

class _PaymentStatusHeader extends StatelessWidget {
  const _PaymentStatusHeader({required this.status, required this.amount});

  final String status;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final isSuccess = status == 'success';
    final isFailed = status == 'failed';
    final background = isSuccess
        ? CourtColors.successSurface
        : isFailed
        ? CourtColors.errorSurface
        : CourtColors.warningSurface;
    final foreground = isSuccess
        ? CourtColors.success
        : isFailed
        ? CourtColors.error
        : CourtColors.warning;
    final icon = isSuccess
        ? Icons.check_circle_outline
        : isFailed
        ? Icons.error_outline
        : Icons.schedule_outlined;
    final label = isSuccess
        ? 'Pembayaran berhasil'
        : isFailed
        ? 'Pembayaran gagal'
        : 'Menunggu pembayaran';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(CourtSpacing.large),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(CourtRadius.banner),
      ),
      child: Column(
        children: [
          Icon(icon, size: 34, color: foreground),
          const SizedBox(height: CourtSpacing.small),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: foreground,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rp ${formatPrice(amount)}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: CourtColors.primaryText,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class PaymentSuccessPage extends StatelessWidget {
  const PaymentSuccessPage({
    required this.paymentId,
    required this.payment,
    super.key,
  });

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
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        children: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: CourtColors.successSurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                size: 48,
                color: CourtColors.success,
              ),
            ),
          ),
          const SizedBox(height: CourtSpacing.large),
          Text(
            'Pembayaran Berhasil',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: CourtSpacing.small),
          Text(
            'Booking lapangan kamu sudah tercatat.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: CourtSpacing.large),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(CourtSpacing.large),
              child: Column(
                children: [
                  _InvoiceRow(
                    label: 'Nomor transaksi',
                    value: _string(payment, 'transactionNumber'),
                  ),
                  _InvoiceRow(
                    label: 'Court',
                    value: _string(court, 'name'),
                  ),
                  _InvoiceRow(
                    label: 'Tanggal',
                    value: _string(booking, 'bookingDate'),
                  ),
                  _InvoiceRow(
                    label: 'Jam',
                    value:
                        '${_hour(startHour)} - ${_hour(startHour + duration)}',
                  ),
                  const Divider(height: CourtSpacing.large),
                  _InvoiceRow(
                    label: 'Total',
                    value: 'Rp ${formatPrice(_int(payment, 'amount'))}',
                    emphasized: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: CourtSpacing.medium),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Kembali ke Beranda'),
          ),
          const SizedBox(height: CourtSpacing.small),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BookingHistoryPage(),
              ),
            ),
            child: const Text('Lihat Riwayat Booking'),
          ),
        ],
      ),
    );
  }

  String _string(Map<String, dynamic> value, String key) =>
      value[key] is String ? value[key] as String : 'Tidak tersedia';

  int _int(Map<String, dynamic> value, String key) =>
      value[key] is num ? (value[key] as num).toInt() : 0;

  String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: CourtSpacing.medium),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? CourtColors.primaryText,
                fontSize: emphasized ? 18 : 14,
                height: 1.4,
                fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentLoading extends StatelessWidget {
  const _PaymentLoading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: CourtSpacing.medium),
          Text(label),
        ],
      ),
    );
  }
}

class _PaymentState extends StatelessWidget {
  const _PaymentState({
    required this.icon,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CourtSpacing.large),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: CourtColors.secondaryText),
              const SizedBox(height: CourtSpacing.medium),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: CourtSpacing.medium),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
