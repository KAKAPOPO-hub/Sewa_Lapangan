import 'package:flutter/material.dart';

import '../services/api.dart';

class OwnerCourtsPage extends StatefulWidget {
  const OwnerCourtsPage({
    required this.venueId,
    required this.venueName,
    super.key,
  });

  final int venueId;
  final String venueName;

  @override
  State<OwnerCourtsPage> createState() => _OwnerCourtsPageState();
}

class _OwnerCourtsPageState extends State<OwnerCourtsPage> {
  late Future<List<_Court>> _courtsFuture;

  @override
  void initState() {
    super.initState();
    _courtsFuture = _fetchCourts();
  }

  Future<List<_Court>> _fetchCourts() async {
    final response = await ApiService.get('/venues/${widget.venueId}/courts');
    if (response is! Map<String, dynamic> || response['success'] != true) {
      throw const FormatException('Format response daftar Court tidak valid');
    }

    final data = response['data'];
    if (data is! Map || data['courts'] is! List) {
      throw const FormatException('Data daftar Court tidak ditemukan');
    }

    return (data['courts'] as List).map((item) {
      if (item is! Map) {
        throw const FormatException('Data Court tidak valid');
      }
      return _Court.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  void _reloadCourts() {
    setState(() => _courtsFuture = _fetchCourts());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Court'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang Court',
            onPressed: _reloadCourts,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<_Court>>(
        future: _courtsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _CourtStateMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Court gagal dimuat',
              message: snapshot.error.toString(),
              actionLabel: 'Muat ulang',
              onAction: _reloadCourts,
            );
          }

          final courts = snapshot.data!;
          if (courts.isEmpty) {
            return _CourtStateMessage(
              icon: Icons.sports_tennis_outlined,
              title: 'Belum ada Court',
              message: 'Court untuk ${widget.venueName} akan tampil di sini.',
              actionLabel: 'Muat ulang',
              onAction: _reloadCourts,
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _reloadCourts(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  widget.venueName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                for (final court in courts)
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE5F2EB),
                        child: Icon(
                          Icons.sports_tennis,
                          color: Color(0xFF176B4D),
                        ),
                      ),
                      title: Text(court.name),
                      subtitle: Text(
                        '${court.sportType} · Rp ${court.pricePerHour}/jam',
                      ),
                      trailing: Chip(
                        label: Text(
                          court.status == 'active' ? 'Aktif' : 'Nonaktif',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Court {
  const _Court({
    required this.name,
    required this.sportType,
    required this.pricePerHour,
    required this.status,
  });

  final String name;
  final String sportType;
  final int pricePerHour;
  final String status;

  factory _Court.fromJson(Map<String, dynamic> json) => _Court(
    name: _requiredString(json, 'name'),
    sportType: _requiredString(json, 'sportType'),
    pricePerHour: _requiredInt(json, 'pricePerHour'),
    status: _requiredString(json, 'status'),
  );

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('Field Court "$key" tidak valid');
  }

  static int _requiredInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw FormatException('Field Court "$key" tidak valid');
  }
}

class _CourtStateMessage extends StatelessWidget {
  const _CourtStateMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: const Color(0xFF68736C)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
