import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_text_button.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../trip/presentation/widgets/trip_cover_image.dart';
import '../../domain/entities/expense_summary_entity.dart';

/// Add expense v2 header, 44 tall — **Cancel** left, the
/// borderless **memory switcher** (22 × 22 cover, name, ▼) in the centre,
/// nothing right. Editing adds a mono `EDIT EXPENSE` label above the
/// switcher, which then shrinks to 32. A drag down closes (asking first when
/// something is typed).
class ExpenseHeader extends StatelessWidget {
  const ExpenseHeader({
    required this.trip,
    required this.isEditing,
    required this.isSwitching,
    required this.onCancel,
    required this.onSwitcherTap,
    required this.onDragDown,
    super.key,
  });

  final ExpenseSummaryEntity? trip;
  final bool isEditing;
  final bool isSwitching;
  final VoidCallback onCancel;
  final VoidCallback onSwitcherTap;
  final Future<void> Function() onDragDown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = trip?.tripName ?? '';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) > 300) unawaited(onDragDown());
      },
      child: GlassBarRow(
        left: GlassTextButton(
          key: const Key('expense-cancel'),
          label: l10n.common_cancel,
          onPressed: onCancel,
        ),
        center: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isEditing)
              // One line beside a wide Cancel, whatever the language.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  l10n.expense_editExpense.toUpperCase(),
                  style: AppTypography.mono.copyWith(fontSize: 9.5),
                ),
              ),
            Semantics(
              button: true,
              expanded: isSwitching,
              label: l10n.expense_memoryChipLabel(name),
              excludeSemantics: true,
              onTap: onSwitcherTap,
              child: InkWell(
                key: const Key('expense-memory-chip'),
                onTap: onSwitcherTap,
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: isEditing ? 32 : 44,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: TripCoverImage(
                            imagePath: trip?.coverImagePath,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.chipLabel.copyWith(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: isSwitching ? .5 : 0,
                        duration: const Duration(milliseconds: 160),
                        child: const Icon(
                          Icons.arrow_drop_down,
                          size: 14,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
