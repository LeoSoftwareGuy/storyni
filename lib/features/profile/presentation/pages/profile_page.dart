import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/router/route_constants.dart';
import '../../../../core/errors/failure_message.dart';
import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_gradients.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_error_retry_scaffold.dart';
import '../../../../core/widgets/show_error_snackbar.dart';
import '../../../auth/presentation/mutations/auth_mutations.dart';
import '../../../notifications/presentation/widgets/memory_reminders_settings_row.dart';
import '../../../settings/presentation/widgets/language_settings_row.dart';
import '../../../settings/presentation/widgets/reduce_flashing_settings_row.dart';
import '../../../subscription/domain/entities/subscription_offering_entity.dart';
import '../controllers/profile_controller.dart';
import '../controllers/profile_state.dart';
import '../mutations/profile_mutations.dart';
import '../widgets/achievements_grid.dart';
import '../widgets/profile_edit_sheet.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_stats_row.dart';
import '../widgets/profile_top_bar.dart';
import '../widgets/subscription_section.dart';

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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  0,
                ),
                child: ProfileTopBar(
                  onBack: () => _goBack(context),
                  onEdit: profileAsync.hasValue
                      ? () => ProfileEditSheet.show(context)
                      : null,
                ),
              ),
              Expanded(
                child: profileAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => AsyncErrorRetryScaffold(
                    message: presentationFailureMessage(error, context.l10n),
                    onRetry: () => ref.invalidate(profileControllerProvider),
                  ),
                  data: (state) => _ProfileContent(state: state),
                ),
              ),
            ],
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
    final periodLabel = switch (state.activeSubscription?.period) {
      SubscriptionPeriod.annual => context.l10n.sub_periodAnnual.toUpperCase(),
      SubscriptionPeriod.monthly =>
        context.l10n.sub_periodMonthly.toUpperCase(),
      null => null,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.base,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      children: [
        ProfileHeader(
          profile: state.profile,
          stars: state.stats.stars,
          onAvatarPicked: (bytes) => _uploadAvatar(context, ref, bytes),
          entitlement: state.entitlement,
          periodLabel: periodLabel,
        ),
        const SizedBox(height: AppSpacing.xl),
        ProfileStatsRow(stats: state.stats),
        const SizedBox(height: AppSpacing.xl),
        SubscriptionSection(
          entitlement: state.entitlement,
          memoriesKept: state.stats.memories,
          photosInBusiestMemory: state.photosInBusiestMemory,
          activeSubscription: state.activeSubscription,
          offerings: state.offerings,
        ),
        const SizedBox(height: AppSpacing.xl),
        AchievementsGrid(achievements: state.achievements),
        const SizedBox(height: AppSpacing.xxl),
        const LanguageSettingsSection(),
        const SizedBox(height: AppSpacing.sm),
        const MemoryRemindersSettingsRow(),
        const SizedBox(height: AppSpacing.sm),
        const ReduceFlashingSettingsRow(),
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
