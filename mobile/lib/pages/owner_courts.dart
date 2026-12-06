import 'package:flutter/material.dart';

import 'create_court.dart';
import 'court_detail.dart';
import 'edit_court.dart';
import '../services/api.dart';
import '../utils/price_format.dart';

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
    setState(() {
      _courtsFuture = _fetchCourts();
    });
  }

  Future<void> _createCourt() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateCourtPage(
          venueId: widget.venueId,
          venueName: widget.venueName,
        ),
      ),
    );
    if (!mounted || created != true) return;

    _reloadCourts();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Court berhasil dibuat.')));
  }

  Future<void> _editCourt(_Court court) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EditCourtPage(
          courtId: court.id,
          name: court.name,
          sportType: court.sportType,
          description: court.description,
          pricePerHour: court.pricePerHour,
          status: court.status,
        ),
      ),
    );
    if (!mounted || updated != true) return;

    _reloadCourts();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Court berhasil diperbarui.')));
  }

  Future<void> _deleteCourt(_Court court) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Court?'),
        content: Text(
          'Data ${court.name} dan jadwalnya akan dihapus permanen. Riwayat booking tetap disimpan tanpa tautan ke Court ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus Court'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    try {
      final response = await ApiService.deleteCourt(court.id);
      if (!mounted) return;
      _reloadCourts();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] is String
                ? response['message'] as String
                : 'Court berhasil dihapus.',
          ),
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menghapus Court: ${error.toString().replaceFirst(RegExp(r'^(Exception|FormatException): '), '')}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Court'),
        actions: [
          IconButton(
            tooltip: 'Tambah Court',
            onPressed: _createCourt,
            icon: const Icon(Icons.add),
          ),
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
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => CourtDetailPage(courtId: court.id),
                        ),
                      ),
                      leading:
                          court.imageUrl == null ||
                              court.imageUrl!.trim().isEmpty
                          ? _courtImagePlaceholder()
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                court.imageUrl!.trim(),
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _courtImagePlaceholder(),
                              ),
                            ),
                      title: Text(court.name),
                      subtitle: Text(
                        '${court.sportType} · Rp ${formatPrice(court.pricePerHour)}/jam',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Chip(
                            label: Text(
                              court.status == 'active' ? 'Aktif' : 'Nonaktif',
                            ),
                          ),
                          PopupMenuButton<_CourtAction>(
                            tooltip: 'Aksi ${court.name}',
                            onSelected: (action) {
                              switch (action) {
                                case _CourtAction.edit:
                                  _editCourt(court);
                                case _CourtAction.delete:
                                  _deleteCourt(court);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: _CourtAction.edit,
                                child: Text('Edit Court'),
                              ),
                              PopupMenuItem(
                                value: _CourtAction.delete,
                                child: Text('Hapus Court'),
                              ),
                            ],
                          ),
                        ],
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

  Widget _courtImagePlaceholder() => const CircleAvatar(
    backgroundColor: Color(0xFFE5F2EB),
    child: Icon(Icons.sports_tennis, color: Color(0xFF176B4D)),
  );
}

class _Court {
  const _Court({
    required this.id,
    required this.name,
    required this.sportType,
    required this.description,
    required this.pricePerHour,
    required this.status,
    required this.imageUrl,
  });

  final int id;
  final String name;
  final String sportType;
  final String? description;
  final int pricePerHour;
  final String status;
  final String? imageUrl;

  factory _Court.fromJson(Map<String, dynamic> json) => _Court(
    id: _requiredInt(json, 'id'),
    name: _requiredString(json, 'name'),
    sportType: _requiredString(json, 'sportType'),
    description: _optionalString(json, 'description'),
    pricePerHour: _requiredInt(json, 'pricePerHour'),
    status: _requiredString(json, 'status'),
    imageUrl: _optionalString(json, 'imageUrl'),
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

  static String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Field Court "$key" tidak valid');
  }
}

enum _CourtAction { edit, delete }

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
