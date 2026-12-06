import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../wrap_up/presentation/providers/wrap_up_providers.dart';
import '../../../wrap_up/presentation/widgets/film_style_label.dart';
import '../controllers/journal_state.dart';
import 'wrap_up_ask_line.dart';
import 'wrap_up_explainer_card.dart';

/// "To Do" (opens the day's quests — hidden per [JournalState.showsToDo],
/// #164) and "View wrap-up" (the gradient CTA,
/// docs/design/README.md § 8 — re-added now that M4-2 ships a real Wrap-up
/// screen; a #26 commit had previously removed it as a designer
/// miscommunication, before the wrap-up feature existed to link to).
///
/// The wrap-up CTA is gated by [wrapUpAvailability]: hidden while the trip
/// hasn't ended (#103), replaced by the inert locked variant + explainer
/// card once it's ended but under the content minimum
/// (docs/design/M6_MONETIZATION_SPEC.md §6, #140), and the active gradient
/// CTA once both conditions are met.
class JournalActionButtons extends StatelessWidget {
  const JournalActionButtons({
    required this.onToDoTap,
    required this.onViewWrapUpTap,
    required this.state,
    super.key,
  });

  final VoidCallback onToDoTap;
  final VoidCallback onViewWrapUpTap;
  final JournalState state;

  @override
  Widget build(BuildContext context) {
    final availability = state.wrapUpAvailability;
    final showsToDo = state.showsToDo;
    return Column(
      children: [
        if (showsToDo)
          OutlinedButton.icon(
            key: const Key('journal-to-do-action'),
            onPressed: onToDoTap,
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text(context.l10n.journal_toDo),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: AppColors.textSecondary,
              side: const BorderSide(color: AppColors.surfaceBorder),
            ),
          ),
        if (availability == WrapUpAvailability.unlocked) ...[
          if (showsToDo) const SizedBox(height: AppSpacing.sm),
          _WrapUpCta(onTap: onViewWrapUpTap),
          if (!state.trip.isKeptForever)
            _FilmStyleLine(tripId: state.trip.id, vibes: state.trip.vibes),
        ] else if (availability == WrapUpAvailability.locked) ...[
          if (showsToDo) const SizedBox(height: AppSpacing.sm),
          _WrapUpCtaLocked(askLine: wrapUpAskLine(context.l10n, state)),
          _FilmStyleLine(tripId: state.trip.id, vibes: state.trip.vibes),
          const SizedBox(height: 11),
          WrapUpExplainerCard(state: state),
        ],
      ],
    );
  }
}

/// "Film style: Neon Night" (#433): the film the memory's vibes chose —
/// the edge function picks the same one, and the director can't change
/// it. Not shown for a kept film, which keeps whatever it was kept as.
/// Since #507 the draft's stored route names it (a winter film reads its
/// photos); the vibes only until the film is first built.
class _FilmStyleLine extends ConsumerWidget {
  const _FilmStyleLine({required this.tripId, required this.vibes});

  final String tripId;
  final List<String> vibes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final route = ref.watch(storedFilmRouteProvider(tripId)).value;
    final style = filmStyleLabel(l10n, vibes, route: route);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        l10n.journal_filmStyle(style),
        key: const Key('journal-film-style'),
        textAlign: TextAlign.center,
        style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
      ),
    );
  }
}

class _WrapUpCta extends StatelessWidget {
  const _WrapUpCta({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.badgeRadius,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: const BoxDecoration(gradient: AppGradients.primaryCta),
          child: InkWell(
            key: const Key('journal-view-wrap-up-action'),
            onTap: onTap,
            child: Container(
              width: double.infinity,
              height: 48,
              alignment: Alignment.center,
              child: Text(
                '${context.l10n.journal_viewWrapUp} ▸',
                style: AppTypography.buttonLabel.copyWith(
                  color: AppColors.background,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WrapUpCtaLocked extends StatelessWidget {
  const _WrapUpCtaLocked({required this.askLine});

  /// Shown as a tap-feedback toast (spec §6: "surfaces the requirement
  /// toast") — the explainer card beneath is already always visible, so
  /// there's nothing new to reveal; this is just acknowledgement.
  final String? askLine;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('journal-view-wrap-up-locked'),
        borderRadius: AppRadius.badgeRadius,
        onTap: askLine == null ? null : () => _showToast(context, askLine!),
        child: Container(
          width: double.infinity,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceDisabled,
            border: Border.all(color: AppColors.surfaceBorder),
            borderRadius: AppRadius.badgeRadius,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 11,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 6),
              Text(
                context.l10n.journal_viewWrapUp,
                style: AppTypography.buttonLabel.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showToast(BuildContext context, String askLine) {
    showAppSnackbar(context, askLine);
  }
}
