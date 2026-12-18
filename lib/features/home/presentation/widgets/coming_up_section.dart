import 'package:flutter/material.dart';

import 'memories_grid_section.dart';
import 'new_card_landing.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/photo_scrim.dart';
import '../../../trip/domain/entities/trip_card_entity.dart';
import '../../../trip/presentation/widgets/trip_cover_image.dart';
import 'trip_card_pill.dart';
import 'trip_date_format.dart';

/// "Coming up" horizontal row: remaining current/upcoming trips (the hero
/// trip is shown separately). The whole card taps into Plan for that memory.
/// `docs/design/README.md` § 3. Callers only render this when [trips] is
/// non-empty (#111) — the nav bar's FAB is the only add affordance otherwise.
class ComingUpSection extends StatelessWidget {
  const ComingUpSection({
    required this.trips,
    required this.onTripTap,
    required this.onTripLongPress,
    super.key,
  });

  final List<TripCardEntity> trips;
  final ValueChanged<TripCardEntity> onTripTap;
  // Opens the Manage-memory sheet for that trip (issue #115).
  final ValueChanged<TripCardEntity> onTripLongPress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.home_comingUp.toUpperCase(),
          style: AppTypography.mono.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(height: AppSpacing.base),
        // The same tile as the grids' (#573): half the page wide.
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - memoryGridGap) / 2;
            return SizedBox(
              height: tileWidth / memoryTileAspectRatio,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: trips.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: memoryGridGap),
                itemBuilder: (context, index) {
                  final trip = trips[index];
                  return NewCardLanding(
                    tripId: trip.id,
                    child: _UpcomingListCard(
                      width: tileWidth,
                      trip: trip,
                      onTap: () => onTripTap(trip),
                      onLongPress: () => onTripLongPress(trip),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

class _UpcomingListCard extends StatelessWidget {
  const _UpcomingListCard({
    required this.width,
    required this.trip,
    required this.onTap,
    required this.onLongPress,
  });

  final double width;
  final TripCardEntity trip;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final questCount = trip.questCount;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: AppRadius.mediaRadius,
      child: Container(
        width: width,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: AppRadius.mediaRadius,
          border: Border.all(color: AppColors.surfaceBorder),
        ),
        child: PhotoScrim(
          image: TripCoverImage(imagePath: trip.coverImagePath),
          child: Stack(
            children: [
              if (trip.startDate != null)
                Positioned(
                  top: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: TripCardPill(
                    color: AppColors.primary,
                    child: Text(
                      tripCountdownLabel(context.l10n, trip.startDate!),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.background,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.screenTitle.copyWith(
                          fontSize: 16,
                          color: AppColors.textOnPhoto,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        tripDateRangeLabel(
                          context.l10n,
                          trip.startDate,
                          trip.endDate,
                        ),
                        style: AppTypography.mono.copyWith(
                          color: AppColors.textOnPhotoMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              questCount > 0
                                  ? context.l10n.home_questsPlanned(questCount)
                                  : context.l10n.home_nothingPlanned,
                              // UI label: wraps, never an ellipsis (spec 4t).
                              style: AppTypography.chipLabel.copyWith(
                                color: questCount > 0
                                    ? AppColors.primary
                                    : AppColors.textOnPhotoMuted,
                                fontWeight: FontWeight.w600,
                                fontSize: 9.5,
                              ),
                            ),
                          ),
                          Text(
                            context.l10n.home_planArrow,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textOnPhotoMuted,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
