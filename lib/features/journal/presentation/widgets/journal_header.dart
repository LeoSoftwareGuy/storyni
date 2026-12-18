import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Back, mono `JOURNAL` eyebrow, and on the right either a stars badge
/// showing the account's real stars total (Figma "current trip - journal"
/// doesn't show the badge in this frame, but the issue's acceptance criteria
/// calls for it) or, for a past memory whose film isn't kept, a ⋯ edit
/// button in the stars' place (#575, as the Kept Memory page's). Those
/// memories' stars stay on Home's header and the Profile.
class JournalHeader extends StatelessWidget {
  const JournalHeader({
    required this.stars,
    required this.onBack,
    required this.onStarsTap,
    this.onEdit,
    super.key,
  });

  final int stars;
  final VoidCallback onBack;
  final VoidCallback onStarsTap;

  /// Non-null swaps the stars badge for the ⋯ edit button.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _CircleIconButton(icon: Icons.arrow_back, onTap: onBack),
        Expanded(
          child: Center(
            child: Text(
              context.l10n.journal_eyebrow.toUpperCase(),
              style: AppTypography.mono.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        if (onEdit != null)
          _CircleIconButton(
            key: const Key('journal-edit-memory'),
            icon: Icons.more_horiz,
            semanticLabel: context.l10n.journal_editMemory,
            onTap: onEdit!,
          )
        else
          _StarsBadge(stars: stars, onTap: onStarsTap),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    this.semanticLabel,
    super.key,
  });

  final IconData icon;
  final String? semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.surfaceBorder),
          borderRadius: AppRadius.pillRadius,
        ),
        child: Icon(
          icon,
          color: AppColors.textPrimary,
          size: 16,
          semanticLabel: semanticLabel,
        ),
      ),
    );
  }
}

class _StarsBadge extends StatelessWidget {
  const _StarsBadge({required this.stars, required this.onTap});

  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('journal-stars-badge'),
      onTap: onTap,
      borderRadius: AppRadius.pillRadius,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.surfaceBorder),
          borderRadius: AppRadius.pillRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.star_rounded,
              color: AppColors.primary,
              size: 16,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '$stars',
              style: AppTypography.chipLabel.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
