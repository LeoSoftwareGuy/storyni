import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'director_icon.dart';
import 'director_sent_sheet.dart';

/// "What exactly is sent ›".
class DirectorSentLink extends StatelessWidget {
  const DirectorSentLink({super.key});

  @override
  Widget build(BuildContext context) {
    void open() => DirectorSentSheet.show(context);
    final label = context.l10n.director_sentLink;
    return Semantics(
      button: true,
      label: label,
      onTap: open,
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('director-sent-link'),
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(label, style: AppTypography.directorLink)),
                const SizedBox(width: 6),
                const DirectorIcon(
                  DirectorIconShape.chevron,
                  size: 14,
                  color: AppColors.primaryLight,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
