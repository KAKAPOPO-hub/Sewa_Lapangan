import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme/app_theme.dart';
import '../utils/price_format.dart';

class FunGamePage extends StatefulWidget {
  const FunGamePage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<FunGamePage> createState() => _FunGamePageState();
}

class _FunGamePageState extends State<FunGamePage> {
  late Future<List<_FunGame>> _gamesFuture;

  @override
  void initState() {
    super.initState();
    _gamesFuture = _fetchGames();
  }

  Future<List<_FunGame>> _fetchGames() async {
    final games = await ApiService.getFunGames();
    return games.map(_FunGame.fromJson).toList();
  }

  void _reload() {
    setState(() {
      _gamesFuture = _fetchGames();
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<List<_FunGame>>(
      future: _gamesFuture,
      builder: (context, snapshot) {
        final games = snapshot.data ?? const <_FunGame>[];

        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _gamesFuture;
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  CourtSpacing.large,
                  CourtSpacing.large,
                  CourtSpacing.large,
                  CourtSpacing.extraLarge,
                ),
                children: [
                  if (widget.embedded) ...[
                    Text(
                      'Fun Game',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: CourtSpacing.small),
                    Text(
                      'Kegiatan komunitas yang bisa kamu ikuti bersama pemain lain.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: CourtColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: CourtSpacing.large),
                  ],
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const _LoadingCard()
                  else if (snapshot.hasError)
                    _StateCard(
                      icon: Icons.cloud_off_outlined,
                      title: 'Fun Game belum bisa dimuat',
                      message: _errorMessage(snapshot.error),
                      actionLabel: 'Coba lagi',
                      onAction: _reload,
                    )
                  else if (games.isEmpty)
                    const _StateCard(
                      icon: Icons.sports_esports_outlined,
                      title: 'Belum ada Fun Game',
                      message:
                          'Kegiatan dari komunitas akan muncul di sini setelah dibuka.',
                    )
                  else
                    ...games.map((game) => _GameCard(game: game)),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Fun Game')),
      body: content,
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game});

  final _FunGame game;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: CourtSpacing.medium),
      child: Padding(
        padding: const EdgeInsets.all(CourtSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        game.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (game.venueName.isNotEmpty) ...[
                        const SizedBox(height: CourtSpacing.small),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: CourtColors.secondaryText,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                game.venueName,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: CourtSpacing.small),
                Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: CourtSpacing.medium,
                    vertical: CourtSpacing.small,
                  ),
                  decoration: BoxDecoration(
                    color: CourtColors.successSurface,
                    borderRadius: BorderRadius.circular(CourtRadius.small),
                  ),
                  child: Text(
                    'Rp ${formatPrice(game.feePerPerson)}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: CourtColors.success,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: CourtSpacing.medium),
            const Divider(),
            const SizedBox(height: CourtSpacing.medium),
            Wrap(
              spacing: CourtSpacing.medium,
              runSpacing: CourtSpacing.small,
              children: [
                _DetailChip(
                  icon: Icons.sports_soccer_outlined,
                  text: game.category,
                ),
                _DetailChip(
                  icon: Icons.calendar_month_outlined,
                  text: _formatDate(game.playDate),
                ),
                _DetailChip(
                  icon: Icons.schedule_outlined,
                  text: '${_formatHour(game.startHour)} WIB',
                ),
                _DetailChip(
                  icon: Icons.groups_outlined,
                  text: 'Maks. ${game.maxPlayers}',
                ),
              ],
            ),
            const SizedBox(height: CourtSpacing.medium),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: CourtSpacing.medium,
                vertical: CourtSpacing.small,
              ),
              decoration: BoxDecoration(
                color: CourtColors.surfaceMuted,
                borderRadius: BorderRadius.circular(CourtRadius.control),
                border: Border.all(color: CourtColors.border),
              ),
              child: Text(
                'Pendaftaran belum dibuka',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: CourtColors.secondaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(
        horizontal: CourtSpacing.medium,
        vertical: CourtSpacing.small,
      ),
      decoration: BoxDecoration(
        color: CourtColors.surfaceMuted,
        borderRadius: BorderRadius.circular(CourtRadius.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: CourtColors.primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: CourtColors.primaryText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: CourtSpacing.large,
          vertical: CourtSpacing.extraLarge,
        ),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: CourtSpacing.medium),
            Text(
              'Memuat kegiatan...',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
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

class _FunGame {
  const _FunGame({
    required this.id,
    required this.title,
    required this.category,
    required this.playDate,
    required this.startHour,
    required this.maxPlayers,
    required this.feePerPerson,
    required this.venueName,
  });

  final int id;
  final String title;
  final String category;
  final String playDate;
  final int startHour;
  final int maxPlayers;
  final int feePerPerson;
  final String venueName;

  factory _FunGame.fromJson(Map<String, dynamic> json) {
    return _FunGame(
      id: _int(json['id']),
      title: _string(json['title'], fallback: 'Fun Game'),
      category: _string(json['category'], fallback: 'Olahraga'),
      playDate: _string(json['playDate']),
      startHour: _int(json['startHour']),
      maxPlayers: _int(json['maxPlayers']),
      feePerPerson: _int(json['feePerPerson']),
      venueName: _string(json['venueName']),
    );
  }
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

String _string(dynamic value, {String fallback = ''}) {
  return value is String && value.trim().isNotEmpty ? value : fallback;
}

String _formatDate(String value) {
  final parts = value.split('-');
  if (parts.length != 3) return value;
  const months = [
    '',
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
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (month == null || day == null || month < 1 || month > 12) return value;
  return '$day ${months[month]} ${parts[0]}';
}

String _formatHour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

String _errorMessage(Object? error) {
  final message = error?.toString().replaceFirst('Exception: ', '');
  if (message == null || message.isEmpty) {
    return 'Periksa koneksi lalu coba lagi.';
  }
  return message;
}
