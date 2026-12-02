import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/achievement_entity.dart';
import 'achievement_badge_card.dart';

/// "N/M earned" header + 2-col grid (`docs/design/README.md` § 11), ordered
/// by `achievement_templates.position`.
class AchievementsGrid extends StatelessWidget {
  const AchievementsGrid({required this.achievements, super.key});

  final List<AchievementEntity> achievements;

  @override
  Widget build(BuildContext context) {
    final earnedCount = achievements.where((a) => a.isEarned).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              context.l10n.profile_achievements.toUpperCase(),
              style: AppTypography.mono.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
            const Spacer(),
            Text(
              context.l10n.profile_achievementsEarned(
                earnedCount,
                achievements.length,
              ),
              style: AppTypography.chipLabel.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.base),
        // Two per row, each row as tall as its taller card (#479): a fixed
        // aspect ratio overflowed a wrapped Russian title on an iPhone SE
        // and left tall empty cards on big phones.
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - AppSpacing.md) / 2;
            Widget card(int index) => index < achievements.length
                ? AchievementBadgeCard(
                    achievement: achievements[index],
                    width: cardWidth,
                  )
                : const SizedBox.shrink();
            return Column(
              children: [
                for (var i = 0; i < achievements.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: card(i)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: card(i + 1)),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
