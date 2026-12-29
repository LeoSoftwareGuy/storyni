import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/glass/glass_icon_button.dart';
import '../../../../core/widgets/glass/glass_pinned_top_bar.dart';
import '../../../../core/widgets/glass/glass_text_button.dart';
import '../../../../core/widgets/glass/glass_top_bar.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../analytics/data/analytics_config.dart';
import '../../../analytics/presentation/widgets/analytics_settings_row.dart';
import '../../../analytics/presentation/widgets/crash_test_row.dart';
import '../../../auth/presentation/mutations/auth_mutations.dart';
import '../../../notifications/presentation/widgets/memory_reminders_settings_row.dart';
import '../../../settings/presentation/widgets/language_settings_row.dart';
import '../../../settings/presentation/widgets/reduce_flashing_settings_row.dart';
import '../../../storyni_director/presentation/widgets/director_profile_section.dart';
import '../../../subscription/presentation/widgets/plan_section.dart';
import '../controllers/profile_controller.dart';
import '../controllers/profile_state.dart';
import '../mutations/profile_mutations.dart';
import '../widgets/achievements_grid.dart';
import '../widgets/delete_account_sheet.dart';
import '../widgets/profile_edit_sheet.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stats_row.dart';

/// The full Profile screen (issue #96), replacing the auth feature's
/// stopgap (#75) outright.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<MutationState<void>>(logoutMutation, (previous, next) {
      if (next is MutationError) {
        showErrorSnackbar(
          context,
          message: presentationFailureMessage(next.error, context.l10n),
        );
      }
    });

    final profileAsync = ref.watch(profileControllerProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppGradients.screenGroundRadial(
            AppGradients.groundTopBonusProfile,
          ),
        ),
        child: SafeArea(
          top: false,
          child: GlassPinnedTopBar(
            bar: GlassTopBar(
              left: GlassIconButton.back(
                key: const Key('profile-back-button'),
                semanticLabel: context.l10n.common_back,
                onPressed: () => _goBack(context),
              ),
              title: context.l10n.profile_eyebrow,
              // No Edit until the profile is loaded.
              right: profileAsync.hasValue
                  ? GlassTextButton(
                      key: const Key('profile-edit-button'),
                      label: context.l10n.common_edit,
                      isPrimary: true,
                      onPressed: () => ProfileEditSheet.show(context),
                    )
                  : null,
            ),
            child: profileAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorRetryScaffold(
                message: presentationFailureMessage(error, context.l10n),
                onRetry: () => ref.invalidate(profileControllerProvider),
              ),
              data: (state) => _ProfileContent(state: state),
            ),
          ),
        ),
      ),
    );
  }

  /// Profile is pushed from Home's avatar, so this is normally a plain pop.
  /// Falls back to Home if Profile is the root (e.g. opened by deep link).
  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(RouteNames.home);
    }
  }
}

class _ProfileContent extends ConsumerWidget {
  const _ProfileContent({required this.state});

  final ProfileState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggingOut = ref.watch(logoutMutation) is MutationPending;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        GlassTopBar.heightOf(context) + AppSpacing.base,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      children: [
        ProfileHeader(
          profile: state.profile,
          stars: state.stats.stars,
          onAvatarPicked: (bytes) => _uploadAvatar(context, ref, bytes),
        ),
        const SizedBox(height: AppSpacing.xl),
        ProfileStatsRow(stats: state.stats),
        const SizedBox(height: AppSpacing.xl),
        const PlanSection(),
        const SizedBox(height: AppSpacing.xl),
        const DirectorProfileSection(),
        const SizedBox(height: AppSpacing.xl),
        AchievementsGrid(achievements: state.achievements),
        const SizedBox(height: AppSpacing.xxl),
        const LanguageSettingsSection(),
        const SizedBox(height: AppSpacing.sm),
        const MemoryRemindersSettingsRow(),
        const SizedBox(height: AppSpacing.sm),
        const ReduceFlashingSettingsRow(),
        const AnalyticsSettingsRow(),
        if (AnalyticsConfig.isDevAnalytics) const CrashTestRow(),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: isLoggingOut ? null : () => _logout(ref),
            child: isLoggingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.l10n.profile_logOut),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: TextButton(
            key: const Key('profile-delete-account'),
            onPressed: isLoggingOut
                ? null
                : () => DeleteAccountSheet.show(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.dangerText),
            child: Text(context.l10n.profile_deleteAccount),
          ),
        ),
      ],
    );
  }

  Future<void> _uploadAvatar(
    BuildContext context,
    WidgetRef ref,
    Uint8List bytes,
  ) async {
    // Caught here rather than via a page-level ref.listen on the mutation:
    // the edit sheet already listens to it, and a second listener would
    // show its uploads' errors twice.
    try {
      await runUploadAvatar(ref: ref, bytes: bytes);
    } catch (error) {
      if (!context.mounted) return;
      showErrorSnackbar(
        context,
        message: presentationFailureMessage(error, context.l10n),
      );
    }
  }

  Future<void> _logout(WidgetRef ref) async {
    // The mutation's own error state (via ref.listen on ProfilePage) already
    // surfaces the failure as a snackbar — this just stops it from also
    // reaching the zone as an unhandled Future error (guidelines doc 06).
    try {
      await runLogout(ref: ref);
    } catch (_) {
      return;
    }
  }
}
