import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../controllers/analytics_consent_controller.dart';

/// You → SETTINGS row with the switch for analytics and crash reports
/// (#670), styled like the Reduce flashing row above it. Hidden in a build
/// that sends none.
class AnalyticsSettingsRow extends ConsumerWidget {
  const AnalyticsSettingsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final consent = ref.watch(analyticsConsentControllerProvider);
    if (consent == AnalyticsConsent.unavailable) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.surfaceBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.tint(AppColors.primary, .16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.insights_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.analytics_settingsTitle,
                  style: AppTypography.bodyInput.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.analytics_settingsLine,
                  style: AppTypography.chipLabel.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            key: const Key('settings-analytics-switch'),
            value: consent == AnalyticsConsent.allowed,
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.surfaceDisabled,
            inactiveThumbColor: AppColors.textTertiary,
            trackOutlineColor: const WidgetStatePropertyAll(
              Colors.transparent,
            ),
            onChanged: (value) => ref
                .read(analyticsConsentControllerProvider.notifier)
                .answer(allowed: value),
          ),
        ],
      ),
    );
  }
}
