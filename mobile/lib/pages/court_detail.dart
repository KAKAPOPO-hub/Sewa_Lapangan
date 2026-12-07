import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';
import '../widget/court_status_badge.dart';
import 'payment.dart';

class CourtDetailPage extends StatefulWidget {
  const CourtDetailPage({required this.courtId, super.key});

  final int courtId;

  @override
  State<CourtDetailPage> createState() => _CourtDetailPageState();
}

class _CourtDetailPageState extends State<CourtDetailPage> {
  static const String _paymentMethod = 'bank_transfer';

  late Future<_CourtDetailData> _courtFuture;
  late Future<bool> _canBookFuture;
  DateTime _bookingDate = DateTime.now();
  int _startHour = 8;
  int _endHour = 9;
  bool _isBooking = false;
  bool _isLoadingSlots = false;
  String? _slotError;
  Set<int> _bookedHours = <int>{};

  @override
  void initState() {
    super.initState();
    _courtFuture = _fetchCourt();
    _canBookFuture = _fetchCanBook();
  }

  Future<bool> _fetchCanBook() async {
    final session = await ApiService.getSession();
    return session?.user['role']?.toString() == 'user';
  }

  Future<_CourtDetailData> _fetchCourt() async {
    final response = await ApiService.getCourt(widget.courtId);
    final data = response['data'];
    if (data is! Map || data['court'] is! Map) {
      throw const FormatException('Data detail Court tidak ditemukan');
    }
    final court = Map<String, dynamic>.from(data['court'] as Map);

    _CourtVenue? venue;
    final venueId = court['venueId'];
    if (venueId is num) {
      try {
        final venueResponse = await ApiService.get(
          '/venues/${venueId.toInt()}',
        );
        final venueData = venueResponse['data'];
        if (venueData is Map && venueData['venue'] is Map) {
          venue = _CourtVenue.fromJson(
            Map<String, dynamic>.from(venueData['venue'] as Map),
          );
        }
      } catch (_) {
        venue = null;
      }
    }

    return _CourtDetailData(court: court, venue: venue);
  }

