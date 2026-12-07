import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum CourtStatusTone { success, warning, error, neutral }

class CourtStatusBadge extends StatelessWidget {
  const CourtStatusBadge({
    required this.label,
    required this.icon,
    this.tone = CourtStatusTone.neutral,
    super.key,
  });

  final String label;
  final IconData icon;
  final CourtStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      CourtStatusTone.success => (
        CourtColors.successSurface,
        CourtColors.success,
      ),
      CourtStatusTone.warning => (
        CourtColors.warningSurface,
        CourtColors.warning,
      ),
      CourtStatusTone.error => (CourtColors.errorSurface, CourtColors.error),
      CourtStatusTone.neutral => (
        CourtColors.surfaceMuted,
        CourtColors.secondaryText,
      ),
    };

    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(CourtRadius.small),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
