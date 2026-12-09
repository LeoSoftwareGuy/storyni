import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../controllers/day_range.dart';
import '../../controllers/day_range_format.dart';

/// The one Dates field of the journey: mono label with the length on the
/// right, the range in serif, and a hint or error line (spec § 2). It shows
/// the live range while a drag is in progress.
class DatesField extends StatelessWidget {
  const DatesField({
    required this.range,
    required this.pendingStart,
    this.hint,
    this.hintColor,
    this.errorText,
    super.key,
  });

  /// The range to show — the live one while dragging.
  final DayRange? range;

  /// A first tap still waiting for its second.
  final DateTime? pendingStart;
  final String? hint;
  final Color? hintColor;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final r = range;
    final hasValue = r != null;
    final value = r != null
        ? formatRangeFull(locale, r)
        : pendingStart != null
        ? '${formatRangeFull(locale, DayRange(pendingStart!, pendingStart!))} …'
        : l10n.createMemory_datesEmpty;
    final days = r != null ? l10n.createMemory_daysCount(r.lengthInDays) : null;
    final hasError = errorText != null;
    final borderColor = hasError
        ? AppColors.accentCoral
        : hasValue
        ? AppColors.tint(AppColors.primary, .55)
        : AppColors.surfaceBorder;
    final message = errorText ?? hint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          container: true,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.tint(AppColors.surface, .7),
              borderRadius: AppRadius.cardRadius,
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.createMemory_datesLabel.toUpperCase(),
                        style: AppTypography.mono.copyWith(
                          color: hasError
                              ? AppColors.accentCoral
                              : AppColors.textTertiary,
                        ),
                      ),
                    ),
                    if (days != null)
                      Text(
                        days.toUpperCase(),
                        style: AppTypography.mono.copyWith(
                          fontSize: 10,
                          color: AppColors.primaryLight,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: AppTypography.serif(
                    fontSize: 18,
                    color: hasValue || pendingStart != null
                        ? AppColors.textPrimary
                        : AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        // Always one line tall so the calendar below never jumps.
        SizedBox(
          height: 16,
          child: message == null
              ? null
              : Semantics(
                  liveRegion: hasError,
                  child: Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      letterSpacing: 0,
                      color: hasError
                          ? AppColors.accentCoral
                          : (hintColor ?? AppColors.textMuted),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
