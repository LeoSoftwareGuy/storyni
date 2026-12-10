import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// "What was it? (optional)" — r14, 44 tall (#516). Its border lights up
/// while a suggestion's text is in it.
class ExpenseDescriptionField extends StatelessWidget {
  const ExpenseDescriptionField({
    required this.controller,
    required this.focusNode,
    required this.isHighlighted,
    required this.hint,
    required this.semanticLabel,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isHighlighted;
  final String hint;
  final String semanticLabel;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: isHighlighted
            ? AppColors.tint(AppColors.primary, .55)
            : AppColors.hairline,
      ),
    );
    return SizedBox(
      height: 44,
      child: Semantics(
        label: semanticLabel,
        child: TextField(
          key: const Key('expense-description'),
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          textInputAction: TextInputAction.done,
          cursorColor: AppColors.primary,
          style: AppTypography.bodyInput,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppColors.tint(AppColors.background, .6),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            border: border,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: const BorderSide(color: AppColors.primaryLight),
            ),
          ),
        ),
      ),
    );
  }
}
