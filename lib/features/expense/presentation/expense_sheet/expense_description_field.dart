import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// "What was it? (optional)" — one quiet line (Add expense v2): 44 tall,
/// centred Roboto 16, a 1 px bottom rule that turns primary while focused.
/// Focusing it brings up the phone keyboard in place of the sheet's keypad.
class ExpenseDescriptionField extends StatelessWidget {
  const ExpenseDescriptionField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.semanticLabel,
    required this.onChanged,
    required this.onDone,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String semanticLabel;
  final ValueChanged<String> onChanged;

  /// Keyboard Done / Return.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final isFocused = focusNode.hasFocus;
    return SizedBox(
      height: 44,
      child: Semantics(
        label: semanticLabel,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isFocused
                    ? AppColors.tint(AppColors.primary, .55)
                    : AppColors.hairline,
              ),
            ),
          ),
          child: TextField(
            key: const Key('expense-description'),
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            onSubmitted: (_) => onDone(),
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.done,
            cursorColor: AppColors.primary,
            style: AppTypography.bodyInput.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTypography.bodyInput.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: AppColors.textTertiary,
              ),
              isCollapsed: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
          ),
        ),
      ),
    );
  }
}
