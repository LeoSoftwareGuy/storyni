import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../trip/presentation/widgets/trip_cover_image.dart';
import '../../domain/entities/expense_summary_entity.dart';

/// Add expense v2 header: grid 64 · 1fr · 64, 44 tall — **Cancel** left, the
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
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            SizedBox(
              width: 64,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('expense-cancel'),
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                    alignment: AlignmentDirectional.centerStart,
                    foregroundColor: AppColors.textSecondary,
                  ),
                  child: Text(
                    l10n.common_cancel,
                    style: AppTypography.buttonLabel.copyWith(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isEditing)
                    Text(
                      l10n.expense_editExpense.toUpperCase(),
                      style: AppTypography.mono.copyWith(fontSize: 9.5),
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
            const SizedBox(width: 64),
          ],
        ),
      ),
    );
  }
}
