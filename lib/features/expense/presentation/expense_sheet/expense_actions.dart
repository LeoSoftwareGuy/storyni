import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/inline_placeholder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The bottom action row (#516). New: **Save & add another** (ghost) +
/// **Save** (primary). Edit: **Delete** (coral outline) + **Save changes**.
/// Asking to delete swaps the row for an inline confirmation — never a
/// system dialog.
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
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.tint(AppColors.accentCoral, .4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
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
      );
    }

    final save = Expanded(
      flex: 2,
      child: _BigButton(
        key: const Key('expense-save'),
        label: isEditing ? l10n.expense_saveChanges : l10n.common_save,
        onTap: isSaving ? null : onSave,
        style: _BigStyle.primary,
      ),
    );
    return Row(
      children: [
        if (isEditing)
          _BigButton(
            key: const Key('expense-delete'),
            label: l10n.common_delete,
            onTap: onAskDelete,
            style: _BigStyle.danger,
          )
        else
          Flexible(
            flex: 3,
            child: _BigButton(
              key: const Key('expense-save-another'),
              label: l10n.expense_saveAndAddAnother,
              onTap: isSaving ? null : onSaveAndAdd,
              style: _BigStyle.ghost,
            ),
          ),
        const SizedBox(width: 8),
        save,
      ],
    );
  }
}

enum _BigStyle { primary, ghost, danger }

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
    final (fill, border, ink) = switch (style) {
      _BigStyle.primary => (
        AppColors.primary,
        Colors.transparent,
        AppColors.background,
      ),
      _BigStyle.ghost => (
        AppColors.tint(AppColors.background, .6),
        AppColors.tint(AppColors.textSecondary, .28),
        AppColors.textPrimary,
      ),
      _BigStyle.danger => (
        Colors.transparent,
        AppColors.tint(AppColors.accentCoral, .45),
        AppColors.accentCoral,
      ),
    };
    final disabled = onTap == null;
    return Opacity(
      opacity: disabled ? .55 : 1,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52, minWidth: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.buttonLabel.copyWith(
                    fontSize: style == _BigStyle.primary ? 15 : 13.5,
                    color: ink,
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
