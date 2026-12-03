import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/l10n/inline_placeholder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// "Check your email" after a password reset request (#485). Worded "if an
/// account exists", and shown for every address, so it never reveals which
/// emails have accounts. Calm like [ConfirmEmailCard].
class ResetLinkSentCard extends StatelessWidget {
  const ResetLinkSentCard({
    required this.email,
    required this.onBackToLogin,
    required this.onUseDifferentEmail,
    super.key,
  });

  final String email;
  final VoidCallback onBackToLogin;
  final VoidCallback onUseDifferentEmail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sent = splitAroundPlaceholder(
      (email) => l10n.auth_resetLinkSent(email),
    );
    final bodyStyle = AppTypography.chipLabel.copyWith(
      color: AppColors.textSecondary,
      height: 1.5,
    );

    return Container(
      key: const Key('reset-link-sent-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.tint(AppColors.success, .15),
              borderRadius: AppRadius.badgeRadius,
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              size: 22,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          Text(l10n.auth_checkEmail, style: AppTypography.headlineSerif),
          const SizedBox(height: AppSpacing.sm),
          Text.rich(
            TextSpan(
              style: bodyStyle,
              children: [
                TextSpan(text: sent.before),
                TextSpan(
                  text: email,
                  style: bodyStyle.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(text: sent.after),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onBackToLogin,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(l10n.auth_backToLogin),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: onUseDifferentEmail,
            child: Text(l10n.auth_useDifferentEmail),
          ),
        ],
      ),
    );
  }
}
