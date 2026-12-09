import 'package:flutter/material.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../controllers/create_memory_state.dart';

/// Back (hidden on step 1) and the primary button: "Skip this step" while
/// an optional step is empty, "Next →" otherwise, "Create memory" last.
class CreateFooter extends StatelessWidget {
  const CreateFooter({
    required this.draft,
    required this.isLoading,
    required this.onBack,
    required this.onPrimary,
    super.key,
  });

  final CreateMemoryState draft;
  final bool isLoading;
  final VoidCallback onBack;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isLast = draft.step == CreateStep.vibes;
    final isSkip = draft.isSkip;
    final label = isLast
        ? l10n.trip_createCta
        : isSkip
        ? l10n.createMemory_skip
        : l10n.createMemory_next;

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          if (draft.step != CreateStep.cover) ...[
            Semantics(
              key: const Key('create-back'),
              button: true,
              label: l10n.common_back,
              excludeSemantics: true,
              child: InkWell(
                onTap: isLoading ? null : onBack,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 54,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.surfaceBorder),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: SizedBox(
              height: 52,
              child: isSkip && !isLast
                  ? OutlinedButton(
                      key: const Key('create-primary'),
                      onPressed: isLoading ? null : onPrimary,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.surfaceBorder),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.cardRadius,
                        ),
                      ),
                      child: Text(label, style: AppTypography.buttonLabel),
                    )
                  : ElevatedButton(
                      key: const Key('create-primary'),
                      onPressed: isLoading ? null : onPrimary,
                      style: ElevatedButton.styleFrom(
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.cardRadius,
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(label),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
