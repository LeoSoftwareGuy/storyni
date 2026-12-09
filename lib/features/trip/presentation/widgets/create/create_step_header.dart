import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';

/// A step's mono eyebrow, serif title and optional subtitle (spec § 2).
class CreateStepHeader extends StatelessWidget {
  const CreateStepHeader({
    required this.eyebrow,
    required this.title,
    this.subtitle,
    super.key,
  });

  final String eyebrow;

  /// A plain title, or a rich one when part of it is emphasised.
  final InlineSpan title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: AppTypography.mono.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: 7),
        Text.rich(
          title,
          style: AppTypography.screenTitle.copyWith(fontSize: 26, height: 1.15),
          semanticsLabel: null,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            style: AppTypography.chipLabel.copyWith(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.textMuted,
            ),
          ),
        ],
        const SizedBox(height: 14),
      ],
    );
  }
}
