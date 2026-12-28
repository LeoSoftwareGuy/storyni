import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../../core/widgets/star_award_toast.dart';
import '../controllers/plan_controller.dart';
import '../controllers/plan_state.dart';
import '../mutations/quest_mutations.dart';
import '../widgets/add_edit_quest_sheet.dart';
import '../widgets/add_quest_row.dart';
import '../widgets/day_navigator.dart';
import '../widgets/manage_memory_sheet.dart';
import '../widgets/plan_header.dart';
import '../widgets/quest_timeline.dart';

class PlanPage extends ConsumerWidget {
  const PlanPage({required this.tripId, super.key});

  final String tripId;

  Future<void> _openManageSheet(BuildContext context, WidgetRef ref) async {
    final deleted = await ManageMemorySheet.show(context, tripId: tripId);
    if (deleted == true && context.mounted) {
      context.goNamed(RouteNames.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<MutationState<dynamic>>(toggleQuestMutation, (
      previous,
      next,
    ) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });

    final planAsync = ref.watch(planControllerProvider(tripId));

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.background50),
        child: SafeArea(
          top: false,
          child: GlassPinnedTopBar(
            bar: GlassTopBar(
              left: GlassIconButton.back(
                semanticLabel: context.l10n.common_back,
                onPressed: () => context.pop(),
              ),
              title: context.l10n.plan_eyebrow,
              right: planAsync.hasValue
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlassIconButton(
                          key: const Key('plan-checklist-action'),
                          icon: const Icon(Icons.checklist_outlined),
                          semanticLabel: context.l10n.home_checklist,
                          onPressed: () => context.pushNamed(
                            RouteNames.tripChecklist,
                            pathParameters: {'tripId': tripId},
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        GlassIconButton.more(
                          key: const Key('plan-manage-action'),
                          semanticLabel: context.l10n.journal_editMemory,
                          onPressed: () => _openManageSheet(context, ref),
                        ),
                      ],
                    )
                  : null,
            ),
            child: planAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorRetryScaffold(
                message: presentationFailureMessage(error, context.l10n),
                onRetry: () => ref.invalidate(planControllerProvider(tripId)),
              ),
              data: (state) => _PlanContent(
                tripId: tripId,
                state: state,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanContent extends ConsumerWidget {
  const _PlanContent({
    required this.tripId,
    required this.state,
  });

  final String tripId;
  final PlanState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentDay = state.questsForCurrentDay;
    final doneCount = currentDay.where((q) => q.isCompleted).length;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.base,
        GlassTopBar.heightOf(context) + AppSpacing.base,
        AppSpacing.base,
        AppSpacing.xxl,
      ),
      children: [
        PlanHeader(
          trip: state.trip,
          currentDayNumber: state.currentDayNumber,
          totalDays: state.totalDays,
        ),
        const SizedBox(height: AppSpacing.base),
        if (!state.hasDateRange)
          const _NoDatesYet()
        else ...[
          Text(
            '${context.l10n.home_questsPlanned(state.totalQuestsPlanned)} · '
            '${context.l10n.plan_daysTotal(state.totalDays)}',
            style: AppTypography.chipLabel.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          DayNavigator(
            currentDate: state.currentDayDate!,
            dayNumber: state.currentDayNumber!,
            totalDays: state.totalDays,
            doneCount: doneCount,
            totalForDay: currentDay.length,
            canGoToPreviousDay: state.canGoToPreviousDay,
            canGoToNextDay: state.canGoToNextDay,
            onPreviousDay: () => ref
                .read(planControllerProvider(tripId).notifier)
                .goToPreviousDay(),
            onNextDay: () =>
                ref.read(planControllerProvider(tripId).notifier).goToNextDay(),
            onSelectDayNumber: (day) => ref
                .read(planControllerProvider(tripId).notifier)
                .goToDayNumber(day),
          ),
          const SizedBox(height: AppSpacing.lg),
          QuestTimeline(
            tripId: tripId,
            quests: currentDay,
            onToggle: (quest) {
              final wasCompleted = quest.isCompleted;
              runToggleQuest(ref: ref, tripId: tripId, quest: quest);
              if (!wasCompleted) {
                showStarToast(context, context.l10n.toast_questDone);
              }
            },
            onEditQuest: (quest) => AddEditQuestSheet.show(
              context,
              tripId: tripId,
              dayDate: state.currentDayDate!,
              quest: quest,
            ),
          ),
          if (state.canAddQuests) ...[
            if (currentDay.isNotEmpty) const SizedBox(height: AppSpacing.sm),
            AddQuestRow(
              dayNumber: state.totalDays == 1 ? null : state.currentDayNumber,
              onTap: () => AddEditQuestSheet.show(
                context,
                tripId: tripId,
                dayDate: state.currentDayDate!,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _NoDatesYet extends StatelessWidget {
  const _NoDatesYet();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
      child: Column(
        children: [
          const Icon(
            Icons.event_busy_outlined,
            color: AppColors.textTertiary,
            size: 40,
          ),
          const SizedBox(height: AppSpacing.base),
          Text(
            context.l10n.plan_noDates,
            textAlign: TextAlign.center,
            style: AppTypography.chipLabel.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
