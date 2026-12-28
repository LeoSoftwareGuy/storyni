import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../trip/presentation/widgets/trip_cover_image.dart';
import '../../domain/entities/kept_memory.dart';
import '../kept_memory_labels.dart';

/// The Kept Memory page's cover (#279, #663): eyebrow, title and counts at
/// the bottom left, the page's glass top bar floating over it.
class KeptMemoryHero extends StatelessWidget {
  const KeptMemoryHero({required this.memory, super.key});

  /// Of the screen's height, status bar included. A long name makes the
  /// hero taller, so it never runs under the top bar's buttons.
  static const double heightFactor = .46;
  static const double _topScrimHeight = 140;
  static const double _bottomScrimFactor = .62;

  /// The mono lines' tracking over [AppTypography.eyebrowTracking]'s .14em.
  static const double _kickerTracking = .18 / .14;
  static const double _metaTracking = .16 / .14;

  final KeptMemory memory;

  @override
  Widget build(BuildContext context) {
    final trip = memory.trip;
    final locale = context.l10n.localeName;
    final start = trip.startDate;
    final end = trip.endDate;
    final eyebrow = [
      if (trip.isKeptForever) context.l10n.home_keptForever,
      if (start != null && end != null)
        KeptMemoryLabels.dateRange(start, end, locale),
    ].join(' · ');
    final meta = KeptMemoryLabels.meta(memory, context.l10n);

    return Stack(
      children: [
        Positioned.fill(
          child: TripCoverImage(
            imagePath: trip.coverImagePath,
            // The design's focus, 50 % / 30 %.
            alignment: const Alignment(0, -.4),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: _topScrimHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppGradients.keptMemoryHeroTopScrim,
            ),
          ),
        ),
        Positioned.fill(
          child: FractionallySizedBox(
            alignment: Alignment.bottomCenter,
            heightFactor: _bottomScrimFactor,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppGradients.keptMemoryHeroScrim,
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          constraints: BoxConstraints(
            minHeight: MediaQuery.sizeOf(context).height * heightFactor,
          ),
          padding: EdgeInsets.fromLTRB(
            22,
            GlassTopBar.heightOf(context) + 16,
            22,
            18,
          ),
          alignment: Alignment.bottomLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (eyebrow.isNotEmpty)
                Text(
                  eyebrow.toUpperCase(),
                  style: AppTypography.mono.copyWith(
                    fontSize: 10,
                    letterSpacing:
                        AppTypography.eyebrowTracking(10) * _kickerTracking,
                    color: AppColors.primaryLight,
                  ),
                ),
              // User content — shown exactly as written.
              Text(
                trip.name,
                style: AppTypography.serif(
                  fontSize: 40,
                  height: 1.05,
                  color: AppColors.textPrimary,
                ),
              ),
              if (meta.isNotEmpty)
                Text(
                  meta.toUpperCase(),
                  style: AppTypography.mono.copyWith(
                    fontSize: 10.5,
                    letterSpacing:
                        AppTypography.eyebrowTracking(10.5) * _metaTracking,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
