import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widget/court_booking_card.dart';

class BookingsView extends StatefulWidget {
  const BookingsView({
    required this.loadBookings,
    required this.title,
    required this.subtitle,
    required this.emptyTitle,
    required this.emptyMessage,
    this.showCustomer = false,
    this.embedded = false,
    super.key,
  });

  final Future<List<Map<String, dynamic>>> Function() loadBookings;
  final String title;
  final String subtitle;
  final String emptyTitle;
  final String emptyMessage;
  final bool showCustomer;
  final bool embedded;

  @override
  State<BookingsView> createState() => _BookingsViewState();
}

class _BookingsViewState extends State<BookingsView> {
  late Future<List<Map<String, dynamic>>> _future;
  String _status = 'all';

  @override
  void initState() {
    super.initState();
    _future = widget.loadBookings();
  }

  void _reload() {
    setState(() {
      _future = widget.loadBookings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        final bookings = snapshot.data ?? const <Map<String, dynamic>>[];
        final filtered = _status == 'all'
            ? bookings
            : bookings
                  .where((booking) => booking['status'] == _status)
                  .toList();

        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _future;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              CourtSpacing.large,
              CourtSpacing.large,
              CourtSpacing.large,
              CourtSpacing.extraLarge,
            ),
            children: [
              Text(
                widget.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: CourtSpacing.small),
              Text(
                widget.subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: CourtColors.secondaryText,
                ),
              ),
              const SizedBox(height: CourtSpacing.large),
              if (snapshot.connectionState == ConnectionState.waiting)
                const _LoadingBookings()
              else if (snapshot.hasError)
                _BookingState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Booking belum bisa dimuat',
                  message: _errorMessage(snapshot.error),
                  actionLabel: 'Coba lagi',
                  onAction: _reload,
                )
              else ...[
                _StatusFilter(
                  selected: _status,
                  onSelected: (status) {
                    setState(() {
                      _status = status;
                    });
                  },
                ),
                const SizedBox(height: CourtSpacing.large),
                if (bookings.isEmpty)
                  _BookingState(
                    icon: Icons.event_note_outlined,
                    title: widget.emptyTitle,
                    message: widget.emptyMessage,
                  )
                else if (filtered.isEmpty)
                  _BookingState(
                    icon: Icons.filter_alt_off_outlined,
                    title: 'Tidak ada booking di status ini',
                    message: _status == 'pending'
                        ? 'Semua booking sudah dibayar atau dibatalkan.'
                        : 'Coba pilih status lain untuk melihat booking.',
                    actionLabel: 'Tampilkan semua',
                    onAction: () {
                      setState(() {
                        _status = 'all';
                      });
                    },
                  )
                else
                  ...filtered.map(
                    (booking) => CourtBookingCard(
                      booking: booking,
                      showCustomer: widget.showCustomer,
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(appBar: AppBar(), body: content);
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const options = [
      ('all', 'Semua'),
      ('pending', 'Menunggu'),
      ('paid', 'Terbayar'),
      ('cancelled', 'Dibatalkan'),
    ];

    return Wrap(
      spacing: CourtSpacing.small,
      runSpacing: CourtSpacing.small,
      children: options.map((option) {
        final isSelected = selected == option.$1;
        return ChoiceChip(
          label: Text(option.$2),
          selected: isSelected,
          onSelected: (_) => onSelected(option.$1),
          showCheckmark: false,
          selectedColor: CourtColors.lightGreen,
          side: BorderSide(
            color: isSelected ? CourtColors.primary : CourtColors.border,
          ),
          labelStyle: TextStyle(
            color: isSelected
                ? CourtColors.primaryDark
                : CourtColors.secondaryText,
            fontWeight: FontWeight.w700,
          ),
        );
      }).toList(),
    );
  }
}

class _LoadingBookings extends StatelessWidget {
  const _LoadingBookings();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: CourtSpacing.extraLarge),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _BookingState extends StatelessWidget {
  const _BookingState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CourtSpacing.large),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: CourtColors.lightGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: CourtColors.primary),
            ),
            const SizedBox(height: CourtSpacing.medium),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: CourtSpacing.small),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: CourtSpacing.medium),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

String _errorMessage(Object? error) {
  final message = error?.toString().replaceFirst('Exception: ', '');
  if (message == null || message.isEmpty) {
    return 'Periksa koneksi lalu coba lagi.';
  }
  return message;
}
