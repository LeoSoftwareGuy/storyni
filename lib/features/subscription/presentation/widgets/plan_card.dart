import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/l10n_dates.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../journal/presentation/widgets/note_page/hand_drawn_balloon.dart';
import '../../domain/entities/film_plan_entity.dart';
import 'pass_counter.dart';

/// Which plan card shows (#600, FILM_PASSES.md §2 `planCard`).
enum PlanCardState {
  first,
  free,
  passes,
  pro,
  ended;

  static PlanCardState of(FilmPlanEntity plan) => plan.isProActive
      ? pro
      : plan.proEndedAt != null
      ? ended
      : plan.passes > 0
      ? passes
      : !plan.firstFilmUsed
      ? first
      : free;
}

/// Profile · Your plan (#600, FILM_PASSES.md §7): one row, the state's
/// title (Fraunces 21, wraps) and its action. Amber .07 with an amber .30
/// border for First, Passes and Pro; the plain surface for Free and Ended.
class PlanCard extends StatelessWidget {
  const PlanCard({
    required this.plan,
    required this.onSeeOptions,
    required this.onManage,
    super.key,
  });

  final FilmPlanEntity plan;

  /// See options / Buy more: the options sheet from Profile.
  final VoidCallback onSeeOptions;

  /// Pro's Manage subscription: the store's subscriptions page.
  final VoidCallback onManage;

  static const _radius = BorderRadius.all(Radius.circular(20));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = PlanCardState.of(plan);
    final date = L10nDates.dayMonthYear(l10n.localeName);
    final amber = switch (state) {
      PlanCardState.first || PlanCardState.passes || PlanCardState.pro => true,
      PlanCardState.free || PlanCardState.ended => false,
    };
    final title = switch (state) {
      PlanCardState.first => l10n.plan_first,
      PlanCardState.free => l10n.plan_free,
      PlanCardState.passes => l10n.plan_passes(plan.passes),
      PlanCardState.pro =>
        plan.proExpiresAt == null
            ? l10n.filmOptions_proTitle
            : l10n.plan_proRenews(date.format(plan.proExpiresAt!.toLocal())),
      PlanCardState.ended => l10n.plan_endedTitle,
    };
    final action = switch (state) {
      PlanCardState.first => null,
      PlanCardState.free ||
      PlanCardState.ended => (l10n.plan_seeOptions, onSeeOptions),
      PlanCardState.passes => (l10n.plan_buyMore, onSeeOptions),
      PlanCardState.pro => (l10n.plan_manage, onManage),
    };
    final leading = switch (state) {
      PlanCardState.first => const HandDrawnBalloon(
        asset: JournalDoodleAssets.balloonLarge,
        width: 26,
      ),
      PlanCardState.passes when plan.passes <= PassCounter.maxShown =>
        PassCounter(left: plan.passes),
      _ => null,
    };
    return Container(
      key: Key('plan-card-${state.name}'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: amber
            ? AppColors.tint(AppColors.primary, .07)
            : AppColors.surface,
        borderRadius: _radius,
        border: Border.all(
          color: amber
              ? AppColors.tint(AppColors.primary, .30)
              : AppColors.hairline,
        ),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTypography.serif(
                    fontSize: 21,
                    height: 1.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (state == PlanCardState.ended) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.plan_endedSub(date.format(plan.proEndedAt!.toLocal())),
                    style: AppTypography.caption.copyWith(
                      fontSize: 12,
                      letterSpacing: 0,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 14),
            _SecondaryButton(
              key: Key('plan-card-action-${state.name}'),
              label: action.$1,
              onTap: action.$2,
            ),
          ],
        ],
      ),
    );
  }
}

/// See options / Buy more / Manage (§7): 44 tall, padding 0 18, radius 14,
/// amber .14 fill, amber .45 border, amber text, no wrapping.
class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(14));

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.tint(AppColors.primary, .14),
      shape: RoundedRectangleBorder(
        borderRadius: _radius,
        side: BorderSide(color: AppColors.tint(AppColors.primary, .45)),
      ),
      child: InkWell(
        borderRadius: _radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppTypography.buttonLabel.copyWith(
                  fontSize: 13,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
