import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_text_button.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../controllers/expense_compare_controller.dart';
import '../controllers/expense_compare_state.dart';
import '../widgets/expense_compare_table.dart';
import '../widgets/expense_compare_verdict.dart';
import '../widgets/expense_compare_verdict_card.dart';
import '../widgets/expense_summary_tile.dart';

/// "Put two memories' spending side by side." `docs/design/README.md` § 9.
class ExpenseComparePage extends ConsumerWidget {
  const ExpenseComparePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compareAsync = ref.watch(expenseCompareControllerProvider);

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
              title: context.l10n.compare_eyebrow,
              right: switch (compareAsync.value) {
                null => null,
                ExpenseCompareState(hasAnySelection: true) => GlassTextButton(
                  label: context.l10n.common_done,
                  semanticLabel: context.l10n.compare_doneComparing,
                  isPrimary: true,
                  onPressed: ref
                      .read(expenseCompareControllerProvider.notifier)
                      .clearSelection,
                ),
                _ => Text(
                  context.l10n.compare_pickTwo,
                  style: AppTypography.chipLabel.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              },
            ),
            child: compareAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorRetryScaffold(
                message: presentationFailureMessage(error, context.l10n),
                onRetry: () => ref.invalidate(expenseCompareControllerProvider),
              ),
              data: (state) => _CompareContent(state: state),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompareContent extends ConsumerWidget {
  const _CompareContent({required this.state});

  final ExpenseCompareState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(expenseCompareControllerProvider.notifier);
    final a = state.summaryA;
    final b = state.summaryB;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.base,
        GlassTopBar.heightOf(context) + AppSpacing.xl,
        AppSpacing.base,
        AppSpacing.xxl,
      ),
      children: [
        Text(
          context.l10n.compare_titleLead,
          style: AppTypography.screenTitle,
        ),
        Text(
          context.l10n.compare_titleEmphasis,
          style: AppTypography.screenTitle.copyWith(
            fontStyle: FontStyle.italic,
            color: AppColors.primaryLight,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          compareHintLine(context.l10n, state),
          style: AppTypography.chipLabel.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (state.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              context.l10n.compare_needTwo,
              style: AppTypography.chipLabel,
            ),
          )
        else
          for (final summary in state.summaries) ...[
            ExpenseSummaryTile(
              summary: summary,
              maxTotal: state.summaries
                  .map((s) => s.totalAmount)
                  .fold(0.0, (max, v) => v > max ? v : max),
              isSelected:
                  summary.tripId == state.tripAId ||
                  summary.tripId == state.tripBId,
              accentColor: summary.tripId == state.tripBId
                  ? AppColors.accentPurple
                  : AppColors.primary,
              onTap: () => notifier.selectTrip(summary.tripId),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        if (state.pairReady && a != null && b != null) ...[
          const SizedBox(height: AppSpacing.xl),
          if (state.isLoadingPair)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: CircularProgressIndicator(),
              ),
            )
          else ...[
            ExpenseCompareTable(state: state, a: a, b: b),
            const SizedBox(height: AppSpacing.base),
            ExpenseCompareVerdictCard(a: a, b: b),
          ],
        ],
      ],
    );
  }
}
