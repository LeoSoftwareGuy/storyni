import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../journal/presentation/widgets/note_page/hand_drawn_balloon.dart';

/// The once-only card on the second memory's journal (#600, FILM_PASSES.md
/// §8): amber .08 fill, amber .35 border, radius 18, a 28 pt balloon,
/// Fraunces 16, and Got it.
class SecondMemoryNote extends StatelessWidget {
  const SecondMemoryNote({required this.onDismiss, super.key});

  final VoidCallback onDismiss;

  static const _radius = BorderRadius.all(Radius.circular(18));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      key: const Key('second-memory-note'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.base,
        AppSpacing.base,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.tint(AppColors.primary, .08),
        borderRadius: _radius,
        border: Border.all(color: AppColors.tint(AppColors.primary, .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const HandDrawnBalloon(
                asset: JournalDoodleAssets.balloonLarge,
                width: 28,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Text(
                    l10n.journal_secondMemoryNote,
                    style: AppTypography.serif(
                      fontSize: 16,
                      height: 1.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const Key('second-memory-note-got-it'),
              onPressed: onDismiss,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                minimumSize: const Size(44, 44),
              ),
              child: Text(l10n.journal_secondMemoryGotIt),
            ),
          ),
        ],
      ),
    );
  }
}
