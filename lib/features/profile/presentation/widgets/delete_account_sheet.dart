import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/failure_message.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bottom_sheet_chrome.dart';
import '../../../auth/presentation/mutations/auth_mutations.dart';
import '../../../subscription/data/film_pass_links.dart';

/// Delete account (#656): what goes, that unused Film passes are lost, that
/// Pro is billed by Apple (with the App Store's subscriptions link), and a
/// red Delete forever. While deleting it can't be closed; a failure shows a
/// line and Delete forever tries again. Once deleted the app is signed out
/// and the router shows the landing screen.
class DeleteAccountSheet extends ConsumerStatefulWidget {
  const DeleteAccountSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const DeleteAccountSheet(),
    );
  }

  @override
  ConsumerState<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<DeleteAccountSheet> {
  bool _deleting = false;
  String? _error;

  Future<void> _delete() async {
    if (_deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      final deleted = await runDeleteAccount(ref: ref);
      if (!mounted) return;
      if (deleted) {
        // Deleting signs out first, so the router has usually replaced
        // Profile (and this sheet with it) by the guest landing screen
        // already: a pop now would take that screen away and leave nothing
        // (#660). Close only a sheet that's still on top.
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          Navigator.of(context).pop();
        }
        return;
      }
      // An Apple user closed the Apple sheet: nothing was deleted.
      setState(() => _deleting = false);
    } catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      final failure = e is PresentationFailureException ? e.failure : null;
      setState(() {
        _deleting = false;
        _error = failure is NetworkFailure
            ? presentationFailureMessage(e, l10n)
            : l10n.deleteAccount_failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppTypography.bodyEmphasis.copyWith(
      color: AppColors.textMuted,
      fontWeight: FontWeight.w400,
    );
    return PopScope(
      canPop: !_deleting,
      child: BottomSheetChrome(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.base,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.deleteAccount_title,
                  style: AppTypography.displaySerif,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.deleteAccount_body, style: muted),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.deleteAccount_passes,
                  style: AppTypography.bodyEmphasis.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.deleteAccount_pro, style: muted),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    key: const Key('delete-account-manage'),
                    onPressed: () => launchUrl(
                      FilmPassLinks.manageSubscriptions,
                      mode: LaunchMode.externalApplication,
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: AppColors.textPrimary,
                    ),
                    child: Text(l10n.plan_manage),
                  ),
                ),
                if (_error case final error?) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    error,
                    key: const Key('delete-account-error'),
                    style: AppTypography.bodyEmphasis.copyWith(
                      color: AppColors.dangerText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  key: const Key('delete-account-confirm'),
                  onPressed: _deleting ? null : _delete,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.textPrimary,
                    disabledBackgroundColor: AppColors.danger.withValues(
                      alpha: .6,
                    ),
                    disabledForegroundColor: AppColors.textPrimary,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: _deleting
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(l10n.deleteAccount_deleting),
                          ],
                        )
                      : Text(l10n.deleteAccount_confirm),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  key: const Key('delete-account-cancel'),
                  onPressed: _deleting
                      ? null
                      : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.hairline),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(l10n.common_cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
