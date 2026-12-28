import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../../core/widgets/star_award_toast.dart';
import '../../../notifications/presentation/widgets/notification_permission_prompt.dart';
import '../../../photo/domain/entities/photo_entity.dart';
import '../../../photo/presentation/widgets/add_photo_sheet.dart';
import '../controllers/bonus_tray_controller.dart';
import '../controllers/bonus_tray_state.dart';
import '../mutations/bonus_task_mutations.dart';
import '../widgets/bonus_completed_row.dart';
import '../widgets/bonus_earned_banner.dart';
import '../widgets/bonus_task_popup_sheet.dart';
import '../widgets/bonus_task_tile.dart';
import '../widgets/stretch_offer_card.dart';

class BonusTasksPage extends ConsumerWidget {
  const BonusTasksPage({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<MutationState<dynamic>>(completeBonusTaskMutation, (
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
    ref.listen<MutationState<dynamic>>(claimStretchTaskMutation, (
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

    final trayAsync = ref.watch(bonusTrayControllerProvider(tripId));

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
              title: context.l10n.bonus_eyebrow,
            ),
            child: trayAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorRetryScaffold(
                message: presentationFailureMessage(error, context.l10n),
                onRetry: () =>
                    ref.invalidate(bonusTrayControllerProvider(tripId)),
              ),
              data: (state) => _BonusTrayContent(tripId: tripId, state: state),
            ),
          ),
        ),
      ),
    );
  }
}

class _BonusTrayContent extends ConsumerWidget {
  const _BonusTrayContent({required this.tripId, required this.state});

  final String tripId;
  final BonusTrayState state;

  Future<void> _openTask(
    BuildContext context,
    WidgetRef ref,
    BonusTrayTask task,
  ) async {
    final wantsCamera = await BonusTaskPopupSheet.show(context, task: task);
    if (wantsCamera != true || !context.mounted) return;

    await AddPhotoSheet.show(
      context,
      tripId: tripId,
      dayDate: task.assignment.dayDate,
      onSaved: (PhotoEntity photo) async {
        try {
          await runCompleteBonusTask(
            ref: ref,
            tripId: tripId,
            assignmentId: task.assignment.id,
            photoId: photo.id,
          );
        } catch (_) {
          return;
        }
        if (!context.mounted) return;
        showStarToast(
          context,
          context.l10n.toast_dareDone(task.template.points),
        );
        // Fallback moment for the notification rationale — it's normally
        // shown at memory creation (#307). No-ops after the first time.
        await NotificationPermissionPrompt.maybeShow(context, ref);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stretchOffer = state.stretchOffer;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.base,
        GlassTopBar.heightOf(context) + AppSpacing.xl,
        AppSpacing.base,
        AppSpacing.xxl,
      ),
      children: [
        if (state.bothDailiesDone)
          BonusEarnedBanner(starsEarnedToday: state.starsEarnedToday)
        else
          for (final task in state.dailyTasks) ...[
            BonusTaskTile(
              task: task,
              onTap: () => _openTask(context, ref, task),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        if (state.claimedStretchToday case final claimed?) ...[
          const SizedBox(height: AppSpacing.sm),
          BonusTaskTile(
            task: claimed,
            onTap: () => _openTask(context, ref, claimed),
          ),
        ] else if (stretchOffer != null) ...[
          const SizedBox(height: AppSpacing.base),
          StretchOfferCard(
            template: stretchOffer,
            onClaim: () async {
              try {
                await runClaimStretchTask(
                  ref: ref,
                  tripId: tripId,
                  dayDate: state.today,
                  templateId: stretchOffer.id,
                );
              } catch (_) {
                return;
              }
            },
          ),
        ],
        if (state.activeStreakSaver case final streakSaver?) ...[
          const SizedBox(height: AppSpacing.base),
          Text(
            context.l10n.bonus_streakSaverHeader.toUpperCase(),
            style: AppTypography.mono.copyWith(color: AppColors.accentCoral),
          ),
          const SizedBox(height: AppSpacing.sm),
          BonusTaskTile(
            task: streakSaver,
            onTap: () => _openTask(context, ref, streakSaver),
          ),
        ],
        if (state.completedHistory.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            context.l10n.bonus_completed.toUpperCase(),
            style: AppTypography.mono.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final task in state.completedHistory)
            BonusCompletedRow(
              task: task,
              dayIndex: state.dayIndexFor(task.assignment.dayDate),
            ),
        ],
      ],
    );
  }
}
