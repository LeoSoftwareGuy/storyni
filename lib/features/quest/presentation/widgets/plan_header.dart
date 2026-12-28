import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/photo_scrim.dart';
import '../../../trip/domain/entities/trip_card_entity.dart';
import 'plan_images.dart';
import 'trip_date_range_mono.dart';

/// The trip name and the cover banner, under the page's glass top bar.
/// `docs/design/README.md` § 5.
class PlanHeader extends StatelessWidget {
  const PlanHeader({
    required this.trip,
    required this.currentDayNumber,
    required this.totalDays,
    super.key,
  });

  final TripCardEntity trip;
  final int? currentDayNumber;
  final int totalDays;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          trip.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.screenTitle.copyWith(fontSize: 27),
        ),
        const SizedBox(height: AppSpacing.base),
        Container(
          height: 118,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: AppRadius.mediaRadius,
            border: Border.all(color: AppColors.surfaceBorder),
          ),
          child: PhotoScrim(
            image: Image.asset(
              PlanImages.banner,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tripDateRangeMono(
                            context.l10n,
                            trip.startDate,
                            trip.endDate,
                          ),
                          style: AppTypography.mono.copyWith(
                            color: AppColors.primaryLight,
                          ),
                        ),
                        if (trip.destination != null)
                          Text(
                            trip.destination!,
                            style: AppTypography.screenTitle.copyWith(
                              fontSize: 16,
                              color: AppColors.textOnPhoto,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // "Day 1 of 1" says nothing for a single-day memory (#186).
                  if (currentDayNumber != null && totalDays > 1)
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tint(AppColors.background, .62),
                          borderRadius: AppRadius.pillRadius,
                        ),
                        child: Text(
                          context.l10n.common_dayOf(
                            currentDayNumber!,
                            totalDays,
                          ),
                          style: AppTypography.chipLabel.copyWith(
                            color: AppColors.textOnPhoto,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
