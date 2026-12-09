import 'package:flutter/material.dart';

import '../../../../../core/theme/app_typography.dart';

/// A step's serif title — the only words a step shows above its input
/// (#529: no eyebrow, no subtitle).
class CreateStepHeader extends StatelessWidget {
  const CreateStepHeader({required this.title, super.key});

  /// A plain title, or a rich one when part of it is emphasised.
  final InlineSpan title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        header: true,
        child: Text.rich(
          title,
          style: AppTypography.screenTitle.copyWith(fontSize: 26, height: 1.15),
        ),
      ),
    );
  }
}
