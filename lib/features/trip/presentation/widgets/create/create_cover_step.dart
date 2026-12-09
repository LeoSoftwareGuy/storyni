import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../controllers/create_memory_controller.dart';
import 'cover_grid.dart';
import 'create_step_header.dart';

/// Step 1 — Cover (optional). Skipped, the cover follows the first vibe.
/// The title, then the grid filling the rest of the screen (#529).
class CreateCoverStep extends ConsumerWidget {
  const CreateCoverStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(createMemoryControllerProvider);
    final controller = ref.read(createMemoryControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, AppSpacing.xs + 2, 22, 0),
          child: CreateStepHeader(
            title: TextSpan(text: context.l10n.createMemory_coverTitle),
          ),
        ),
        Expanded(
          child: CoverGrid(
            selectedCoverId: draft.coverId,
            customCoverBytes: draft.customCoverBytes,
            onSelect: controller.selectCover,
            onUploadCustom: (bytes) async => controller.setCustomCover(bytes),
            padding: const EdgeInsets.fromLTRB(22, 0, 22, AppSpacing.base),
          ),
        ),
      ],
    );
  }
}
