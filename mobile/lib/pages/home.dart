import 'package:flutter/material.dart';
import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';

import 'create.dart';
import 'owner_courts.dart';
import 'court_detail.dart';
import 'payment_history.dart';
import 'fun_game.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<AuthSession?> _session;
  Future<List<_Court>>? _courtsFuture;
  Future<List<_Court>>? _ownerCourtsSummaryFuture;
  Future<_Venue?>? _ownerVenueFuture;
  final _searchController = TextEditingController();
  final _courtListKey = GlobalKey();
  String _searchQuery = '';
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _session = ApiService.getSession();
  }

  @override
  void dispose() {
    _searchController.dispose();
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
        final isAdmin = role == 'admin';
        final title = isOwner
            ? switch (_selectedTabIndex) {
                1 => 'Booking',
                2 => 'Kelola Court',
                3 => 'Profil',
                _ => 'Dashboard',
              }
            : isAdmin && _selectedTabIndex == 0
            ? 'Dashboard Admin'
            : switch (_selectedTabIndex) {
                1 => 'Fun Game',
                2 => 'Booking',
                3 => 'Profil',
                _ => 'COURT',
              };

        return Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              if (!isOwner && _selectedTabIndex == 0)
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
            ],
          ),
          body: _CourtFloatingBottomBar(
            isOwner: isOwner,
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: (index) {
              if (isOwner && index == 2) {
                setState(() => _selectedTabIndex = index);
                _openOwnerCourtManagement().whenComplete(() {
                  if (mounted) {
                    setState(() => _selectedTabIndex = 0);
                  }
                });
              } else {
                setState(() => _selectedTabIndex = index);
              }
            },
            body: isOwner
                ? switch (_selectedTabIndex) {
                    1 => const _OwnerBookingsUnavailable(),
                    3 => _buildProfile(session),
                    _ => _buildOwnerHome(session),
                  }
                : switch (_selectedTabIndex) {
                    1 => const FunGamePage(embedded: true),
                    2 => const PaymentHistoryPage(),
                    3 => _buildProfile(session),
                    _ => _buildUserHome(session),
                  },
          ),
        );
      },
    );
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

  Future<List<_Court>> _fetchOwnerCourtsSummary(_Venue venue) async {
    final response = await ApiService.get('/venues/${venue.id}/courts');
    if (response is! Map<String, dynamic> || response['success'] != true) {
      throw const FormatException('Format daftar Court Owner tidak valid');
    }
    final data = response['data'];
    if (data is! Map || data['courts'] is! List) {
      throw const FormatException('Data Court Owner tidak ditemukan');
    }
    return (data['courts'] as List).map((item) {
      if (item is! Map) {
        throw const FormatException('Data Court Owner tidak valid');
      }
      return _Court.fromJson(
        Map<String, dynamic>.from(item),
        venueName: venue.name,
        venueAddress: venue.address,
      );
    }).toList();
  }

  void _reloadOwnerCourtsSummary(_Venue venue) {
    setState(() {
      _ownerCourtsSummaryFuture = _fetchOwnerCourtsSummary(venue);
    });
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

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(CourtSpacing.large),
              children: [
                Text(
                  'Halo, $username!',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: CourtSpacing.small),
                Text(
                  'Kelola venue dan lapanganmu dari satu tempat.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: CourtSpacing.large),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(CourtSpacing.large),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: CourtSpacing.medium,
                            vertical: CourtSpacing.small,
                          ),
                          decoration: BoxDecoration(
                            color: CourtColors.lightGreen,
                            borderRadius: BorderRadius.circular(
                              CourtRadius.small,
                            ),
                          ),
                          child: const Text(
                            'VENUE ANDA',
                            style: TextStyle(
                              color: CourtColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: CourtSpacing.medium),
                        Text(
                          venue.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: CourtSpacing.small),
                        Text(
                          venue.category.replaceAll('_', ' '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: CourtSpacing.medium),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: CourtColors.primary,
                            ),
                            const SizedBox(width: CourtSpacing.small),
                            Expanded(child: Text(venue.address)),
                          ],
                        ),
                        const SizedBox(height: CourtSpacing.small),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule_outlined,
                              color: CourtColors.primary,
                            ),
                            const SizedBox(width: CourtSpacing.small),
                            Text(
                              '${_formatHour(venue.openHour)}–${_formatHour(venue.closeHour)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                FutureBuilder<List<_Court>>(
                  future: _ownerCourtsSummaryFuture ??=
                      _fetchOwnerCourtsSummary(venue),
                  builder: (context, courtsSnapshot) {
                    if (courtsSnapshot.connectionState !=
                        ConnectionState.done) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(CourtSpacing.large),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      );
                    }
                    if (courtsSnapshot.hasError) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(CourtSpacing.large),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Ringkasan Court gagal dimuat.'),
                              const SizedBox(height: CourtSpacing.small),
                              OutlinedButton(
                                onPressed: () =>
                                    _reloadOwnerCourtsSummary(venue),
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return _CourtCategoryChart(
                      courts: courtsSnapshot.data ?? const [],
                    );
                  },
                ),
                const SizedBox(height: CourtSpacing.small),
                FilledButton.icon(
                  onPressed: _openOwnerCourtManagement,
                  icon: const Icon(Icons.sports_tennis_outlined),
                  label: const Text('Kelola Court'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfile(AuthSession? session) {
    final username = session?.user['username']?.toString() ?? 'Pengguna';
    final email = session?.user['email']?.toString() ?? '—';
    final role = session?.user['role']?.toString() ?? 'user';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.all(CourtSpacing.large),
          children: [
            const SizedBox(height: CourtSpacing.large),
            const CircleAvatar(
              radius: 44,
              backgroundColor: CourtColors.lightGreen,
              child: Icon(Icons.person, size: 48, color: CourtColors.primary),
            ),
            const SizedBox(height: CourtSpacing.medium),
            Text(
              username,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: CourtSpacing.small),
            Text(
              email,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (role == 'owner') ...[
              const SizedBox(height: CourtSpacing.small),
              FutureBuilder<_Venue?>(
                future: _ownerVenueFuture ??= _fetchOwnerVenue(),
                builder: (context, snapshot) => snapshot.data == null
                    ? const SizedBox.shrink()
                    : Text(
                        snapshot.data!.name,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
              ),
            ],
            const SizedBox(height: CourtSpacing.large),
            Card(
              child: Column(
                children: [
                  _ProfileMenuItem(
                    icon: Icons.edit_outlined,
                    title: 'Edit Profile',
                    onTap: () => _showUnavailableProfileAction('Edit Profile'),
                  ),
                  const Divider(height: 1, indent: 56),
                  _ProfileMenuItem(
                    icon: Icons.badge_outlined,
                    title: 'Informasi Akun',
                    subtitle: role,
                    onTap: () =>
                        _showUnavailableProfileAction('Informasi Akun'),
                  ),
                  const Divider(height: 1, indent: 56),
                  _ProfileMenuItem(
                    icon: Icons.settings_outlined,
                    title: 'Pengaturan',
                    onTap: () => _showUnavailableProfileAction('Pengaturan'),
                  ),
                  const Divider(height: 1, indent: 56),
                  _ProfileMenuItem(
                    icon: Icons.help_outline,
                    title: 'Bantuan',
                    onTap: () => _showUnavailableProfileAction('Bantuan'),
                  ),
                  const Divider(height: 1, indent: 56),
                  _ProfileMenuItem(
                    icon: Icons.info_outline,
                    title: 'Tentang COURT',
                    onTap: () => _showUnavailableProfileAction('Tentang COURT'),
                  ),
                  const Divider(height: 1, indent: 56),
                  _ProfileMenuItem(
                    icon: Icons.logout,
                    title: 'Logout',
                    color: CourtColors.error,
                    onTap: _logout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUnavailableProfileAction(String label) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label belum tersedia.')));
  }

  Widget _buildUserHome(AuthSession? session) {
    _courtsFuture ??= _fetchCourts();

    final isAdmin = session?.user['role']?.toString() == 'admin';
    final username = session?.user['username']?.toString() ?? 'Pengguna';
    return FutureBuilder<List<_Court>>(
      future: _courtsFuture,
      builder: (context, snapshot) {
        final courts = snapshot.data ?? const <_Court>[];
        final filteredCourts = courts.where(_matchesCourtSearch).toList();
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(21, 21, 21, 34),
              children: [
                Text(
                  'Halo, $username!',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Siap berolahraga? Temukan lapangan yang pas untukmu.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF68736C),
                  ),
                ),
                if (isAdmin &&
                    snapshot.connectionState == ConnectionState.done &&
                    !snapshot.hasError) ...[
                  const SizedBox(height: CourtSpacing.large),
                  _CourtCategoryChart(courts: courts),
                ],
                const SizedBox(height: CourtSpacing.large),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari lapangan olahraga...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: CourtSpacing.large),
                Container(
                  padding: const EdgeInsets.all(CourtSpacing.large),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [CourtColors.primary, CourtColors.secondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(CourtRadius.banner),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Temukan Lapangan Favoritmu',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: CourtSpacing.small),
                            const Text(
                              'Pilih jadwal dan mulai bermain bersama.',
                              style: TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: CourtSpacing.medium),
                            OutlinedButton(
                              onPressed: () {
                                final target = _courtListKey.currentContext;
                                if (target != null) {
                                  Scrollable.ensureVisible(
                                    target,
                                    duration: const Duration(milliseconds: 250),
                                  );
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white),
                              ),
                              child: const Text('Jelajahi lapangan'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: CourtSpacing.small),
                      const Icon(
                        Icons.sports_tennis,
                        size: 52,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: CourtSpacing.extraLarge),
                Text(
                  key: _courtListKey,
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
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: CourtSpacing.extraLarge,
                    ),
                    child: Text(
                      _searchQuery.isEmpty
                          ? 'Lapangan yang tersedia akan muncul di sini.'
                          : 'Lapangan tidak ditemukan. Coba kata kunci lain.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: MediaQuery.sizeOf(context).width >= 1000
                          ? 3
                          : MediaQuery.sizeOf(context).width >= 620
                          ? 2
                          : 1,
                      mainAxisExtent: 340,
                      crossAxisSpacing: CourtSpacing.medium,
                      mainAxisSpacing: CourtSpacing.medium,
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
            ),
          ),
        );
      },
    );
  }

  bool _matchesCourtSearch(_Court court) {
    final query = _searchQuery.trim().toLowerCase();
    return query.isEmpty ||
        court.name.toLowerCase().contains(query) ||
        court.sportType.toLowerCase().contains(query) ||
        court.venueName.toLowerCase().contains(query) ||
        court.venueAddress.toLowerCase().contains(query);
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
              icon: Icon(Icons.event_note_outlined),
              selectedIcon: Icon(Icons.event_note),
              label: Text('Booking'),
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
            BottomBarItem(
              icon: Icon(Icons.sports_soccer_outlined),
              selectedIcon: Icon(Icons.sports_soccer),
              label: Text('Fun Game'),
            ),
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
      theme: BottomBarThemeData.pill(accent: CourtColors.primary),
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

class _CourtCategoryChart extends StatelessWidget {
  const _CourtCategoryChart({required this.courts});

  final List<_Court> courts;

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{};
    for (final court in courts) {
      final category = court.sportType.replaceAll('_', ' ');
      counts.update(category, (count) => count + 1, ifAbsent: () => 1);
    }
    final maxCount = counts.values.fold<int>(0, (max, count) {
      return count > max ? count : max;
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CourtSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Distribusi Court',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: CourtSpacing.small),
            Text(
              'Total Court: ${courts.length}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: CourtSpacing.large),
            if (counts.isEmpty)
              Text(
                'Belum ada data Court untuk ditampilkan.',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              SizedBox(
                height: 170,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final entry in counts.entries)
                        SizedBox(
                          width: 88,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${entry.value}',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      color: CourtColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: CourtSpacing.small),
                              Container(
                                width: 30,
                                height: (84 * entry.value / maxCount)
                                    .clamp(12, 84)
                                    .toDouble(),
                                decoration: BoxDecoration(
                                  color: CourtColors.secondary,
                                  borderRadius: BorderRadius.circular(
                                    CourtRadius.small,
                                  ),
                                ),
                              ),
                              const SizedBox(height: CourtSpacing.small),
                              Text(
                                entry.key,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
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

class _ProfileMenuItem extends StatelessWidget {
  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.color = CourtColors.primaryText,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(
        Icons.chevron_right,
        color: CourtColors.secondaryText,
      ),
    );
  }
}

class _OwnerBookingsUnavailable extends StatelessWidget {
  const _OwnerBookingsUnavailable();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(CourtSpacing.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.event_busy_outlined,
              size: 44,
              color: CourtColors.secondaryText,
            ),
            const SizedBox(height: CourtSpacing.medium),
            Text(
              'Booking Owner',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: CourtSpacing.small),
            Text(
              'Daftar Booking Owner belum tersedia dari aplikasi saat ini.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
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
