import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/l10n_dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/sky_time_picker/period_labels.dart';
import '../../../../core/widgets/sky_time_picker/time_minutes.dart';
import '../../domain/entities/photo_entity.dart';

/// The photo view's time row (#577, spec §1 `PhotoTimeRow`): a 52 px
/// button with the photo's time, its part of the day and its date. Tapping
/// opens the shared time picker (#515); the caller does that.
class PhotoTimeRow extends StatelessWidget {
  const PhotoTimeRow({
    required this.photo,
    required this.use24h,
    required this.onTap,
    super.key,
  });

  final PhotoEntity photo;
  final bool use24h;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final local = photo.localTime;
    // A photo not taken on its day has no time (#483).
    final isAddedLater = photo.isAddedLater;
    final time = isAddedLater
        ? l10n.photo_addedLater
        : L10nDates.clock(l10n.localeName, use24h: use24h).format(local);
    final period = isAddedLater
        ? null
        : periodLabel(
            l10n,
            periodOf(local.hour * 60 + local.minute),
          );
    final date = photo.dayDate == null
        ? ''
        : L10nDates.weekdayDayMonth(l10n.localeName).format(photo.dayDate!);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: l10n.photoView_timeLabel(time, period ?? ''),
      onTap: onTap,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.hairline),
        ),
        child: InkWell(
          key: const Key('photo-time-row'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: time,
                            style: AppTypography.serif(
                              fontSize: 20,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (period != null)
                            TextSpan(
                              text: ' · $period',
                              style: AppTypography.chipLabel.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                      key: const Key('photo-time-row-time'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Spacer(),
                  if (date.isNotEmpty)
                    Text(
                      date.toUpperCase(),
                      key: const Key('photo-time-row-date'),
                      style: AppTypography.mono.copyWith(
                        fontSize: 10.5,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: AppColors.primaryLight,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
