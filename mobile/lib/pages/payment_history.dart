import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';
import '../widget/court_status_badge.dart';
import 'payment.dart';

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
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _paymentsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: CourtSpacing.medium),
                Text('Memuat riwayat booking...'),
              ],
            ),
          );
        }
        if (snapshot.hasError) {
          return _HistoryState(
            icon: Icons.cloud_off_outlined,
            title: 'Riwayat booking gagal dimuat',
            message: snapshot.error.toString(),
            actionLabel: 'Coba lagi',
            onAction: _reload,
          );
        }

        final payments = snapshot.data!;
        if (payments.isEmpty) {
          return const _HistoryState(
            icon: Icons.event_note_outlined,
            title: 'Belum ada booking',
            message:
                'Booking yang kamu buat akan muncul di sini. Buka tab Home untuk mencari lapangan.',
            actionLabel: null,
            onAction: null,
          );
        }

        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
                itemCount: payments.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(
                        bottom: CourtSpacing.medium,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Riwayat booking',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${payments.length} transaksi tercatat',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }
                  final payment = payments[index - 1];
                  return _PaymentCard(
                    payment: payment,
                    onTap: () => _openInvoice(payment),
                  );
                },
              ),
            ),
          ),
        );
      },
      ),
    );
  }

  static int _intValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment, required this.onTap});

  final Map<String, dynamic> payment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final booking = _mapValue(payment, 'booking');
    final venue = _mapValue(payment, 'venue');
    final court = _mapValue(payment, 'court');
    final paymentId = _intValue(payment, 'id');
    final status = _status(payment, booking);
    final startHour = _intValue(booking, 'startHour');
    final duration = _intValue(booking, 'durationHours');
    final hasTime = startHour > 0 && duration > 0;

    return Semantics(
      button: paymentId > 0,
      label:
          '${_stringValue(court, 'name')}, '
          '${status.label}, '
          'Rp ${formatPrice(_intValue(payment, 'amount'))}',
      child: Card(
        child: InkWell(
          onTap: paymentId > 0 ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(CourtSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: CourtColors.lightGreen,
                        borderRadius: BorderRadius.circular(
                          CourtRadius.control,
                        ),
                      ),
                      child: const Icon(
                        Icons.receipt_long_outlined,
                        color: CourtColors.primary,
                      ),
                    ),
                    const SizedBox(width: CourtSpacing.medium),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _stringValue(court, 'name'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _stringValue(venue, 'name'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: CourtSpacing.small),
                    CourtStatusBadge(
                      label: status.label,
                      icon: status.icon,
                      tone: status.tone,
                    ),
                  ],
                ),
                const SizedBox(height: CourtSpacing.medium),
                const Divider(),
                const SizedBox(height: CourtSpacing.medium),
                Row(
                  children: [
                    Expanded(
                      child: _MetaItem(
                        icon: Icons.calendar_today_outlined,
                        text: _formatDate(_stringValue(booking, 'bookingDate')),
                      ),
                    ),
                    if (hasTime)
                      Expanded(
                        child: _MetaItem(
                          icon: Icons.schedule_outlined,
                          text:
                              '${_hour(startHour)} - ${_hour(startHour + duration)}',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: CourtSpacing.medium),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _stringValue(payment, 'transactionNumber'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: CourtSpacing.medium),
                    Text(
                      'Rp ${formatPrice(_intValue(payment, 'amount'))}',
                      style: const TextStyle(
                        color: CourtColors.primaryText,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Map<String, dynamic> _mapValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    return value is Map ? Map<String, dynamic>.from(value) : {};
  }

  static String _stringValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    return value is String && value.isNotEmpty ? value : 'Tidak tersedia';
  }

  static int _intValue(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }

  static ({String label, IconData icon, CourtStatusTone tone}) _status(
    Map<String, dynamic> payment,
    Map<String, dynamic> booking,
  ) {
    if (booking['status'] == 'cancelled') {
      return (
        label: 'Dibatalkan',
        icon: Icons.cancel_outlined,
        tone: CourtStatusTone.error,
      );
    }
    return switch (payment['status']) {
      'success' => (
        label: 'Lunas',
        icon: Icons.check_circle_outline,
        tone: CourtStatusTone.success,
      ),
      'failed' => (
        label: 'Gagal',
        icon: Icons.error_outline,
        tone: CourtStatusTone.error,
      ),
      _ => (
        label: 'Menunggu pembayaran',
        icon: Icons.schedule_outlined,
        tone: CourtStatusTone.warning,
      ),
    };
  }

  static String _formatDate(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return value;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return value;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    if (month < 1 || month > 12) return value;
    return '$day ${months[month - 1]} $year';
  }

  static String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: CourtColors.secondaryText),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _HistoryState extends StatelessWidget {
  const _HistoryState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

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
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: CourtColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(CourtRadius.card),
                ),
                child: Icon(icon, size: 30, color: CourtColors.secondaryText),
              ),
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
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: CourtSpacing.medium),
                OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
