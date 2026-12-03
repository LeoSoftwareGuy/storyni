import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The auth screens' two-line serif title: a plain lead line and an italic,
/// primary-tinted emphasis line ("Begin your / collection.").
class AuthTitle extends StatelessWidget {
  const AuthTitle({required this.lead, required this.emphasis, super.key});

  final String lead;
  final String emphasis;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.screenTitle.copyWith(
      fontSize: 32,
      height: 1.15,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(lead, style: style),
        Text(
          emphasis,
          style: style.copyWith(
            fontStyle: FontStyle.italic,
            color: AppColors.primaryLight,
          ),
        ),
      ],
    );
  }
}
