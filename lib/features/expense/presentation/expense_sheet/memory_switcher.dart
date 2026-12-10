import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/l10n_dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../trip/presentation/widgets/trip_cover_image.dart';
import '../../domain/entities/expense_summary_entity.dart';
import '../widgets/expense_money_format.dart';

/// "Add to which memory?" — the panel over the top of the sheet (#516).
/// Each row: cover, name, a NOW badge while the memory is happening, and its
/// dates and total in mono; the current memory has a check.
class MemorySwitcher extends StatelessWidget {
  const MemorySwitcher({
    required this.trips,
    required this.currentTripId,
    required this.totalsCents,
    required this.now,
    required this.onPick,
    super.key,
  });

  final List<ExpenseSummaryEntity> trips;
  final String currentTripId;

  /// Running totals per memory, in cents (they move as expenses are saved).
  final Map<String, int> totalsCents;
  final DateTime now;
  final ValueChanged<ExpenseSummaryEntity> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = l10n.localeName;
    final dates = L10nDates.monthDay(locale);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 160),
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: Material(
        color: AppColors.sheetRaised,
        elevation: 12,
        shadowColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .5,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                  child: Text(
                    l10n.expense_switcherTitle.toUpperCase(),
                    style: AppTypography.mono,
                  ),
                ),
                for (final trip in trips)
                  _Row(
                    trip: trip,
                    isCurrent: trip.tripId == currentTripId,
                    isNow: trip.isHappeningOn(now),
                    meta: [
                      if (trip.startDate != null && trip.endDate != null)
                        '${dates.format(trip.startDate!)} – '
                            '${dates.format(trip.endDate!)}',
                      formatEuroCents(
                        totalsCents[trip.tripId] ?? trip.totalCents,
                        locale,
                      ),
                    ].join(' · ').toUpperCase(),
                    onTap: () => onPick(trip),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.trip,
    required this.isCurrent,
    required this.isNow,
    required this.meta,
    required this.onTap,
  });

  final ExpenseSummaryEntity trip;
  final bool isCurrent;
  final bool isNow;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isCurrent,
      label: trip.tripName,
      value: meta,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isCurrent
            ? AppColors.tint(AppColors.primary, .14)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          key: Key('expense-switch-${trip.tripId}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: TripCoverImage(imagePath: trip.coverImagePath),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                trip.tripName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyInput,
                              ),
                            ),
                            if (isNow) ...[
                              const SizedBox(width: 7),
                              const _NowBadge(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono,
                        ),
                      ],
                    ),
                  ),
                  if (isCurrent)
                    const Icon(Icons.check, size: 18, color: AppColors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NowBadge extends StatelessWidget {
  const _NowBadge();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.tint(AppColors.primary, .2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          context.l10n.expense_nowBadge.toUpperCase(),
          style: AppTypography.mono.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            fontSize: 8.5,
          ),
        ),
      ),
    );
  }
}
