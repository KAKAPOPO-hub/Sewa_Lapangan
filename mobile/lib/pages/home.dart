import 'package:flutter/material.dart';
import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';

import 'booking_history.dart';
import 'court_detail.dart';
import 'create.dart';
import 'fun_game.dart';
import 'owner_bookings.dart';
import 'owner_courts.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';
import '../widget/court_booking_card.dart';
import '../widget/court_status_badge.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<AuthSession?> _session;
  Future<List<_Court>>? _courtsFuture;
  Future<List<_Court>>? _ownerCourtsSummaryFuture;
  Future<List<Map<String, dynamic>>>? _ownerBookingsFuture;
  Future<_Venue?>? _ownerVenueFuture;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedSport = 'Semua';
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
            body: SafeArea(
              child: _StateMessage(
                icon: Icons.error_outline,
                title: 'Sesi tidak dapat dimuat',
                message: snapshot.error.toString(),
                actionLabel: 'Coba lagi',
                onAction: () {
                  setState(() => _session = ApiService.getSession());
                },
              ),
            ),
          );
        }

        final session = snapshot.data;
        final role = session?.user['role']?.toString() ?? 'user';
        final isOwner = role == 'owner';

        return Scaffold(
          body: _CourtFloatingBottomBar(
            isOwner: isOwner,
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedTabIndex = index);
            },
            body: SafeArea(
              bottom: false,
              child: isOwner
                  ? switch (_selectedTabIndex) {
                      1 => _buildOwnerCourtsTab(),
                      2 => const OwnerBookingsPage(embedded: true),
                      3 => _buildProfile(session),
                      _ => _buildOwnerHome(session),
                    }
                  : switch (_selectedTabIndex) {
                      1 => const FunGamePage(embedded: true),
                      2 => const BookingHistoryPage(embedded: true),
                      3 => _buildProfile(session),
                      _ => _buildUserHome(session),
                    },
            ),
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
      setState(() {
        _ownerVenueFuture = _fetchOwnerVenue();
        _ownerCourtsSummaryFuture = null;
      });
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
    setState(() {
      _ownerVenueFuture = _fetchOwnerVenue();
      _ownerCourtsSummaryFuture = null;
    });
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

  Future<void> _refreshOwnerHome() async {
    final venueFuture = _fetchOwnerVenue();
    final bookingsFuture = ApiService.getOwnerBookings();
    setState(() {
      _ownerVenueFuture = venueFuture;
      _ownerCourtsSummaryFuture = null;
      _ownerBookingsFuture = bookingsFuture;
    });
    await Future.wait([venueFuture, bookingsFuture]);
  }

  void _reloadOwnerBookings() {
    setState(() {
      _ownerBookingsFuture = ApiService.getOwnerBookings();
    });
  }

  Widget _buildOwnerCourtsTab() {
    _ownerVenueFuture ??= _fetchOwnerVenue();

    return FutureBuilder<_Venue?>(
      future: _ownerVenueFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingMessage(label: 'Memuat court Anda...');
        }
        if (snapshot.hasError) {
          return _StateMessage(
            icon: Icons.cloud_off_outlined,
            title: 'Court gagal dimuat',
            message: snapshot.error.toString(),
            actionLabel: 'Muat ulang',
            onAction: _reloadOwnerVenue,
          );
        }

        final venue = snapshot.data;
        if (venue == null) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
            children: [
              Text('Court', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: CourtSpacing.small),
              Text(
                'Tambahkan lapangan setelah venue terdaftar.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: CourtColors.secondaryText,
                ),
              ),
              const SizedBox(height: CourtSpacing.large),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(CourtSpacing.large),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: CourtColors.lightGreen,
                          borderRadius: BorderRadius.circular(CourtRadius.card),
                        ),
                        child: const Icon(
                          Icons.store_mall_directory_outlined,
                          size: 32,
                          color: CourtColors.primary,
                        ),
                      ),
                      const SizedBox(height: CourtSpacing.medium),
                      Text(
                        'Venue belum terdaftar',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: CourtSpacing.small),
                      Text(
                        'Daftarkan venue satu kali, lalu tambahkan lapangan yang bisa dipesan pengguna.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: CourtSpacing.medium),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _openCreateVenue,
                          icon: const Icon(Icons.add_business_outlined),
                          label: const Text('Daftarkan Venue'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        return OwnerCourtsPage(
          embedded: true,
          venueId: venue.id,
          venueName: venue.name,
        );
      },
    );
  }

  Widget _buildOwnerHome(AuthSession? session) {
    final username = session?.user['username']?.toString() ?? 'Pengguna';
    _ownerVenueFuture ??= _fetchOwnerVenue();

    return FutureBuilder<_Venue?>(
      future: _ownerVenueFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _LoadingMessage(label: 'Memuat venue Anda...');
        }
        if (snapshot.hasError) {
          return _StateMessage(
            icon: Icons.cloud_off_outlined,
            title: 'Venue gagal dimuat',
            message: snapshot.error.toString(),
            actionLabel: 'Muat ulang',
            onAction: _reloadOwnerVenue,
          );
        }

        final venue = snapshot.data;
        if (venue == null) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(CourtSpacing.large),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: CourtColors.lightGreen,
                        borderRadius: BorderRadius.circular(CourtRadius.card),
                      ),
                      child: const Icon(
                        Icons.store_mall_directory_outlined,
                        size: 36,
                        color: CourtColors.primary,
                      ),
                    ),
                    const SizedBox(height: CourtSpacing.large),
                    Text(
                      'Halo, $username',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: CourtSpacing.small),
                    const Text(
                      'Daftarkan venue satu kali, lalu tambahkan lapangan yang bisa dipesan pengguna.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: CourtSpacing.large),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _openCreateVenue,
                        icon: const Icon(Icons.add_business_outlined),
                        label: const Text('Daftarkan Venue'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        _ownerBookingsFuture ??= ApiService.getOwnerBookings();

        return RefreshIndicator(
          onRefresh: _refreshOwnerHome,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
                children: [
                  Text(
                    'Halo, $username',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: CourtColors.secondaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kelola venue dan lapanganmu dari satu tempat.',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: CourtSpacing.large),
                  _OwnerVenueCard(venue: venue),
                  const SizedBox(height: CourtSpacing.large),
                  _OwnerIncomeSection(
                    future: _ownerBookingsFuture!,
                    onRetry: _reloadOwnerBookings,
                    onOpenBookings: () {
                      setState(() => _selectedTabIndex = 2);
                    },
                  ),
                  const SizedBox(height: CourtSpacing.large),
                  FutureBuilder<List<_Court>>(
                    future: _ownerCourtsSummaryFuture ??=
                        _fetchOwnerCourtsSummary(venue),
                    builder: (context, courtsSnapshot) {
                      if (courtsSnapshot.connectionState !=
                          ConnectionState.done) {
                        return const Card(
                          child: Padding(
                            padding: EdgeInsets.all(CourtSpacing.large),
                            child: _LoadingMessage(
                              label: 'Menghitung data lapangan...',
                            ),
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
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            setState(() => _selectedTabIndex = 1);
                          },
                          icon: const Icon(Icons.sports_tennis_outlined),
                          label: const Text('Kelola Court'),
                        ),
                      ),
                      const SizedBox(width: CourtSpacing.small),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setState(() => _selectedTabIndex = 2);
                          },
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: const Text('Booking'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfile(AuthSession? session) {
    final username = session?.user['username']?.toString() ?? 'Pengguna';
    final email = session?.user['email']?.toString() ?? 'Tidak tersedia';
    final role = session?.user['role']?.toString() ?? 'user';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
          children: [
            Text('Profil', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: CourtSpacing.large),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(CourtSpacing.large),
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 38,
                      backgroundColor: CourtColors.lightGreen,
                      child: Icon(
                        Icons.person,
                        size: 40,
                        color: CourtColors.primary,
                      ),
                    ),
                    const SizedBox(height: CourtSpacing.medium),
                    Text(
                      username,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _roleLabel(role),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (role == 'owner') ...[
                      const SizedBox(height: CourtSpacing.small),
                      FutureBuilder<_Venue?>(
                        future: _ownerVenueFuture ??= _fetchOwnerVenue(),
                        builder: (context, snapshot) {
                          final venue = snapshot.data;
                          if (venue == null) return const SizedBox.shrink();
                          return Text(
                            venue.name,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(CourtSpacing.large),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi akun',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: CourtSpacing.medium),
                    _ProfileInfoRow(
                      icon: Icons.mail_outline,
                      label: 'Email',
                      value: email,
                    ),
                    const SizedBox(height: CourtSpacing.medium),
                    _ProfileInfoRow(
                      icon: Icons.badge_outlined,
                      label: 'Peran',
                      value: _roleLabel(role),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: CourtSpacing.small,
                ),
                child: Column(
                  children: role == 'owner'
                      ? [
                          _ProfileAction(
                            icon: Icons.storefront_outlined,
                            label: 'Ringkasan venue',
                            onTap: () {
                              setState(() => _selectedTabIndex = 0);
                            },
                          ),
                          _ProfileAction(
                            icon: Icons.sports_tennis_outlined,
                            label: 'Kelola Court',
                            onTap: () {
                              setState(() => _selectedTabIndex = 1);
                            },
                          ),
                          _ProfileAction(
                            icon: Icons.receipt_long_outlined,
                            label: 'Booking masuk',
                            onTap: () {
                              setState(() => _selectedTabIndex = 2);
                            },
                          ),
                        ]
                      : [
                          _ProfileAction(
                            icon: Icons.search,
                            label: 'Cari lapangan',
                            onTap: () {
                              setState(() => _selectedTabIndex = 0);
                            },
                          ),
                          _ProfileAction(
                            icon: Icons.sports_esports_outlined,
                            label: 'Fun Game',
                            onTap: () {
                              setState(() => _selectedTabIndex = 1);
                            },
                          ),
                          _ProfileAction(
                            icon: Icons.receipt_long_outlined,
                            label: 'Booking saya',
                            onTap: () {
                              setState(() => _selectedTabIndex = 2);
                            },
                          ),
                        ],
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _logout,
              style: OutlinedButton.styleFrom(
                foregroundColor: CourtColors.error,
                side: BorderSide(
                  color: CourtColors.error.withValues(alpha: 0.45),
                ),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Keluar dari akun'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserHome(AuthSession? session) {
    _courtsFuture ??= _fetchCourts();

    final isAdmin = session?.user['role']?.toString() == 'admin';
    final username = session?.user['username']?.toString() ?? 'Pengguna';
    final displayName = username.trim().isEmpty ? 'Pengguna' : username.trim();
    return FutureBuilder<List<_Court>>(
      future: _courtsFuture,
      builder: (context, snapshot) {
        final courts = snapshot.data ?? const <_Court>[];
        final sports = _courtSports(courts);
        final activeSport = sports.contains(_selectedSport)
            ? _selectedSport
            : 'Semua';
        final filteredCourts = courts
            .where((court) => _matchesCourtSearch(court, activeSport))
            .toList();

        return RefreshIndicator(
          onRefresh: _refreshCourts,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: CourtColors.lightGreen,
                        foregroundColor: CourtColors.primary,
                        child: Text(
                          displayName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: CourtSpacing.medium),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome Back',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: CourtColors.secondaryText,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: CourtSpacing.large),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari lapangan...',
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
                  if (isAdmin &&
                      snapshot.connectionState == ConnectionState.done &&
                      !snapshot.hasError) ...[
                    const SizedBox(height: CourtSpacing.large),
                    _CourtCategoryChart(courts: courts),
                  ],
                  const SizedBox(height: CourtSpacing.large),
                  if (snapshot.connectionState == ConnectionState.done &&
                      !snapshot.hasError &&
                      sports.isNotEmpty)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final sport in ['Semua', ...sports])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(sport),
                                selected: activeSport == sport,
                                onSelected: (_) {
                                  setState(() => _selectedSport = sport);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: CourtSpacing.large),
                  const _CourtHomeBanner(),
                  const SizedBox(height: CourtSpacing.extraLarge),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Lapangan Unggulan',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (filteredCourts.isNotEmpty)
                        Text(
                          '${filteredCourts.length} lapangan',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: CourtColors.secondaryText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                    ],
                  ),
                  const SizedBox(height: CourtSpacing.medium),
                  if (snapshot.connectionState != ConnectionState.done)
                    const _LoadingMessage(label: 'Memuat daftar lapangan...')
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
                      message:
                          'Venue yang sudah mendaftar akan muncul di sini.',
                      actionLabel: 'Muat ulang',
                      onAction: _reloadCourts,
                    )
                  else if (filteredCourts.isEmpty)
                    _StateMessage(
                      icon: Icons.search_off,
                      title: 'Lapangan tidak ditemukan',
                      message: 'Coba kata kunci atau kategori olahraga lain.',
                      actionLabel: 'Hapus filter',
                      onAction: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _selectedSport = 'Semua';
                        });
                      },
                    )
                  else ...[
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth >= 720
                            ? 3
                            : constraints.maxWidth >= 340
                            ? 2
                            : 1;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisExtent: switch (crossAxisCount) {
                                  1 => 380,
                                  2 => 360,
                                  _ => 390,
                                },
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
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<String> _courtSports(List<_Court> courts) {
    final sports = courts.map((court) => _formatSport(court.sportType)).toSet();
    final sorted = sports.toList()..sort();
    return sorted;
  }

  bool _matchesCourtSearch(_Court court, String sport) {
    final query = _searchQuery.trim().toLowerCase();
    final sportLabel = _formatSport(court.sportType);
    final matchesSport = sport == 'Semua' || sport == sportLabel;
    if (!matchesSport) return false;
    if (query.isEmpty) return true;

    final searchable = [
      court.name,
      court.sportType,
      court.sportType.replaceAll('_', ' '),
      court.venueName,
      court.venueAddress,
    ].join(' ').toLowerCase();
    return searchable.contains(query);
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

  Future<void> _refreshCourts() async {
    final future = _fetchCourts();
    setState(() {
      _courtsFuture = future;
    });
    await future;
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
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: Text('Beranda'),
            ),
            BottomBarItem(
              icon: Icon(Icons.sports_tennis_outlined),
              selectedIcon: Icon(Icons.sports_tennis),
              label: Text('Court'),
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
          ]
        : const <Widget>[
            BottomBarItem(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: Text('Home'),
            ),
            BottomBarItem(
              icon: Icon(Icons.sports_esports_outlined),
              selectedIcon: Icon(Icons.sports_esports),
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
        maxWidth: 390,
        offset: 14,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      theme: BottomBarThemeData.pill(accent: CourtColors.primary),
      scrollBehavior: const BottomBarScrollBehavior(hideOnScroll: false),
      body: BottomBarBodyPadding(child: body),
      child: BottomBarItems(
        selectedIndex: selectedIndex,
        onSelected: onDestinationSelected,
        indicator: const BottomBarIndicator.tint(
          color: CourtColors.lightGreen,
          foregroundColor: CourtColors.primary,
        ),
        children: items,
      ),
    );
  }
}

class _CourtHomeBanner extends StatelessWidget {
  const _CourtHomeBanner();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Banner COURT',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CourtRadius.banner),
        child: SizedBox(
          height: 148,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/court_auth.jpg',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: CourtColors.primaryDark,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.sports_tennis,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                color: CourtColors.primaryDark.withValues(alpha: 0.72),
              ),
              Padding(
                padding: const EdgeInsets.all(CourtSpacing.large),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COURT',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Temukan lapangan, pilih waktu,\nlalu booking.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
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
    final isActive = court.status == 'active';
    final price = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Rp ${formatPrice(court.pricePerHour)}',
            style: const TextStyle(
              color: CourtColors.primaryText,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const TextSpan(
            text: ' / jam',
            style: TextStyle(
              color: CourtColors.secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 250;
        final photoHeight = (constraints.maxWidth * 0.72)
            .clamp(112.0, 170.0)
            .toDouble();

        return Semantics(
          button: true,
          label:
              '${court.name}, ${court.venueName}, '
              'Rp ${formatPrice(court.pricePerHour)} per jam',
          child: Card(
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CourtPhoto(
                    url: court.imageUrl,
                    height: photoHeight,
                    label: 'Foto ${court.name}',
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: CourtSpacing.small,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                _formatSport(court.sportType),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CourtColors.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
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
                          const SizedBox(height: 6),
                          Text(
                            court.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          _CourtMetadata(
                            icon: Icons.storefront_outlined,
                            text: court.venueName,
                          ),
                          const SizedBox(height: 2),
                          _CourtMetadata(
                            icon: Icons.location_on_outlined,
                            text: court.venueAddress,
                          ),
                          const Spacer(),
                          if (compact) ...[
                            price,
                            const SizedBox(height: 4),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: onTap,
                                icon: const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 18,
                                ),
                                label: const Text('Lihat jadwal'),
                              ),
                            ),
                          ] else
                            Row(
                              children: [
                                Expanded(child: price),
                                TextButton.icon(
                                  onPressed: onTap,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.calendar_month_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Lihat jadwal'),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CourtMetadata extends StatelessWidget {
  const _CourtMetadata({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: CourtColors.secondaryText),
        const SizedBox(width: 5),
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

class _CourtPhoto extends StatelessWidget {
  const _CourtPhoto({
    required this.url,
    required this.height,
    required this.label,
  });

  final String? url;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url?.trim();
    if (imageUrl == null || imageUrl.isEmpty) {
      return _placeholder();
    }
    return Image.network(
      imageUrl,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      semanticLabel: label,
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      height: height,
      color: CourtColors.surfaceMuted,
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sports_tennis, size: 36, color: CourtColors.primary),
          SizedBox(height: 6),
          Text(
            'Foto belum tersedia',
            style: TextStyle(
              color: CourtColors.secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingMessage extends StatelessWidget {
  const _LoadingMessage({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: CourtSpacing.extraLarge,
        horizontal: CourtSpacing.large,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: CourtSpacing.medium),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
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
      padding: const EdgeInsets.symmetric(
        vertical: CourtSpacing.extraLarge,
        horizontal: CourtSpacing.medium,
      ),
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
          OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class _OwnerVenueCard extends StatelessWidget {
  const _OwnerVenueCard({required this.venue});

  final _Venue venue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(CourtSpacing.large),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [CourtColors.primary, CourtColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(CourtRadius.banner),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(CourtRadius.small),
            ),
            child: const Text(
              'Venue Anda',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: CourtSpacing.medium),
          Text(
            venue.name,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            _formatSport(venue.category),
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: CourtSpacing.medium),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: CourtSpacing.small),
              Expanded(
                child: Text(
                  venue.address,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: CourtSpacing.small),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: CourtSpacing.small),
              Text(
                '${_formatHour(venue.openHour)} - ${_formatHour(venue.closeHour)}',
                style: const TextStyle(color: Colors.white),
              ),
            ],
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
      final category = _formatSport(court.sportType);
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
            const SizedBox(height: 4),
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
                height: 174,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final entry in counts.entries)
                        SizedBox(
                          width: 92,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${entry.value}',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      color: CourtColors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: CourtSpacing.small),
                              Container(
                                width: 34,
                                height: (86 * entry.value / maxCount)
                                    .clamp(12, 86)
                                    .toDouble(),
                                decoration: BoxDecoration(
                                  color: CourtColors.primary,
                                  borderRadius: BorderRadius.circular(6),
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

class _OwnerIncomeSection extends StatelessWidget {
  const _OwnerIncomeSection({
    required this.future,
    required this.onRetry,
    required this.onOpenBookings,
  });

  final Future<List<Map<String, dynamic>>> future;
  final VoidCallback onRetry;
  final VoidCallback onOpenBookings;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: future,
      builder: (context, snapshot) {
        final bookings = snapshot.data ?? const <Map<String, dynamic>>[];
        final now = DateTime.now();
        var todayIncome = 0;
        var monthIncome = 0;
        var pendingCount = 0;

        for (final booking in bookings) {
          final status = booking['status'];
          if (status == 'pending') {
            pendingCount++;
            continue;
          }
          if (status != 'paid') continue;

          final date = DateTime.tryParse(
            booking['bookingDate']?.toString() ?? '',
          );
          final total = booking['totalPrice'];
          final amount = total is num ? total.toInt() : 0;
          if (date == null) continue;

          if (date.year == now.year &&
              date.month == now.month &&
              date.day == now.day) {
            todayIncome += amount;
          }
          if (date.year == now.year && date.month == now.month) {
            monthIncome += amount;
          }
        }

        final recent = bookings.take(3).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan pemasukan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Dihitung dari booking yang sudah terbayar.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: CourtSpacing.medium),
            LayoutBuilder(
              builder: (context, constraints) {
                final cards = [
                  _IncomeCard(
                    label: 'Hari ini',
                    amount: todayIncome,
                    note: todayIncome == 0
                        ? 'Belum ada pembayaran'
                        : 'Booking terbayar',
                  ),
                  _IncomeCard(
                    label: 'Bulan ini',
                    amount: monthIncome,
                    note: monthIncome == 0
                        ? 'Belum ada pembayaran'
                        : 'Booking terbayar',
                  ),
                ];

                if (constraints.maxWidth < 360) {
                  return Column(
                    children: [
                      cards[0],
                      const SizedBox(height: CourtSpacing.small),
                      cards[1],
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: CourtSpacing.small),
                    Expanded(child: cards[1]),
                  ],
                );
              },
            ),
            if (pendingCount > 0) ...[
              const SizedBox(height: CourtSpacing.small),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: CourtSpacing.medium,
                  vertical: CourtSpacing.small,
                ),
                decoration: BoxDecoration(
                  color: CourtColors.warningSurface,
                  borderRadius: BorderRadius.circular(CourtRadius.small),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule_outlined,
                      size: 18,
                      color: CourtColors.warning,
                    ),
                    const SizedBox(width: CourtSpacing.small),
                    Expanded(
                      child: Text(
                        '$pendingCount booking menunggu pembayaran',
                        style: const TextStyle(
                          color: CourtColors.warning,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: CourtSpacing.large),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Booking terbaru',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: onOpenBookings,
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            const SizedBox(height: CourtSpacing.small),
            if (snapshot.connectionState == ConnectionState.waiting)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(CourtSpacing.large),
                  child: _LoadingMessage(label: 'Memuat booking owner...'),
                ),
              )
            else if (snapshot.hasError)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(CourtSpacing.large),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Booking owner gagal dimuat.'),
                      const SizedBox(height: CourtSpacing.small),
                      OutlinedButton(
                        onPressed: onRetry,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              )
            else if (recent.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(CourtSpacing.large),
                  child: Text('Belum ada booking masuk.'),
                ),
              )
            else
              ...recent.map(
                (booking) =>
                    CourtBookingCard(booking: booking, showCustomer: true),
              ),
          ],
        );
      },
    );
  }
}

class _IncomeCard extends StatelessWidget {
  const _IncomeCard({
    required this.label,
    required this.amount,
    required this.note,
  });

  final String label;
  final int amount;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(CourtSpacing.medium),
      decoration: BoxDecoration(
        color: CourtColors.surface,
        borderRadius: BorderRadius.circular(CourtRadius.card),
        border: Border.all(color: CourtColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: CourtColors.secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Rp ${formatPrice(amount)}',
              style: const TextStyle(
                color: CourtColors.primaryText,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CourtColors.secondaryText,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: CourtColors.primary),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(
        Icons.chevron_right,
        color: CourtColors.secondaryText,
      ),
      onTap: onTap,
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: CourtColors.secondaryText),
        const SizedBox(width: CourtSpacing.medium),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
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

String _formatSport(String value) {
  final words = value.replaceAll('_', ' ').split(' ');
  return words
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

String _formatHour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

String _roleLabel(String role) {
  return switch (role) {
    'owner' => 'Pemilik venue',
    'admin' => 'Admin',
    'community' => 'Komunitas',
    _ => 'Penyewa',
  };
}
