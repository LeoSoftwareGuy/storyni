import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bottom_sheet_chrome.dart';

/// "Keep this film forever?" (#484): keeping makes a film final — its words
/// and style stay; only its title and photos can change later — so the
/// moment is said out loud before it happens. Keep / Not yet.
class KeepFilmConfirmSheet extends StatelessWidget {
  const KeepFilmConfirmSheet({super.key});

  /// `true` when the user chose Keep.
  static Future<bool> show(BuildContext context) async =>
      await showAppBottomSheet<bool>(
        context: context,
        builder: (_) => const KeepFilmConfirmSheet(),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.wrapUp_keepConfirmTitle,
            style: AppTypography.screenTitle.copyWith(fontSize: 21),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.wrapUp_keepConfirmBody,
            style: AppTypography.chipLabel.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            key: const Key('keep-film-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(l10n.wrapUp_keepConfirm),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const Key('keep-film-not-yet'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.wrapUp_notYet),
          ),
        ],
      ),
    );
  }
}
