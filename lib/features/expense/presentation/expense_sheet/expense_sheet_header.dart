import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// Cancel · mono `NEW EXPENSE` (or `EDIT EXPENSE`) · a coral trash icon on
/// an edit (#516). A drag down on it closes the sheet — and asks first when
/// something is typed.
class ExpenseSheetHeader extends StatelessWidget {
  const ExpenseSheetHeader({
    required this.title,
    required this.showDelete,
    required this.onCancel,
    required this.onDelete,
    required this.onDragDown,
    super.key,
  });

  final String title;
  final bool showDelete;
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final Future<void> Function() onDragDown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) > 300) unawaited(onDragDown());
      },
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const Key('expense-cancel'),
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    foregroundColor: AppColors.textSecondary,
                  ),
                  child: Text(
                    l10n.common_cancel,
                    style: AppTypography.buttonLabel.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            Text(title.toUpperCase(), style: AppTypography.mono),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: showDelete
                    ? IconButton(
                        key: const Key('expense-trash'),
                        tooltip: l10n.expense_deleteExpenseSemantic,
                        onPressed: onDelete,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: AppColors.accentCoral,
                        ),
                      )
                    : const SizedBox(width: 44),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
