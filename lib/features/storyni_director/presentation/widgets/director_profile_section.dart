import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../ask_for_director.dart';
import '../controllers/storyni_director_controller.dart';
import 'director_icon.dart';
import 'director_off_dialog.dart';

/// Profile's FILMS section (#672, STORYNI-DIRECTOR.md §6): the Storyni
/// Director's switch. On opens the Turn on sheet, off a confirmation; the
/// switch moves only once the user has said so.
class DirectorProfileSection extends ConsumerWidget {
  const DirectorProfileSection({super.key});

  Future<void> _change(
    BuildContext context,
    WidgetRef ref, {
    required bool turnOn,
  }) async {
    if (turnOn) {
      await askForDirector(context, ref, fromProfile: true);
      return;
    }
    final director = ref.read(storyniDirectorControllerProvider.notifier);
    final analytics = ref.read(analyticsConsentControllerProvider.notifier);
    if (await DirectorOffDialog.show(context)) {
      analytics.track(AnalyticsEvent.directorTurnedOff);
      // Applies at once; a film build waits until it's saved.
      unawaited(director.answer(enabled: false));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final answer = ref.watch(storyniDirectorControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.director_profileSection.toUpperCase(),
          style: AppTypography.mono,
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.surfaceBorder),
            borderRadius: BorderRadius.circular(18),
          ),
          child: MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _text(l10n.director_profileTitle, l10n)),
                const SizedBox(width: AppSpacing.md),
                // Unknown is never shown as off.
                if (answer.hasError)
                  TextButton(
                    key: const Key('profile-director-retry'),
                    onPressed: () =>
                        ref.invalidate(storyniDirectorControllerProvider),
                    child: Text(l10n.common_retry),
                  )
                else if (!answer.hasValue)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  Switch(
                    key: const Key('profile-director-switch'),
                    value: answer.value?.isOn ?? false,
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: AppColors.surfaceDisabled,
                    inactiveThumbColor: AppColors.textTertiary,
                    trackOutlineColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    onChanged: (turnOn) =>
                        unawaited(_change(context, ref, turnOn: turnOn)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _text(String title, AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const DirectorIcon(
            DirectorIconShape.clapperboard,
            size: 16,
            color: AppColors.primaryLight,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(title, style: AppTypography.directorProfileTitle),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(l10n.director_profileLine, style: AppTypography.directorProfileLine),
    ],
  );
}
