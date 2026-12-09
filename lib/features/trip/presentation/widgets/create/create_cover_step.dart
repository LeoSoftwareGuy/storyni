import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../controllers/create_memory_controller.dart';
import '../cover_picker.dart';
import 'create_step_header.dart';

/// Step 1 — Cover (optional). Skipped, the cover follows the first vibe.
class CreateCoverStep extends ConsumerWidget {
  const CreateCoverStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final draft = ref.watch(createMemoryControllerProvider);
    final controller = ref.read(createMemoryControllerProvider.notifier);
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
            eyebrow: l10n.createMemory_eyebrowCover,
            title: TextSpan(text: l10n.createMemory_coverTitle),
            subtitle: l10n.createMemory_coverSub,
          ),
          CoverPicker(
            selectedCoverId: draft.coverId,
            selectedVibes: draft.vibes,
            customCoverBytes: draft.customCoverBytes,
            onSelect: controller.selectCover,
            onUploadCustom: (bytes) async => controller.setCustomCover(bytes),
          ),
        ],
      ),
    );
  }
}
