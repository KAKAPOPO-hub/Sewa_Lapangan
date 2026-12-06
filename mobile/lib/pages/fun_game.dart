import 'package:flutter/material.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/utils/price_format.dart';

class FunGamePage extends StatefulWidget {
  const FunGamePage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<FunGamePage> createState() => _FunGamePageState();
}

class _FunGamePageState extends State<FunGamePage> {
  final Set<int> _joinedGameIds = <int>{};

  final List<_FunGame> _games = const [
    _FunGame(
      id: 1,
      title: 'Mini Soccer',
      category: 'Mini Soccer',
      playDate: '2026-12-12',
      startHour: 16,
      maxPlayers: 20,
      feePerPerson: 35000,
    ),
    _FunGame(
      id: 2,
      title: 'Fun Game Basket',
      category: 'Basket',
      playDate: '2026-12-13',
      startHour: 17,
      maxPlayers: 16,
      feePerPerson: 25000,
    ),
    _FunGame(
      id: 3,
      title: 'Fun Badminton',
      category: 'Badminton',
      playDate: '2026-12-14',
      startHour: 9,
      maxPlayers: 12,
      feePerPerson: 30000,
    ),
    _FunGame(
      id: 4,
      title: 'Fun Futsal',
      category: 'Futsal',
      playDate: '2026-12-15',
      startHour: 19,
      maxPlayers: 18,
      feePerPerson: 40000,
    ),
  ];

  void _joinGame(_FunGame game) {
    if (_joinedGameIds.contains(game.id)) return;
    setState(() => _joinedGameIds.add(game.id));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Berhasil bergabung dengan kegiatan!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            CourtSpacing.large,
            CourtSpacing.large,
            CourtSpacing.large,
            CourtSpacing.extraLarge,
          ),
          children: [
            if (widget.embedded) ...[
              Text(
                'Olahraga bareng komunitas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: CourtSpacing.small),
              Text(
                'Pilih kegiatan dan bergabung dengan pemain lain.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: CourtSpacing.large),
            ],
            for (final game in _games) _gameCard(context, game),
          ],
        ),
      ),
    );
    return widget.embedded
        ? list
        : Scaffold(
            appBar: AppBar(title: const Text('Fun Game')),
            body: list,
          );
  }

  Widget _gameCard(BuildContext context, _FunGame game) {
    final joined = _joinedGameIds.contains(game.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(CourtSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(game.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: CourtSpacing.medium),
            _InfoRow(icon: Icons.sports_soccer_outlined, text: game.category),
            _InfoRow(
              icon: Icons.calendar_month_outlined,
              text: _formatDate(game.playDate),
            ),
            _InfoRow(
              icon: Icons.schedule_outlined,
              text: '${_formatHour(game.startHour)} WIB',
            ),
            _InfoRow(
              icon: Icons.groups_outlined,
              text: 'Maksimal ${game.maxPlayers} peserta',
            ),
            _InfoRow(
              icon: Icons.payments_outlined,
              text: 'Rp ${formatPrice(game.feePerPerson)} / orang',
            ),
            const SizedBox(height: CourtSpacing.medium),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: joined ? null : () => _joinGame(game),
                child: Text(joined ? 'Sudah Bergabung' : 'Ikut Kegiatan'),
              ),
            ),
          ],
        ),
      ),
    );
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
      'Ags',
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
  });

  final int id;
  final String title;
  final String category;
  final String playDate;
  final int startHour;
  final int maxPlayers;
  final int feePerPerson;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF176B4D)),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
