import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// One option on the options sheet (#600, FILM_PASSES.md §5): a radio, the
/// title over its line, and the badge, price and unit on the right.
/// Selected: amber fill and border, a filled radio with ✓, the price in
/// amber. Badges never glow or animate.
class FilmOptionCard extends StatelessWidget {
  const FilmOptionCard({
    required this.title,
    required this.line,
    required this.price,
    required this.selected,
    required this.onTap,
    this.badge,
    this.unit,
    this.dimmed = false,
    super.key,
  });

  final String title;
  final String line;
  final String price;
  final String? badge;
  final String? unit;
  final bool selected;

  /// Another option is being bought: this one waits at 45 %.
  final bool dimmed;
  final VoidCallback? onTap;

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    return Opacity(
      opacity: dimmed ? .45 : 1,
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected
              ? AppColors.tint(AppColors.primary, .10)
              : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: _radius,
            side: BorderSide(
              width: 1.5,
              color: selected
                  ? AppColors.tint(AppColors.primary, .65)
                  : AppColors.surfaceBorder,
            ),
          ),
          child: InkWell(
            borderRadius: _radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: compact
                    ? const EdgeInsets.symmetric(horizontal: 14, vertical: 11)
                    : const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: [
                    _Radio(selected: selected),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: AppTypography.bodyEmphasis.copyWith(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            line,
                            style: AppTypography.caption.copyWith(
                              fontSize: 12,
                              letterSpacing: 0,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (badge != null)
                          Text(
                            badge!,
                            style: AppTypography.mono.copyWith(
                              fontSize: 9,
                              color: AppColors.primary,
                            ),
                          ),
                        Text(
                          price,
                          style: AppTypography.serif(
                            fontSize: 20,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                        if (unit != null)
                          Text(
                            unit!,
                            style: AppTypography.caption.copyWith(
                              fontSize: 11,
                              letterSpacing: 0,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.primary : null,
        border: Border.all(
          width: 1.5,
          color: selected ? AppColors.primary : AppColors.textTertiary,
        ),
      ),
      child: selected
          ? const Icon(Icons.check, size: 14, color: AppColors.background)
          : null,
    );
  }
}
