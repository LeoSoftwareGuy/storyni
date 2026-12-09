import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../controllers/create_memory_controller.dart';
import '../vibe_chip_group.dart';
import 'create_step_header.dart';

/// Step 5 — Vibes (optional, at most three).
class CreateVibesStep extends ConsumerWidget {
  const CreateVibesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final draft = ref.watch(createMemoryControllerProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        22,
        AppSpacing.xs + 2,
        22,
        AppSpacing.base,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CreateStepHeader(
            eyebrow: l10n.createMemory_eyebrowVibes,
            title: TextSpan(text: l10n.createMemory_vibesTitle),
            subtitle: l10n.createMemory_vibesSub,
          ),
          VibeChipGroup(
            selected: draft.vibes,
            onToggle: ref
                .read(createMemoryControllerProvider.notifier)
                .toggleVibe,
          ),
        ],
      ),
    );
  }
}
