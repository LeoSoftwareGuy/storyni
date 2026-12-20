import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/show_failure_snackbar.dart';
import '../../data/film_pass_links.dart';
import '../providers/subscription_providers.dart';
import 'film_options_sheet.dart';
import 'plan_card.dart';

/// Profile's YOUR PLAN section (#600, FILM_PASSES.md §7): the plan card
/// from `film_plan()` and a centred "Restore purchases" under it. Replaces
/// the old Subscription section.
class PlanSection extends ConsumerStatefulWidget {
  const PlanSection({super.key});

  @override
  ConsumerState<PlanSection> createState() => _PlanSectionState();
}

class _PlanSectionState extends ConsumerState<PlanSection> {
  bool _restoring = false;

  Future<void> _seeOptions() async {
    final outcome = await FilmOptionsSheet.show(context, fromProfile: true);
    if (outcome != null && mounted) ref.invalidate(filmPlanProvider);
  }

  Future<void> _manage() async {
    await launchUrl(
      FilmPassLinks.manageSubscriptions,
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _restore() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    final result = await ref.read(filmPurchaseRepositoryProvider).restore();
    if (!mounted) return;
    setState(() => _restoring = false);
    result.fold(
      (failure) => showFailureSnackbar(context, failure),
      (r) {
        if (r.found) ref.invalidate(filmPlanProvider);
        showAppSnackbar(
          context,
          r.found
              ? context.l10n.plan_restored
              : context.l10n.filmOptions_restoreNone,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plan = ref.watch(filmPlanProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.plan_sectionLabel.toUpperCase(), style: AppTypography.mono),
        const SizedBox(height: AppSpacing.sm),
        switch (plan) {
          AsyncData(:final value) => PlanCard(
            plan: value,
            onSeeOptions: () => unawaited(_seeOptions()),
            onManage: () => unawaited(_manage()),
          ),
          AsyncError() => _PlanMessage(
            key: const Key('plan-card-error'),
            text: l10n.plan_loadFailed,
            onRetry: () => ref.invalidate(filmPlanProvider),
          ),
          _ => const SizedBox(
            key: Key('plan-card-loading'),
            height: 80,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        },
        Center(
          child: TextButton(
            key: const Key('plan-restore'),
            onPressed: _restoring ? null : _restore,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              minimumSize: const Size(44, 44),
            ),
            child: _restoring
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.filmOptions_restore),
          ),
        ),
      ],
    );
  }
}

class _PlanMessage extends StatelessWidget {
  const _PlanMessage({required this.text, required this.onRetry, super.key});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyEmphasis.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(context.l10n.common_retry),
          ),
        ],
      ),
    );
  }
}
