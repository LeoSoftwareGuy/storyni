import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/inline_placeholder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The save area (Add expense v2). New: a full-width **Save** (50 tall,
/// primary) with a small **Save & add another** text button under it. Edit:
/// a coral **Delete** text button left of **Save changes** — no "add
/// another". Asking to delete swaps the row for an inline confirmation (50
/// tall) — never a system dialog.
class ExpenseActions extends StatelessWidget {
  const ExpenseActions({
    required this.isEditing,
    required this.isSaving,
    required this.isConfirmingDelete,
    required this.deleteName,
    required this.deleteAmount,
    required this.onSave,
    required this.onSaveAndAdd,
    required this.onAskDelete,
    required this.onKeep,
    required this.onDelete,
    super.key,
  });

  final bool isEditing;

  /// A save is running: both Save buttons are disabled (no double insert).
  final bool isSaving;
  final bool isConfirmingDelete;

  /// The row's description (else its category) and amount, for "Delete
  /// Bintang ×2 · € 6.50?".
  final String deleteName;
  final String deleteAmount;
  final VoidCallback onSave;
  final VoidCallback onSaveAndAdd;
  final VoidCallback onAskDelete;
  final VoidCallback onKeep;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (isConfirmingDelete) {
      final parts = splitAroundPlaceholder(
        (name) => l10n.expense_deleteConfirm(name, deleteAmount),
      );
      final body = AppTypography.chipLabel.copyWith(
        fontSize: 12,
        height: 1.35,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w400,
      );
      return Semantics(
        scopesRoute: false,
        explicitChildNodes: true,
        label: l10n.expense_deleteConfirm(deleteName, deleteAmount),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.tint(AppColors.accentCoral, .1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.tint(AppColors.accentCoral, .4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 3, 0),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text.rich(
                        TextSpan(
                          style: body,
                          children: [
                            TextSpan(text: parts.before),
                            TextSpan(
                              text: deleteName,
                              style: body.copyWith(fontWeight: FontWeight.w600),
                            ),
                            TextSpan(text: parts.after),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _SmallButton(
                    key: const Key('expense-delete-keep'),
                    label: l10n.expense_keep,
                    onTap: onKeep,
                  ),
                  const SizedBox(width: 4),
                  _SmallButton(
                    key: const Key('expense-delete-confirm'),
                    label: l10n.common_delete,
                    onTap: onDelete,
                    isFilled: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final save = _BigButton(
      key: const Key('expense-save'),
      label: isEditing ? l10n.expense_saveChanges : l10n.common_save,
      onTap: isSaving ? null : onSave,
      style: _BigStyle.primary,
    );
    if (isEditing) {
      return Row(
        children: [
          _BigButton(
            key: const Key('expense-delete'),
            label: l10n.common_delete,
            onTap: isSaving ? null : onAskDelete,
            style: _BigStyle.danger,
          ),
          const SizedBox(width: 8),
          Expanded(child: save),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: double.infinity, child: save),
        TextButton(
          key: const Key('expense-save-another'),
          onPressed: isSaving ? null : onSaveAndAdd,
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            foregroundColor: AppColors.textSecondary,
          ),
          child: Text(
            l10n.expense_saveAndAddAnother,
            style: AppTypography.chipLabel.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

enum _BigStyle { primary, danger }

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.onTap,
    required this.style,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final _BigStyle style;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    if (style == _BigStyle.danger) {
      return Opacity(
        opacity: disabled ? .55 : 1,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            minimumSize: const Size(64, 50),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            foregroundColor: AppColors.accentCoral,
          ),
          child: Text(
            label,
            maxLines: 1,
            style: AppTypography.buttonLabel.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.accentCoral,
            ),
          ),
        ),
      );
    }
    return Opacity(
      opacity: disabled ? .55 : 1,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50, minWidth: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.buttonLabel.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.background,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.label,
    required this.onTap,
    this.isFilled = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isFilled ? AppColors.accentCoral : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTypography.buttonLabel.copyWith(
                  fontSize: 13,
                  color: isFilled
                      ? AppColors.background
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
