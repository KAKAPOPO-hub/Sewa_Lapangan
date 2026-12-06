import 'package:flutter/material.dart';
import 'package:mobile/services/api.dart';
import 'package:mobile/pages/payment.dart';
import 'package:mobile/utils/price_format.dart';

class CourtDetailPage extends StatefulWidget {
  const CourtDetailPage({required this.courtId, super.key});

  final int courtId;

  @override
  State<CourtDetailPage> createState() => _CourtDetailPageState();
}

class _CourtDetailPageState extends State<CourtDetailPage> {
  late Future<Map<String, dynamic>> _courtFuture;
  late Future<bool> _canBookFuture;
  DateTime _bookingDate = DateTime.now();
  int _startHour = 8;
  int _endHour = 9;
  bool _isBooking = false;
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

  Future<Map<String, dynamic>> _fetchCourt() async {
    final response = await ApiService.getCourt(widget.courtId);
    final data = response['data'];
    if (data is! Map || data['court'] is! Map) {
      throw const FormatException('Data detail Court tidak ditemukan');
    }
    return Map<String, dynamic>.from(data['court'] as Map);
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
      body: FutureBuilder<Map<String, dynamic>>(
        future: _courtFuture,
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
                    Text(
                      'Detail Court gagal dimuat: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _reloadCourt,
                      child: const Text('Muat ulang'),
                    ),
                  ],
                ),
              ),
            );
          }

          final court = snapshot.data!;
          final imageUrl = _optionalString(court, 'imageUrl');
          final description = _optionalString(court, 'description');
          final status = _requiredString(court, 'status');
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: imageUrl == null || imageUrl.trim().isEmpty
                          ? _imagePlaceholder()
                          : Image.network(
                              imageUrl.trim(),
                              height: 220,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _imagePlaceholder(),
                            ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _requiredString(court, 'name'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Jenis olahraga: ${_requiredString(court, 'sportType')}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Harga per jam: Rp ${formatPrice(_requiredInt(court, 'pricePerHour'))}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Status: ${status == 'active' ? 'Aktif' : 'Nonaktif'}',
                    ),
                    if (description != null &&
                        description.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Deskripsi',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(description),
                    ],
                  ],
                ),
              ),
              FutureBuilder<bool>(
                future: _canBookFuture,
                builder: (context, canBookSnapshot) {
                  if (canBookSnapshot.data != true || status != 'active') {
                    return const SizedBox.shrink();
                  }
                  return SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _openBookingSheet,
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('Booking Sekarang'),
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

  Future<void> _refreshBookedSlots() async {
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
      if (mounted) {
        setState(() => _bookedHours = bookedHours);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _bookedHours = <int>{});
      }
    }
  }

  Future<void> _openBookingSheet() async {
    if (!mounted) return;
    await _refreshBookedSlots();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Booking Lapangan',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _isBooking
                          ? null
                          : () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _bookingDate,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );
                              if (picked != null) {
                                setSheetState(() => _bookingDate = picked);
                                await _refreshBookedSlots();
                                if (!mounted) return;
                                setSheetState(() {});
                              }
                            },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(_formatBookingDate(_bookingDate)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Waktu bermain',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _startHour,
                            decoration: const InputDecoration(
                              labelText: 'Jam mulai',
                              border: OutlineInputBorder(),
                            ),
                            items: List.generate(
                              23,
                              (hour) => DropdownMenuItem(
                                value: hour,
                                enabled: !_bookedHours.contains(hour),
                                child: Text(
                                  '${hour.toString().padLeft(2, '0')}:00',
                                ),
                              ),
                            ),
                            onChanged: _isBooking
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setSheetState(() {
                                        _startHour = value;
                                        if (_endHour <= _startHour) {
                                          _endHour = _startHour + 1;
                                        }
                                      });
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _endHour,
                            decoration: const InputDecoration(
                              labelText: 'Jam selesai',
                              border: OutlineInputBorder(),
                            ),
                            items: List.generate(24, (index) => index + 1)
                                .where(
                                  (hour) =>
                                      hour > _startHour &&
                                      !_isRangeBooked(_startHour, hour),
                                )
                                .map(
                                  (hour) => DropdownMenuItem(
                                    value: hour,
                                    child: Text(
                                      '${hour.toString().padLeft(2, '0')}:00',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _isBooking
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setSheetState(() => _endHour = value);
                                    }
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F5F4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Pilihan: ${_formatHour(_startHour)} - ${_formatHour(_endHour)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _bookedRangeLabels().map((label) {
                        return Chip(
                          avatar: const Icon(
                            Icons.block,
                            size: 16,
                            color: Color(0xFFB42318),
                          ),
                          label: Text('$label sudah dibooking'),
                          backgroundColor: const Color(0xFFFEE4E2),
                          labelStyle: const TextStyle(
                            color: Color(0xFFB42318),
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _isBooking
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
                            : const Text('Konfirmasi Booking'),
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
      );
      final responseData = bookingResponse['data'];
      if (responseData is! Map || responseData['booking'] is! Map) {
        throw const FormatException('Respons booking tidak valid');
      }
      final booking = Map<String, dynamic>.from(responseData['booking'] as Map);
      final court = await _courtFuture;
      final courtName = _requiredString(court, 'name');
      final pricePerHour = _requiredInt(court, 'pricePerHour');
      if (!context.mounted) return;
      Navigator.of(sheetContext).pop();
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentPage(
            booking: booking,
            courtName: courtName,
            pricePerHour: pricePerHour,
          ),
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
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _imagePlaceholder() => Container(
    height: 220,
    color: Colors.grey.shade200,
    child: const Center(child: Icon(Icons.sports_tennis, size: 52)),
  );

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
