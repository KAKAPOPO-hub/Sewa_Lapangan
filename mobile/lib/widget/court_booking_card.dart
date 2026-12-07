import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/price_format.dart';
import 'court_status_badge.dart';

typedef BookingStatusStyle = ({
  String label,
  IconData icon,
  CourtStatusTone tone,
});

BookingStatusStyle bookingStatusStyle(String status) {
  return switch (status) {
    'paid' => (
      label: 'Terbayar',
      icon: Icons.check_circle_outline,
      tone: CourtStatusTone.success,
    ),
    'cancelled' => (
      label: 'Dibatalkan',
      icon: Icons.cancel_outlined,
      tone: CourtStatusTone.error,
    ),
    _ => (
      label: 'Menunggu pembayaran',
      icon: Icons.schedule_outlined,
      tone: CourtStatusTone.warning,
    ),
  };
}

String bookingCourtName(Map<String, dynamic> booking) {
  final court = _map(booking['court']);
  final name = _text(court['name']);
  return name.isEmpty ? 'Court tidak tersedia' : name;
}

String bookingVenueName(Map<String, dynamic> booking) {
  final venue = _map(booking['venue']);
  final name = _text(venue['name']);
  return name.isEmpty ? 'Venue tidak tersedia' : name;
}

String bookingUserName(Map<String, dynamic> booking) {
  final user = _map(booking['user']);
  final name = _text(user['username']);
  return name.isEmpty ? 'Pengguna' : name;
}

class CourtBookingCard extends StatelessWidget {
  const CourtBookingCard({
    required this.booking,
    this.showCustomer = false,
    super.key,
  });

  final Map<String, dynamic> booking;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) {
    final status = bookingStatusStyle(_text(booking['status']));
    final startHour = _int(booking['startHour']);
    final duration = _int(booking['durationHours']);
    final totalPrice = _int(booking['totalPrice']);

    return Card(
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
                    borderRadius: BorderRadius.circular(CourtRadius.control),
                  ),
                  child: const Icon(
                    Icons.sports_tennis_outlined,
                    color: CourtColors.primary,
                  ),
                ),
                const SizedBox(width: CourtSpacing.medium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bookingCourtName(booking),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bookingVenueName(booking),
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
            if (showCustomer) ...[
              const SizedBox(height: CourtSpacing.small),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 16,
                    color: CourtColors.secondaryText,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Dipesan oleh ${bookingUserName(booking)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: CourtSpacing.medium),
            const Divider(),
            const SizedBox(height: CourtSpacing.medium),
            Row(
              children: [
                Expanded(
                  child: _Meta(
                    icon: Icons.calendar_today_outlined,
                    text: _formatBookingDate(_text(booking['bookingDate'])),
                  ),
                ),
                Expanded(
                  child: _Meta(
                    icon: Icons.schedule_outlined,
                    text:
                        '${_hour(startHour)} - ${_hour(startHour + duration)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: CourtSpacing.small),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$duration jam',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Text(
                  'Rp ${formatPrice(totalPrice)}',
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
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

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

Map<String, dynamic> _map(dynamic value) {
  return value is Map ? Map<String, dynamic>.from(value) : {};
}

String _text(dynamic value) => value is String ? value : '';

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

String _formatBookingDate(String value) {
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
