import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_stars_badge.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../providers/bonus_empty_state_providers.dart';
import '../widgets/star_memory_row.dart';

/// "All memories ›" from the Bonus page's star summary (#219): every
/// memory's stars, most first, in the same row style.
class StarsByMemoryPage extends ConsumerWidget {
  const StarsByMemoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(starSummaryProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppGradients.screenGroundRadial(
            AppGradients.groundTopBonusProfile,
          ),
        ),
        child: SafeArea(
          top: false,
          child: GlassPinnedTopBar(
            bar: GlassTopBar(
              left: GlassIconButton.back(
                semanticLabel: context.l10n.common_back,
                onPressed: () => context.pop(),
              ),
              title: context.l10n.stars_allMemoriesTitle,
              right: switch (summaryAsync.value) {
                null => null,
                final summary => GlassStarsBadge(stars: summary.totalStars),
              },
            ),
            child: summaryAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorRetryScaffold(
                message: presentationFailureMessage(error, context.l10n),
                onRetry: () => ref.invalidate(bonusTripCardsProvider),
              ),
              data: (summary) => ListView(
                padding: EdgeInsets.fromLTRB(
                  22,
                  GlassTopBar.heightOf(context) + 20,
                  22,
                  34,
                ),
                children: [
                  for (final m in summary.byMemory) ...[
                    StarMemoryRow(
                      total: m,
                      onTap: m.trip == null
                          ? null
                          : () => context.pushNamed(
                              RouteNames.tripJournal,
                              pathParameters: {'tripId': m.trip!.id},
                            ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
