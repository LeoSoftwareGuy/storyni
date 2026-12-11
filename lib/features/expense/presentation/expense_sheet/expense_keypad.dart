import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/expense_amount_input.dart';

/// How long ⌫ is held to clear the whole amount.
const expenseKeypadHoldToClear = Duration(milliseconds: 450);

const _keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', 'del'];

/// The app's own number pad (Add expense v2): 3 × 4 keys with no filled
/// boxes — transparent, r12, a cream .08 pressed state only — 52 tall (44 on
/// a short phone), 2 px apart. The system keyboard never appears for the
/// amount.
class ExpenseKeypad extends StatelessWidget {
  const ExpenseKeypad({
    required this.onKey,
    required this.onClear,
    required this.isCompact,
    super.key,
  });

  /// A short phone (iPhone SE): keys 44 tall instead of 52.
  final bool isCompact;

  /// A digit, `.` or `del` ([ExpenseAmountInput]'s key ids).
  final ValueChanged<String> onKey;

  /// ⌫ held for [expenseKeypadHoldToClear], or the screen reader's
  /// "Clear amount" action.
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: context.l10n.expense_keypadGroup,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < 4; row++) ...[
            if (row > 0) const SizedBox(height: 2),
            Row(
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) const SizedBox(width: 2),
                  Expanded(
                    child: _KeyButton(
                      keyId: _keys[row * 3 + col],
                      height: isCompact ? 44 : 52,
                      onKey: onKey,
                      onClear: onClear,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _KeyButton extends StatefulWidget {
  const _KeyButton({
    required this.keyId,
    required this.height,
    required this.onKey,
    required this.onClear,
  });

  final String keyId;
  final double height;
  final ValueChanged<String> onKey;
  final VoidCallback onClear;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton> {
  Timer? _hold;
  var _held = false;

  bool get _isDelete => widget.keyId == ExpenseAmountInput.delete;

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  void _down() {
    _held = false;
    if (!_isDelete) return;
    _hold = Timer(expenseKeypadHoldToClear, () {
      _held = true;
      widget.onClear();
    });
  }

  void _up() => _hold?.cancel();

  void _tap() {
    // The hold already cleared the amount: its release is not a ⌫.
    if (_held) {
      _held = false;
      return;
    }
    widget.onKey(widget.keyId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = switch (widget.keyId) {
      ExpenseAmountInput.delete => l10n.expense_keyDelete,
      ExpenseAmountInput.point => l10n.expense_keyDecimal,
      final digit => digit,
    };
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: () => widget.onKey(widget.keyId),
      customSemanticsActions: _isDelete
          ? {
              CustomSemanticsAction(label: l10n.expense_clearAmount):
                  widget.onClear,
            }
          : null,
      child: Listener(
        onPointerDown: (_) => _down(),
        onPointerUp: (_) => _up(),
        onPointerCancel: (_) => _up(),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('expense-key-${widget.keyId}'),
            onTap: _tap,
            borderRadius: BorderRadius.circular(12),
            splashColor: Colors.transparent,
            highlightColor: AppColors.tint(AppColors.textPrimary, .08),
            child: SizedBox(
              height: widget.height,
              child: Center(
                child: _isDelete
                    ? const Icon(
                        Icons.backspace_outlined,
                        size: 22,
                        color: AppColors.textSecondary,
                      )
                    : Text(
                        widget.keyId,
                        style: widget.keyId == ExpenseAmountInput.point
                            ? AppTypography.serif(
                                fontSize: 26,
                                color: AppColors.textPrimary,
                              )
                            : AppTypography.serif(
                                fontSize: 26,
                                color: AppColors.textPrimary,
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
