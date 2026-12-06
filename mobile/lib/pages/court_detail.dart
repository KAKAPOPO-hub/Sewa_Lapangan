import 'package:flutter/material.dart';
import 'package:mobile/services/api.dart';

class CourtDetailPage extends StatefulWidget {
  const CourtDetailPage({required this.courtId, super.key});

  final int courtId;

  @override
  State<CourtDetailPage> createState() => _CourtDetailPageState();
}

class _CourtDetailPageState extends State<CourtDetailPage> {
  late Future<Map<String, dynamic>> _courtFuture;

  @override
  void initState() {
    super.initState();
    _courtFuture = _fetchCourt();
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
          return ListView(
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
              Text('Jenis olahraga: ${_requiredString(court, 'sportType')}'),
              const SizedBox(height: 8),
              Text('Harga per jam: Rp ${_requiredInt(court, 'pricePerHour')}'),
              const SizedBox(height: 8),
              Text(
                'Status: ${_requiredString(court, 'status') == 'active' ? 'Aktif' : 'Nonaktif'}',
              ),
              if (description != null && description.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Deskripsi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(description),
              ],
            ],
          );
        },
      ),
    );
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
