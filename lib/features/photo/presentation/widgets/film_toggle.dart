import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

const _segmentDuration = Duration(milliseconds: 180);

/// "Show in the film" / "Don't show" (#577, spec §1 `FilmToggle`): a
/// two-option radio group, saved by the caller at once. Under it a helper
/// line explains a photo that isn't shown; its 18 px is always reserved, so
/// nothing jumps.
class FilmToggle extends StatelessWidget {
  const FilmToggle({
    required this.inFilm,
    required this.onChanged,
    super.key,
  });

  final bool inFilm;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      container: true,
      label: l10n.photoView_filmGroup,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const Key('film-toggle'),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _Segment(
                    key: const Key('film-toggle-show'),
                    label: l10n.film_choiceShow,
                    icon: Icons.check_rounded,
                    isSelected: inFilm,
                    isHide: false,
                    onTap: () => _choose(true),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _Segment(
                    key: const Key('film-toggle-hide'),
                    label: l10n.film_choiceHide,
                    icon: Icons.visibility_off_outlined,
                    isSelected: !inFilm,
                    isHide: true,
                    onTap: () => _choose(false),
                  ),
                ),
              ],
            ),
          ),
          // A polite live region (spec §2); always reserved.
          SizedBox(
            height: 18,
            child: Semantics(
              liveRegion: true,
              child: inFilm
                  ? null
                  : Center(
                      child: Text(
                        l10n.film_choiceHiddenHint,
                        key: const Key('film-toggle-hint'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11,
                          letterSpacing: 0,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _choose(bool value) {
    if (value == inFilm) return;
    // Fire-and-forget: a missing haptic engine must never block the save.
    HapticFeedback.lightImpact();
    onChanged(value);
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isHide,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isHide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = !isSelected
        ? Colors.transparent
        : isHide
        ? AppColors.tint(AppColors.textPrimary, .12)
        : AppColors.primary;
    final foreground = !isSelected
        ? AppColors.textMuted
        : isHide
        ? AppColors.textPrimary
        : AppColors.background;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: _segmentDuration,
          height: 44,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          // A long (RU) label shrinks instead of truncating.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected) ...[
                  Icon(icon, size: 16, color: foreground),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  maxLines: 1,
                  style: AppTypography.chipLabel.copyWith(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: foreground,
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
