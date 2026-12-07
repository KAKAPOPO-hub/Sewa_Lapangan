import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class CourtBrandMark extends StatelessWidget {
  const CourtBrandMark({this.showTagline = false, super.key});

  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: CourtColors.primary,
            borderRadius: BorderRadius.circular(CourtRadius.control),
          ),
          child: const Icon(
            Icons.sports_tennis,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: CourtSpacing.medium),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'COURT',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            if (showTagline)
              Text(
                'Booking lapangan olahraga',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ],
    );
  }
}
