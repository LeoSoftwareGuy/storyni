import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'director_icon.dart';

/// A line under the Director's animation: an amber icon and a fact.
class DirectorFact extends StatelessWidget {
  const DirectorFact(this.icon, this.text, {this.isCompact = false, super.key});

  final DirectorIconShape icon;
  final String text;

  /// The sign-up screen on a short phone.
  final bool isCompact;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: DirectorIcon(icon, size: 18, color: AppColors.primaryLight),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Text(
          text,
          style: isCompact
              ? AppTypography.directorFact.copyWith(fontSize: 12.5)
              : AppTypography.directorFact,
        ),
      ),
    ],
  );
}
