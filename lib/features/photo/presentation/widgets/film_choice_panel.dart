import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

const _segmentDuration = Duration(milliseconds: 150);

/// "▸ IN THE FILM" panel under the photo viewer's photo (#294, #577): a
/// two-option control, "Show in the film" / "Don't show". The viewer passes
/// the current choice and saves the change. #577's photo view replaces this
/// panel with its own `FilmToggle`.
class FilmChoicePanel extends StatelessWidget {
  const FilmChoicePanel({
    required this.inFilm,
    required this.onChanged,
    super.key,
  });

  final bool inFilm;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          key: const Key('film-choice-panel'),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.tint(AppColors.filmBackground, .62),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.tint(AppColors.textOnPhoto, .1),
            ),
          ),
          // The panel claims horizontal drags so the segments are easy to
          // hit; swiping between photos works everywhere else.
          child: GestureDetector(
            onHorizontalDragStart: (_) {},
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '▸ ${l10n.film_inTheFilm}'.toUpperCase(),
                    key: const Key('film-choice-eyebrow'),
                    style: AppTypography.mono.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.tint(AppColors.textOnPhoto, .06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Segment(
                          key: const Key('film-choice-show'),
                          label: l10n.film_choiceShow,
                          isSelected: inFilm,
                          isHide: false,
                          onTap: () {
                            if (!inFilm) onChanged(true);
                          },
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: _Segment(
                          key: const Key('film-choice-hide'),
                          label: l10n.film_choiceHide,
                          isSelected: !inFilm,
                          isHide: true,
                          onTap: () {
                            if (inFilm) onChanged(false);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                // Always reserved, so nothing jumps when it appears.
                SizedBox(
                  height: 16,
                  child: inFilm
                      ? null
                      : Text(
                          l10n.film_choiceHiddenHint,
                          key: const Key('film-choice-hint'),
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                            fontSize: 10.5,
                            letterSpacing: 0,
                            color: AppColors.textTertiary,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.isSelected,
    required this.isHide,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool isSelected;
  final bool isHide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = !isSelected
        ? Colors.transparent
        : isHide
        ? AppColors.tint(AppColors.textSecondary, .22)
        : AppColors.primary;
    final foreground = !isSelected
        ? AppColors.textSecondary
        : isHide
        ? AppColors.textPrimary
        : AppColors.background;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: _segmentDuration,
          constraints: const BoxConstraints(minHeight: 38),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(9),
          ),
          // Never truncates: a long (RU) label shrinks instead.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: AppTypography.chipLabel.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
