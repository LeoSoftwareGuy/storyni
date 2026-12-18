import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../wrap_up/presentation/providers/wrap_up_providers.dart';
import '../../../wrap_up/presentation/widgets/film_style_label.dart';
import '../controllers/journal_state.dart';
import 'wrap_up_explainer_card.dart';

/// "To Do" (opens the day's quests — hidden per [JournalState.showsToDo],
/// #164), the film's style line and, under the content minimum, the explainer
/// card (docs/design/M6_MONETIZATION_SPEC.md §6, #140). The "View wrap-up ▸"
/// button is gone since #577: the capture bar's Film action opens the film.
class JournalActionButtons extends StatelessWidget {
  const JournalActionButtons({
    required this.onToDoTap,
    required this.state,
    super.key,
  });

  final VoidCallback onToDoTap;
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
          if (!state.trip.isKeptForever)
            _FilmStyleLine(tripId: state.trip.id, vibes: state.trip.vibes),
        ] else if (availability == WrapUpAvailability.locked) ...[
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