  void _reloadCourt() {
    setState(() {
      _courtFuture = _fetchCourt();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Court')),
      body: FutureBuilder<_CourtDetailData>(
        future: _courtFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _DetailLoading();
          }
          if (snapshot.hasError) {
            return _DetailState(
              icon: Icons.cloud_off_outlined,
              title: 'Detail Court gagal dimuat',
              message: snapshot.error.toString(),
              onRetry: _reloadCourt,
            );
          }

          final data = snapshot.data!;
          final court = data.court;
          final imageUrl = _optionalString(court, 'imageUrl');
          final description = _optionalString(court, 'description');
          final status = _requiredString(court, 'status');
          final isActive = status == 'active';
          final price = _requiredInt(court, 'pricePerHour');
          final venue = data.venue;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    _CourtImage(
                      imageUrl: imageUrl,
                      courtName: _requiredString(court, 'name'),
                    ),
                    const SizedBox(height: CourtSpacing.large),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: CourtColors.lightGreen,
                            borderRadius: BorderRadius.circular(
                              CourtRadius.small,
                            ),
                          ),
                          child: Text(
                            _formatSport(_requiredString(court, 'sportType')),
                            style: const TextStyle(
                              color: CourtColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        CourtStatusBadge(
                          label: isActive ? 'Aktif' : 'Nonaktif',
                          icon: isActive
                              ? Icons.check_circle_outline
                              : Icons.pause_circle_outline,
                          tone: isActive
                              ? CourtStatusTone.success
                              : CourtStatusTone.warning,
                        ),
                      ],
                    ),
                    const SizedBox(height: CourtSpacing.medium),
                    Text(
                      _requiredString(court, 'name'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (venue != null) ...[
                      const SizedBox(height: CourtSpacing.medium),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: CourtColors.primary,
                          ),
                          const SizedBox(width: CourtSpacing.small),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  venue.name,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  venue.address,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: CourtSpacing.large),
                    Container(
                      padding: const EdgeInsets.all(CourtSpacing.large),
                      decoration: BoxDecoration(
                        color: CourtColors.lightGreen,
                        borderRadius: BorderRadius.circular(CourtRadius.card),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: CourtColors.surface,
                              borderRadius: BorderRadius.circular(
                                CourtRadius.control,
                              ),
                            ),
                            child: const Icon(
                              Icons.payments_outlined,
                              color: CourtColors.primary,
                            ),
                          ),
                          const SizedBox(width: CourtSpacing.medium),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Harga sewa',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 2),
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Rp ${formatPrice(price)}',
                                        style: const TextStyle(
                                          color: CourtColors.primaryText,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const TextSpan(
                                        text: ' / jam',
                                        style: TextStyle(
                                          color: CourtColors.secondaryText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: CourtSpacing.large),
                    Row(
                      children: [
                        Expanded(
                          child: _FactTile(
                            icon: Icons.sports_tennis_outlined,
                            label: 'Jenis',
                            value: _formatSport(
                              _requiredString(court, 'sportType'),
                            ),
                          ),
                        ),
                        const SizedBox(width: CourtSpacing.medium),
                        Expanded(
                          child: _FactTile(
                            icon: Icons.schedule_outlined,
                            label: 'Jam buka',
                            value: venue == null
                                ? 'Ikuti venue'
                                : '${_formatHour(venue.openHour)} - ${_formatHour(venue.closeHour)}',
                          ),
                        ),
                      ],
                    ),
                    if (description != null &&
                        description.trim().isNotEmpty) ...[
                      const SizedBox(height: CourtSpacing.large),
                      Text(
                        'Tentang lapangan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: CourtSpacing.small),
                      Text(description),
                    ],
                    const SizedBox(height: CourtSpacing.large),
                    Container(
                      padding: const EdgeInsets.all(CourtSpacing.medium),
                      decoration: BoxDecoration(
                        color: CourtColors.surface,
                        border: Border.all(color: CourtColors.border),
                        borderRadius: BorderRadius.circular(
                          CourtRadius.control,
                        ),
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
                              'Jadwal yang sedang menunggu pembayaran atau sudah dibayar tidak bisa dipesan lagi.',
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
              FutureBuilder<bool>(
                future: _canBookFuture,
                builder: (context, canBookSnapshot) {
                  if (canBookSnapshot.data != true || !isActive) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    decoration: const BoxDecoration(
                      color: CourtColors.background,
                      border: Border(
                        top: BorderSide(color: CourtColors.border),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: () => _openBookingSheet(data),
                            icon: const Icon(Icons.calendar_month_outlined),
                            label: const Text('Pilih jadwal'),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDateForApi(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _loadBookedSlots() async {
    _slotError = null;
    try {
      final response = await ApiService.getBookedSlots(
        courtId: widget.courtId,
        date: _formatDateForApi(_bookingDate),
      );
      final data = response['data'];
      final slots = data is Map ? data['slots'] : null;
      final bookedHours = <int>{};
      if (slots is List) {
        for (final item in slots) {
          if (item is Map) {
            final start = item['startHour'];
            final end = item['endHour'];
            if (start is num && end is num) {
              for (var hour = start.toInt(); hour < end.toInt(); hour++) {
                bookedHours.add(hour);
              }
            }
          }
        }
      }
      _bookedHours = bookedHours;
    } catch (error) {
      _bookedHours = <int>{};
      _slotError =
          'Jadwal terisi tidak dapat dimuat. ${error.toString().replaceFirst('Exception: ', '')}';
    }
  }

  Future<void> _openBookingSheet(_CourtDetailData data) async {
    if (!mounted) return;
    setState(() {
      _isLoadingSlots = true;
      _slotError = null;
    });
    await _loadBookedSlots();
    _normalizeSelection(data);
    if (!mounted) return;
    setState(() => _isLoadingSlots = false);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final starts = _availableStartHours(data);
            final durations = _availableDurations(data);
            final selectedDuration = _endHour - _startHour;
            final total =
                _requiredInt(data.court, 'pricePerHour') * selectedDuration;
            final bookedRanges = _bookedRangeLabels();

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 10,
                bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: CourtColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: CourtSpacing.medium),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pilih jadwal',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _requiredString(data.court, 'name'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup jadwal',
                          onPressed: _isBooking
                              ? null
                              : () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: CourtSpacing.medium),
                    InkWell(
                      onTap: _isBooking
                          ? null
                          : () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _bookingDate,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                                helpText: 'Pilih tanggal bermain',
                                cancelText: 'Batal',
                                confirmText: 'Pilih',
                              );
                              if (picked == null) return;
                              setSheetState(() {
                                _bookingDate = picked;
                                _bookedHours = <int>{};
                                _slotError = null;
                                _isLoadingSlots = true;
                              });
                              await _loadBookedSlots();
                              if (!mounted) return;
                              setSheetState(() {
                                _normalizeSelection(data);
                                _isLoadingSlots = false;
                              });
                            },
                      borderRadius: BorderRadius.circular(CourtRadius.control),
                      child: Container(
                        padding: const EdgeInsets.all(CourtSpacing.medium),
                        decoration: BoxDecoration(
                          border: Border.all(color: CourtColors.border),
                          borderRadius: BorderRadius.circular(
                            CourtRadius.control,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              color: CourtColors.primary,
                            ),
                            const SizedBox(width: CourtSpacing.medium),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tanggal bermain',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatBookingDate(_bookingDate),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.edit_calendar_outlined,
                              color: CourtColors.secondaryText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: CourtSpacing.large),
                    if (_isLoadingSlots)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: CourtSpacing.large,
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: CourtSpacing.small),
                              Text('Memuat jam yang tersedia...'),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      if (_slotError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(CourtSpacing.medium),
                          decoration: BoxDecoration(
                            color: CourtColors.warningSurface,
                            borderRadius: BorderRadius.circular(
                              CourtRadius.control,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _slotError!,
                                style: const TextStyle(
                                  color: CourtColors.warning,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: CourtSpacing.small),
                              OutlinedButton(
                                onPressed: () async {
                                  setSheetState(() {
                                    _isLoadingSlots = true;
                                    _slotError = null;
                                  });
                                  await _loadBookedSlots();
                                  if (!mounted) return;
                                  setSheetState(() {
                                    _normalizeSelection(data);
                                    _isLoadingSlots = false;
                                  });
                                },
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: CourtSpacing.medium),
                      ],
                      Text(
                        'Jam mulai',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: CourtSpacing.small),
                      if (starts.isEmpty)
                        const Text(
                          'Tidak ada jam tersedia pada tanggal ini. Pilih tanggal lain.',
                          style: TextStyle(color: CourtColors.warning),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final hour in starts)
                              ChoiceChip(
                                label: Text(_formatHour(hour)),
                                selected: _startHour == hour,
                                onSelected: _isBooking
                                    ? null
                                    : (_) {
                                        setSheetState(() {
                                          _startHour = hour;
                                          final options = _availableDurations(
                                            data,
                                          );
                                          _endHour =
                                              hour +
                                              (options.isEmpty
                                                  ? 1
                                                  : options.first);
                                        });
                                      },
                              ),
                          ],
                        ),
                      const SizedBox(height: CourtSpacing.large),
                      Text(
                        'Durasi',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: CourtSpacing.small),
                      if (durations.isEmpty)
                        const Text(
                          'Pilih jam mulai lain untuk melihat durasi yang tersedia.',
                          style: TextStyle(color: CourtColors.warning),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final duration in durations)
                              ChoiceChip(
                                label: Text('$duration jam'),
                                selected: selectedDuration == duration,
                                onSelected: _isBooking
                                    ? null
                                    : (_) {
                                        setSheetState(() {
                                          _endHour = _startHour + duration;
                                        });
                                      },
                              ),
                          ],
                        ),
                      if (bookedRanges.isNotEmpty) ...[
                        const SizedBox(height: CourtSpacing.large),
                        Text(
                          'Sudah dibooking',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: CourtSpacing.small),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final label in bookedRanges)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: CourtColors.errorSurface,
                                  borderRadius: BorderRadius.circular(
                                    CourtRadius.small,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.block,
                                      size: 15,
                                      color: CourtColors.error,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      label,
                                      style: const TextStyle(
                                        color: CourtColors.error,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: CourtSpacing.large),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(CourtSpacing.medium),
                        decoration: BoxDecoration(
                          color: CourtColors.lightGreen,
                          borderRadius: BorderRadius.circular(
                            CourtRadius.control,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_formatHour(_startHour)} - ${_formatHour(_endHour)}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Total dihitung oleh backend saat booking dibuat.',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: CourtSpacing.medium),
                            Text(
                              'Rp ${formatPrice(total)}',
                              style: const TextStyle(
                                color: CourtColors.primary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: CourtSpacing.large),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed:
                            _isBooking ||
                                _isLoadingSlots ||
                                starts.isEmpty ||
                                durations.isEmpty
                            ? null
                            : () => _submitBooking(sheetContext, setSheetState),
                        child: _isBooking
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Lanjut ke pembayaran'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<int> _availableStartHours(_CourtDetailData data) {
    final open = data.venue?.openHour ?? 6;
    final close = data.venue?.closeHour ?? 23;
    final first = open.clamp(0, 23).toInt();
    final last = close.clamp(1, 24).toInt();
    return [
      for (var hour = first; hour < last; hour++)
        if (!_bookedHours.contains(hour)) hour,
    ];
  }

  List<int> _availableDurations(_CourtDetailData data) {
    if (_bookedHours.contains(_startHour)) return const <int>[];
    final close = data.venue?.closeHour ?? 23;
    final maxDuration = (close - _startHour).clamp(1, 4);
    return [
      for (var duration = 1; duration <= maxDuration; duration++)
        if (!_isRangeBooked(_startHour, _startHour + duration)) duration,
    ];
  }

  void _normalizeSelection(_CourtDetailData data) {
    final starts = _availableStartHours(data);
    if (starts.isEmpty) return;
    if (!starts.contains(_startHour)) {
      _startHour = starts.first;
    }
    final durations = _availableDurations(data);
    if (durations.isEmpty) return;
    final currentDuration = _endHour - _startHour;
    if (!durations.contains(currentDuration)) {
      _endHour = _startHour + durations.first;
    }
  }

  Future<void> _submitBooking(
    BuildContext sheetContext,
    StateSetter setSheetState,
  ) async {
    if (_isRangeBooked(_startHour, _endHour)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rentang waktu sudah dibooking. Pilih waktu lain.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isBooking = true);
    setSheetState(() {});
    final navigator = Navigator.of(context);
    try {
      final date = _formatDateForApi(_bookingDate);
      final availability = await ApiService.checkCourtAvailability(
        courtId: widget.courtId,
        date: date,
        startHour: _startHour,
        endHour: _endHour,
      );
      final availabilityData = availability['data'];
      if (availabilityData is! Map || availabilityData['available'] != true) {
        final reason = availabilityData is Map
            ? availabilityData['reason']?.toString()
            : null;
        throw Exception(
          reason == 'booking_conflict'
              ? 'Waktu tersebut sudah dibooking'
              : 'Waktu tersebut tidak tersedia',
        );
      }

      final bookingResponse = await ApiService.createBooking(
        courtId: widget.courtId,
        bookingDate: date,
        startHour: _startHour,
        durationHours: _endHour - _startHour,
        paymentMethod: _paymentMethod,
      );
      final responseData = bookingResponse['data'];
      if (responseData is! Map || responseData['payment'] is! Map) {
        throw const FormatException('Respons booking tidak valid');
      }
      final payment = Map<String, dynamic>.from(responseData['payment'] as Map);
      final paymentId = payment['id'];
      if (paymentId is! int) {
        throw const FormatException('ID Payment tidak valid');
      }
      if (!context.mounted) return;
      Navigator.of(sheetContext).pop();
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentPage(paymentId: paymentId),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBooking = false);
      }
    }
  }

  String _formatHour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  bool _isRangeBooked(int startHour, int endHour) {
    for (var hour = startHour; hour < endHour; hour++) {
      if (_bookedHours.contains(hour)) return true;
    }
    return false;
  }

  List<String> _bookedRangeLabels() {
    if (_bookedHours.isEmpty) return const <String>[];

    final hours = _bookedHours.toList()..sort();
    final ranges = <String>[];
    var rangeStart = hours.first;
    var previous = hours.first;

    for (var index = 1; index < hours.length; index++) {
      final hour = hours[index];
      if (hour != previous + 1) {
        ranges.add('${_formatHour(rangeStart)} - ${_formatHour(previous + 1)}');
        rangeStart = hour;
      }
      previous = hour;
    }
    ranges.add('${_formatHour(rangeStart)} - ${_formatHour(previous + 1)}');
    return ranges;
  }

  String _formatBookingDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('Field Court "$key" tidak valid');
  }

  int _requiredInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw FormatException('Field Court "$key" tidak valid');
  }

  String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Field Court "$key" tidak valid');
  }
}

class _CourtDetailData {
  const _CourtDetailData({required this.court, required this.venue});

  final Map<String, dynamic> court;
  final _CourtVenue? venue;
}

class _CourtVenue {
  const _CourtVenue({
    required this.name,
    required this.address,
    required this.openHour,
    required this.closeHour,
  });

  final String name;
  final String address;
  final int openHour;
  final int closeHour;

  factory _CourtVenue.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final address = json['address'];
    final openHour = json['openHour'];
    final closeHour = json['closeHour'];
    if (name is! String ||
        address is! String ||
        openHour is! num ||
        closeHour is! num) {
      throw const FormatException('Data venue tidak valid');
    }
    return _CourtVenue(
      name: name,
      address: address,
      openHour: openHour.toInt(),
      closeHour: closeHour.toInt(),
    );
  }
}

class _CourtImage extends StatelessWidget {
  const _CourtImage({required this.imageUrl, required this.courtName});

  final String? imageUrl;
  final String courtName;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(CourtRadius.banner),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: url == null || url.isEmpty
            ? _placeholder()
            : Image.network(
                url,
                fit: BoxFit.cover,
                semanticLabel: 'Foto $courtName',
                errorBuilder: (_, _, _) => _placeholder(),
              ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: CourtColors.surfaceMuted,
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sports_tennis, size: 44, color: CourtColors.primary),
          SizedBox(height: CourtSpacing.small),
          Text(
            'Foto lapangan belum tersedia',
            style: TextStyle(
              color: CourtColors.secondaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(CourtSpacing.medium),
      decoration: BoxDecoration(
        color: CourtColors.surface,
        border: Border.all(color: CourtColors.border),
        borderRadius: BorderRadius.circular(CourtRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: CourtColors.primary),
          const SizedBox(height: CourtSpacing.small),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _DetailLoading extends StatelessWidget {
  const _DetailLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: CourtSpacing.medium),
          Text('Memuat detail lapangan...'),
        ],
      ),
    );
  }
}

class _DetailState extends StatelessWidget {
  const _DetailState({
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
              const SizedBox(height: CourtSpacing.medium),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Muat ulang'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatSport(String value) {
  final words = value.replaceAll('_', ' ').split(' ');
  return words
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}
