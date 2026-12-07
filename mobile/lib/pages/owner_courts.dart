import 'package:flutter/material.dart';

import 'create_court.dart';
import 'court_detail.dart';
import 'edit_court.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';

class OwnerCourtsPage extends StatefulWidget {
  const OwnerCourtsPage({
    required this.venueId,
    required this.venueName,
    this.embedded = false,
    super.key,
  });

  final int venueId;
  final String venueName;
  final bool embedded;

  @override
  State<OwnerCourtsPage> createState() => _OwnerCourtsPageState();
}

class _OwnerCourtsPageState extends State<OwnerCourtsPage> {
  late Future<List<_Court>> _courtsFuture;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _courtsFuture = _fetchCourts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    final body = FutureBuilder<List<_Court>>(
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

        final allCourts = snapshot.data!;
        final query = _query.trim().toLowerCase();
        final courts = allCourts.where((court) {
          return query.isEmpty ||
              court.name.toLowerCase().contains(query) ||
              court.sportType.toLowerCase().contains(query);
        }).toList();

        return RefreshIndicator(
          onRefresh: () async {
            _reloadCourts();
            await _courtsFuture;
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 950),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(CourtSpacing.large),
                children: [
                  Text(
                    widget.venueName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: CourtSpacing.small),
                  Text(
                    'Kelola informasi dan ketersediaan lapangan.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: CourtSpacing.large),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      hintText: 'Cari Court...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: CourtSpacing.medium),
                  FilledButton.icon(
                    onPressed: _createCourt,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Court'),
                  ),
                  const SizedBox(height: CourtSpacing.large),
                  if (allCourts.isEmpty)
                    _CourtStateMessage(
                      icon: Icons.sports_tennis_outlined,
                      title: 'Belum ada Court',
                      message:
                          'Tambahkan lapangan pertama untuk ${widget.venueName}.',
                      actionLabel: 'Tambah Court',
                      onAction: _createCourt,
                    )
                  else if (courts.isEmpty)
                    _CourtStateMessage(
                      icon: Icons.search_off,
                      title: 'Court tidak ditemukan',
                      message: 'Coba kata kunci lain.',
                      actionLabel: 'Hapus pencarian',
                      onAction: _clearSearch,
                    )
                  else
                    for (final court in courts) _courtCard(court),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(appBar: AppBar(), body: body);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  Widget _courtImagePlaceholder() => const CircleAvatar(
    backgroundColor: CourtColors.lightGreen,
    child: Icon(Icons.sports_tennis, color: CourtColors.primary),
  );

  Widget _courtCard(_Court court) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CourtSpacing.medium),
        child: Column(
          children: [
            InkWell(
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => CourtDetailPage(courtId: court.id),
                ),
              ),
              borderRadius: BorderRadius.circular(CourtRadius.control),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(CourtRadius.control),
                    child:
                        court.imageUrl == null || court.imageUrl!.trim().isEmpty
                        ? SizedBox(
                            width: 92,
                            height: 82,
                            child: _courtImagePlaceholder(),
                          )
                        : Image.network(
                            court.imageUrl!.trim(),
                            width: 92,
                            height: 82,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => SizedBox(
                              width: 92,
                              height: 82,
                              child: _courtImagePlaceholder(),
                            ),
                          ),
                  ),
                  const SizedBox(width: CourtSpacing.medium),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          court.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: CourtSpacing.small),
                        Text(
                          court.sportType,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: CourtSpacing.small),
                        Text(
                          'Rp ${formatPrice(court.pricePerHour)} / jam',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: CourtColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: CourtSpacing.small),
                        _CourtStatus(status: court.status),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: CourtSpacing.large),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _editCourt(court),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: CourtSpacing.small),
                IconButton(
                  tooltip: 'Hapus Court',
                  onPressed: () => _deleteCourt(court),
                  color: CourtColors.error,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CourtStatus extends StatelessWidget {
  const _CourtStatus({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final active = status == 'active';
    final color = active ? CourtColors.primary : CourtColors.secondaryText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(CourtRadius.small),
      ),
      child: Text(
        active ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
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
            OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
