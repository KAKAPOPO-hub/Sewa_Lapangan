import 'package:flutter/material.dart';
import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';

import 'create.dart';
import 'owner_courts.dart';
import 'court_detail.dart';
import 'payment_history.dart';
import '../services/api.dart';
import '../utils/price_format.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<AuthSession?> _session;
  Future<List<_Court>>? _courtsFuture;
  Future<_Venue?>? _ownerVenueFuture;
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _searchFieldKey = GlobalKey();
  String? _selectedCategory;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _session = ApiService.getSession();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthSession?>(
      future: _session,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('COURT')),
            body: _StateMessage(
              icon: Icons.error_outline,
              title: 'Sesi tidak dapat dimuat',
              message: snapshot.error.toString(),
              actionLabel: 'Coba lagi',
              onAction: () {
                setState(() => _session = ApiService.getSession());
              },
            ),
          );
        }

        final session = snapshot.data;
        final role = session?.user['role']?.toString() ?? 'user';
        final isOwner = role == 'owner';
        final title = isOwner
            ? _selectedTabIndex == 2
                  ? 'Profil'
                  : _selectedTabIndex == 1
                  ? 'Kelola Court'
                  : 'Dashboard'
            : _selectedTabIndex == 3
            ? 'Profil'
            : _selectedTabIndex == 2
            ? 'Pembayaran'
            : _selectedTabIndex == 1
            ? 'Cari Lapangan'
            : 'COURT';

        return Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              if (!isOwner && _selectedTabIndex != 2)
                IconButton(
                  tooltip: 'Muat ulang lapangan',
                  onPressed: _reloadCourts,
                  icon: const Icon(Icons.refresh),
                ),
              if (isOwner && _selectedTabIndex == 0)
                IconButton(
                  tooltip: 'Muat ulang Venue saya',
                  onPressed: _reloadOwnerVenue,
                  icon: const Icon(Icons.refresh),
                ),
              IconButton(
                tooltip: 'Keluar',
                onPressed: _logout,
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: _CourtFloatingBottomBar(
            isOwner: isOwner,
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: (index) {
              if (isOwner && index == 1) {
                setState(() => _selectedTabIndex = index);
                _openOwnerCourtManagement().whenComplete(() {
                  if (mounted) {
                    setState(() => _selectedTabIndex = 0);
                  }
                });
              } else if (!isOwner && index == 1) {
                _focusSearch();
              } else {
                setState(() => _selectedTabIndex = index);
              }
            },
            body: _selectedTabIndex == 2
                ? isOwner
                      ? _buildProfile(session)
                      : const PaymentHistoryPage()
                : !isOwner && _selectedTabIndex == 3
                ? _buildProfile(session)
                : isOwner
                ? _buildOwnerHome(session)
                : _buildUserHome(session),
          ),
        );
      },
    );
  }

  void _focusSearch() {
    setState(() => _selectedTabIndex = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final searchContext = _searchFieldKey.currentContext;
      if (searchContext == null) return;

      Scrollable.ensureVisible(
        searchContext,
        duration: const Duration(milliseconds: 250),
        alignment: 0.1,
      );
      _searchFocusNode.requestFocus();
    });
  }

  Future<void> _openCreateVenue() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const CreateVenuePage()),
    );
    if (!mounted) return;
    if (created == true) {
      setState(() => _ownerVenueFuture = _fetchOwnerVenue());
    }
  }

  Future<_Venue?> _fetchOwnerVenue() async {
    final response = await ApiService.getOwnerVenue();
    if (response is! Map<String, dynamic> || response['success'] != true) {
      throw const FormatException('Format response Venue Owner tidak valid');
    }

    final data = response['data'];
    if (data is! Map || !data.containsKey('venue')) {
      throw const FormatException('Data Venue Owner tidak ditemukan');
    }

    final venue = data['venue'];
    if (venue == null) return null;
    if (venue is! Map) {
      throw const FormatException('Data Venue Owner tidak valid');
    }
    return _Venue.fromJson(Map<String, dynamic>.from(venue));
  }

  void _reloadOwnerVenue() {
    setState(() => _ownerVenueFuture = _fetchOwnerVenue());
  }

  Future<void> _openOwnerCourtManagement() async {
    try {
      final venue = await (_ownerVenueFuture ??= _fetchOwnerVenue());
      if (!mounted) return;

      if (venue == null) {
        await _openCreateVenue();
        return;
      }

      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              OwnerCourtsPage(venueId: venue.id, venueName: venue.name),
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildOwnerHome(AuthSession? session) {
    final username = session?.user['username']?.toString() ?? 'Pengguna';
    _ownerVenueFuture ??= _fetchOwnerVenue();

    return FutureBuilder<_Venue?>(
      future: _ownerVenueFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _StateMessage(
            icon: Icons.cloud_off_outlined,
            title: 'Venue Owner gagal dimuat',
            message: snapshot.error.toString(),
            actionLabel: 'Muat ulang',
            onAction: _reloadOwnerVenue,
          );
        }

        final venue = snapshot.data;
        if (venue == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.store_mall_directory_outlined,
                      size: 52,
                      color: Color(0xFF176B4D),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Halo, $username',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Akun ini belum terhubung dengan Venue. Daftarkan Venue satu kali untuk memulai.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _openCreateVenue,
                      icon: const Icon(Icons.add_business_outlined),
                      label: const Text('Daftarkan Venue'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Dashboard Owner',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Chip(label: Text('Venue Anda')),
                    const SizedBox(height: 8),
                    Text(
                      venue.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(venue.category.replaceAll('_', ' ')),
                    const SizedBox(height: 8),
                    Text(venue.address),
                    const SizedBox(height: 8),
                    Text(
                      'Jam operasional: ${_formatHour(venue.openHour)}–${_formatHour(venue.closeHour)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openOwnerCourtManagement,
              icon: const Icon(Icons.sports_tennis_outlined),
              label: const Text('Kelola Court'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfile(AuthSession? session) {
    final username = session?.user['username']?.toString() ?? 'Pengguna';
    final email = session?.user['email']?.toString() ?? '—';
    final role = session?.user['role']?.toString() ?? 'user';

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        const CircleAvatar(
          radius: 42,
          backgroundColor: Color(0xFFE5F2EB),
          child: Icon(Icons.person, size: 44, color: Color(0xFF176B4D)),
        ),
        const SizedBox(height: 16),
        Text(
          username,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          email,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF68736C)),
        ),
        const SizedBox(height: 24),
        Card(
          child: ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Role akun'),
            subtitle: Text(role),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Sesi'),
            subtitle: Text(
              session == null ? 'Belum masuk' : 'Token login tersimpan',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserHome(AuthSession? session) {
    _courtsFuture ??= _fetchCourts();

    final username = session?.user['username']?.toString() ?? 'Pengguna';
    final role = session?.user['role']?.toString() ?? 'user';

    return FutureBuilder<List<_Court>>(
      future: _courtsFuture,
      builder: (context, snapshot) {
        final courts = snapshot.data ?? const <_Court>[];
        final categories =
            courts.map((court) => court.sportType).toSet().toList()..sort();
        final filteredCourts = courts.where(_matchesCourtSearch).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Text(
              'Halo, $username!',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Temukan lapangan yang cocok untuk bermain.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF68736C)),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text('Role: $role')),
            ),
            const SizedBox(height: 12),
            TextField(
              key: _searchFieldKey,
              focusNode: _searchFocusNode,
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Cari lapangan',
                hintText: 'Nama lapangan, jenis olahraga, atau lokasi',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            if (categories.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                'Kategori olahraga',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() {
                        _selectedCategory = null;
                      }),
                    ),
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: Text(category.replaceAll('_', ' ')),
                          selected: _selectedCategory == category,
                          onSelected: (_) => setState(() {
                            _selectedCategory = category;
                          }),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Daftar lapangan',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (snapshot.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (snapshot.hasError)
              _StateMessage(
                icon: Icons.cloud_off_outlined,
                title: 'Lapangan gagal dimuat',
                message: snapshot.error.toString(),
                actionLabel: 'Muat ulang',
                onAction: _reloadCourts,
              )
            else if (courts.isEmpty)
              _StateMessage(
                icon: Icons.sports_tennis_outlined,
                title: 'Belum ada lapangan',
                message: 'Lapangan yang tersedia akan muncul di sini.',
                actionLabel: 'Muat ulang',
                onAction: _reloadCourts,
              )
            else if (filteredCourts.isEmpty)
              _StateMessage(
                icon: Icons.search_off,
                title: 'Lapangan tidak ditemukan',
                message: 'Coba kata kunci atau kategori yang berbeda.',
                actionLabel: 'Hapus filter',
                onAction: () {
                  _searchController.clear();
                  setState(() => _selectedCategory = null);
                },
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisExtent: 320,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: filteredCourts.length,
                itemBuilder: (context, index) {
                  final court = filteredCourts[index];
                  return _CourtCard(
                    court: court,
                    onTap: () => _openCourt(court),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  bool _matchesCourtSearch(_Court court) {
    final query = _searchController.text.trim().toLowerCase();
    final matchesText =
        query.isEmpty ||
        court.name.toLowerCase().contains(query) ||
        court.sportType.toLowerCase().contains(query) ||
        court.venueName.toLowerCase().contains(query) ||
        court.venueAddress.toLowerCase().contains(query);
    final matchesCategory =
        _selectedCategory == null || court.sportType == _selectedCategory;
    return matchesText && matchesCategory;
  }

  Future<List<_Court>> _fetchCourts() async {
    final response = await ApiService.get('/venues');
    if (response is! Map<String, dynamic> || response['success'] != true) {
      throw const FormatException('Format response daftar venue tidak valid');
    }

    final data = response['data'];
    if (data is! Map || data['venues'] is! List) {
      throw const FormatException('Data daftar venue tidak ditemukan');
    }

    final venues = (data['venues'] as List).map((item) {
      if (item is! Map) {
        throw const FormatException('Data venue tidak valid');
      }
      return _Venue.fromJson(Map<String, dynamic>.from(item));
    }).toList();

    final courts = <_Court>[];
    for (final venue in venues) {
      final courtResponse = await ApiService.get('/venues/${venue.id}/courts');
      if (courtResponse is! Map<String, dynamic> ||
          courtResponse['success'] != true) {
        throw const FormatException(
          'Format response daftar lapangan tidak valid',
        );
      }
      final courtData = courtResponse['data'];
      if (courtData is! Map || courtData['courts'] is! List) {
        throw const FormatException('Data daftar lapangan tidak ditemukan');
      }

      for (final item in courtData['courts'] as List) {
        if (item is! Map) {
          throw const FormatException('Data lapangan tidak valid');
        }
        courts.add(
          _Court.fromJson(
            Map<String, dynamic>.from(item),
            venueName: venue.name,
            venueAddress: venue.address,
          ),
        );
      }
    }
    return courts;
  }

  void _reloadCourts() {
    setState(() {
      _selectedCategory = null;
      _courtsFuture = _fetchCourts();
    });
  }

  void _openCourt(_Court court) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CourtDetailPage(courtId: court.id),
      ),
    );
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }
}

class _CourtFloatingBottomBar extends StatelessWidget {
  const _CourtFloatingBottomBar({
    required this.body,
    required this.isOwner,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final Widget body;
  final bool isOwner;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final items = isOwner
        ? const <Widget>[
            BottomBarItem(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: Text('Dashboard'),
            ),
            BottomBarItem(
              icon: Icon(Icons.sports_tennis_outlined),
              selectedIcon: Icon(Icons.sports_tennis),
              label: Text('Court'),
            ),
            BottomBarItem(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: Text('Profil'),
            ),
          ]
        : const <Widget>[
            BottomBarItem(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: Text('Home'),
            ),
            BottomBarItem(icon: Icon(Icons.search), label: Text('Cari')),
            BottomBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: Text('Booking'),
            ),
            BottomBarItem(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: Text('Profil'),
            ),
          ];

    return BottomBar(
      layout: const BottomBarLayout.adaptive(
        maxWidth: 430,
        offset: 14,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      theme: BottomBarThemeData.pill(accent: const Color(0xFF064E3B)),
      body: BottomBarBodyPadding(child: body),
      child: BottomBarItems(
        selectedIndex: selectedIndex,
        onSelected: onDestinationSelected,
        indicator: const BottomBarIndicator.pill(),
        children: items,
      ),
    );
  }
}

class _CourtCard extends StatelessWidget {
  const _CourtCard({required this.court, required this.onTap});

  final _Court court;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CourtPhoto(url: court.imageUrl, height: 116),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      court.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      court.sportType.replaceAll('_', ' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF176B4D),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      court.venueName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF68736C),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rp ${formatPrice(court.pricePerHour)}/jam',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF064E3B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: onTap,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: const Text('Lihat lapangan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourtPhoto extends StatelessWidget {
  const _CourtPhoto({required this.url, required this.height});

  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url?.trim();
    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        height: height,
        color: const Color(0xFFE5F2EB),
        alignment: Alignment.center,
        child: const Icon(
          Icons.sports_tennis,
          size: 48,
          color: Color(0xFF176B4D),
        ),
      );
    }
    return Image.network(
      imageUrl,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        height: height,
        color: const Color(0xFFE5F2EB),
        alignment: Alignment.center,
        child: const Icon(
          Icons.sports_tennis,
          size: 48,
          color: Color(0xFF176B4D),
        ),
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: const Color(0xFF68736C)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF68736C)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.refresh),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _Court {
  const _Court({
    required this.id,
    required this.name,
    required this.sportType,
    required this.pricePerHour,
    required this.status,
    required this.imageUrl,
    required this.venueName,
    required this.venueAddress,
  });

  final int id;
  final String name;
  final String sportType;
  final int pricePerHour;
  final String status;
  final String? imageUrl;
  final String venueName;
  final String venueAddress;

  factory _Court.fromJson(
    Map<String, dynamic> json, {
    required String venueName,
    required String venueAddress,
  }) {
    final imageUrl = json['imageUrl'];
    if (imageUrl != null && imageUrl is! String) {
      throw const FormatException('URL foto lapangan tidak valid');
    }

    return _Court(
      id: _requiredInt(json, 'id'),
      name: _requiredString(json, 'name'),
      sportType: _requiredString(json, 'sportType'),
      pricePerHour: _requiredInt(json, 'pricePerHour'),
      status: _optionalString(json, 'status') ?? 'active',
      imageUrl: imageUrl as String?,
      venueName: venueName,
      venueAddress: venueAddress,
    );
  }

  static int _requiredInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw FormatException('Field lapangan "$key" tidak valid');
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('Field lapangan "$key" tidak valid');
  }

  static String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Field lapangan "$key" tidak valid');
  }
}

class _Venue {
  const _Venue({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.openHour,
    required this.closeHour,
    required this.imageUrl,
  });

  final int id;
  final String name;
  final String category;
  final String address;
  final int openHour;
  final int closeHour;
  final String? imageUrl;

  factory _Venue.fromJson(Map<String, dynamic> json) {
    final imageUrl = json['imageUrl'];
    if (imageUrl != null && imageUrl is! String) {
      throw const FormatException('URL foto venue tidak valid');
    }

    return _Venue(
      id: _requiredInt(json, 'id'),
      name: _requiredString(json, 'name'),
      category: _requiredString(json, 'category'),
      address: _requiredString(json, 'address'),
      openHour: _requiredInt(json, 'openHour'),
      closeHour: _requiredInt(json, 'closeHour'),
      imageUrl: imageUrl as String?,
    );
  }

  static int _requiredInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw FormatException('Field venue "$key" tidak valid');
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('Field venue "$key" tidak valid');
  }
}

String _formatHour(int hour) => '${hour.toString().padLeft(2, '0')}:00';
