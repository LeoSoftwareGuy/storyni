import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../trip/presentation/widgets/vibe_chip_group.dart';
import '../../../wrap_up/domain/film_template.dart';
import '../../../wrap_up/presentation/providers/wrap_up_providers.dart';
import '../../../wrap_up/presentation/widgets/film_style_label.dart';
import '../controllers/plan_controller.dart';
import '../mutations/manage_memory_mutations.dart';

/// The edit sheet's vibes (#484): the same chips as Create memory (at most
/// 3, #432). Once they differ from the saved ones a "Save vibes" button
/// appears, and when the change switches the memory's film the sheet says
/// so — "Film style: Sky Story → Neon Night". Not shown for a kept film.
class EditMemoryVibesSection extends ConsumerStatefulWidget {
  const EditMemoryVibesSection({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<EditMemoryVibesSection> createState() =>
      _EditMemoryVibesSectionState();
}

class _EditMemoryVibesSectionState
    extends ConsumerState<EditMemoryVibesSection> {
  /// Null = the saved vibes, until the user taps a chip.
  Set<String>? _picked;

  void _toggle(Set<String> current, String vibe) => setState(() {
    final next = {...current};
    if (!next.remove(vibe)) next.add(vibe);
    _picked = next;
  });

  Future<void> _save(Set<String> vibes) async {
    try {
      await runChangeVibes(
        ref: ref,
        tripId: widget.tripId,
        // In the chips' order, as Create memory saves them.
        vibes: [
          for (final v in kTripVibes)
            if (vibes.contains(v)) v,
          // An older memory's vibe outside the list stays.
          for (final v in vibes)
            if (!kTripVibes.contains(v)) v,
        ],
      );
    } catch (_) {
      // Surfaced via the Manage sheet's mutation error listener.
      return;
    }
    if (mounted) setState(() => _picked = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = {
      ...?ref.watch(planControllerProvider(widget.tripId)).value?.trip.vibes,
    };
    final picked = _picked ?? saved;
    final isDirty = picked.length != saved.length || !picked.containsAll(saved);
    // The film now: its stored route (#507); new vibes are routed again,
    // by the vibe rules.
    final route = ref.watch(storedFilmRouteProvider(widget.tripId)).value;
    final from = FilmTemplate.playedForRoute(route, saved);
    final to = isDirty ? FilmTemplate.playedFor(picked) : from;
    final isSaving = ref.watch(changeVibesMutation) is MutationPending;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VibeChipGroup(
          selected: picked,
          onToggle: (vibe) => _toggle(picked, vibe),
        ),
        if (isDirty) ...[
          if (from != to) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.manage_filmStyleChange(
                filmTemplateLabel(l10n, from),
                filmTemplateLabel(l10n, to),
              ),
              key: const Key('manage-film-style-change'),
              style: AppTypography.caption.copyWith(
                letterSpacing: 0,
                color: AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          ElevatedButton(
            key: const Key('manage-save-vibes'),
            onPressed: isSaving ? null : () => _save(picked),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.manage_saveVibes),
          ),
        ],
      ],
    );
  }
}
