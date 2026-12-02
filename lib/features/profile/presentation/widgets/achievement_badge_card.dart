import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/shrink_to_floor_text.dart';
import '../../domain/entities/achievement_entity.dart';
import 'achievement_icons.dart';
import 'achievement_text.dart';

/// One achievement tile — filled/earned or dimmed/locked-with-progress
/// (`docs/design/README.md` § 11). Icon per badge comes from
/// [achievementIconFor] (client-side map, no data-model column), tinted by
/// state.
class AchievementBadgeCard extends StatelessWidget {
  const AchievementBadgeCard({
    required this.achievement,
    required this.width,
    super.key,
  });

  final AchievementEntity achievement;

  /// The card's outer width, from the grid: the title fits its longest
  /// word to it without a `LayoutBuilder`, so a row of cards can size to
  /// its taller one (#479).
  final double width;

  static const _padding = AppSpacing.md;
  static const _border = 1.0;

  @override
  Widget build(BuildContext context) {
    final earned = achievement.isEarned;
    return Container(
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: earned
            ? AppColors.surface
            : AppColors.tint(AppColors.surface, .45),
        border: Border.all(
          color: earned
              ? AppColors.tint(AppColors.primary, .28)
              : AppColors.surfaceBorder,
        ),
        borderRadius: AppRadius.cardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: earned
                  ? AppColors.tint(AppColors.primary, .18)
                  : AppColors.tint(AppColors.textTertiary, .12),
              borderRadius: AppRadius.badgeRadius,
            ),
            child: Icon(
              achievementIconFor(achievement.code),
              size: 20,
              color: earned ? AppColors.primary : AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Shrinks so its longest word fits — the card is narrow on an
          // iPhone SE and Russian titles are long (#479).
          ShrinkToFloorText(
            achievementTitle(context.l10n, achievement),
            style: AppTypography.headlineSerif.copyWith(
              fontSize: 15,
              height: 1.2,
              color: earned ? AppColors.textPrimary : AppColors.textTertiary,
            ),
            minFontSize: 11,
            maxLines: 3,
            fitLongestWord: true,
            maxWidth: width - 2 * (_padding + _border),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            achievementDescription(context.l10n, achievement),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(letterSpacing: 0),
          ),
          if (!earned) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppRadius.pillRadius,
              child: SizedBox(
                height: 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: AppColors.surfaceBorder),
                    FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: achievement.progress,
                      child: const ColoredBox(color: AppColors.accentPurple),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              achievementProgress(context.l10n, achievement),
              style: AppTypography.mono,
            ),
          ],
        ],
      ),
    );
  }
}
