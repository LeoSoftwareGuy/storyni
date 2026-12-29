import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_scope.dart';
import '../../../../core/widgets/glass/glass_wide_button.dart';

/// "Turn off the Storyni Director?" (#672, STORYNI-DIRECTOR.md §6): two
/// buttons of one size. Only asks: the caller saves the answer.
class DirectorOffDialog extends StatelessWidget {
  const DirectorOffDialog({super.key});

  /// True on Turn off; false on Keep it on or a tap outside.
  static Future<bool> show(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        barrierColor: AppColors.saveSheetScrim,
        builder: (_) => const DirectorOffDialog(),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: GlassScope(
        blur: false,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.buildSkyBottom, AppColors.buildSkyMid],
            ),
            border: Border.all(color: AppColors.directorSheetEdge),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.director_offTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.directorDialogTitle,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.director_offMessage,
                  textAlign: TextAlign.center,
                  style: AppTypography.directorFact.copyWith(
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                GlassWideButton.tinted(
                  key: const Key('director-off-keep'),
                  label: l10n.director_offKeep,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                const SizedBox(height: 8),
                GlassWideButton(
                  key: const Key('director-off-confirm'),
                  label: l10n.director_offTurnOff,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
