import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../subscription/domain/entities/entitlement_entity.dart';
import '../../domain/entities/profile_entity.dart';
import 'avatar_upload_tile.dart';
import 'tier_pill.dart';

/// Centred avatar + stars pill, name/@handle and bio. The Edit entry
/// point is in the page's top bar (#574). Tapping the avatar replaces it straight away (#286) (`docs/design/README.md` § 11). `username` is the app's only
/// identity field — rendered once plain as the name, once `@`-prefixed as
/// the handle (issue #96's plan comment; the mockup's separate name/handle
/// fields don't exist in the schema).
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.profile,
    required this.stars,
    required this.onAvatarPicked,
    required this.entitlement,
    this.periodLabel,
    super.key,
  });

  final ProfileEntity profile;
  final int stars;
  final Future<void> Function(Uint8List bytes) onAvatarPicked;
  final EntitlementEntity entitlement;

  /// e.g. "ANNUAL" — see [TierPill].
  final String? periodLabel;

  @override
  Widget build(BuildContext context) {
    final username = profile.username;
    final hasUsername = username != null && username.isNotEmpty;
    final bio = profile.bio;

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AvatarUploadTile(
              avatarUrl: profile.avatarUrl,
              username: username,
              onPicked: onAvatarPicked,
              size: 86,
              showBadge: false,
            ),
            Positioned(
              right: -8,
              bottom: -6,
              child: _StarsPill(stars: stars),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          hasUsername ? username : context.l10n.profile_defaultName,
          style: AppTypography.screenTitle.copyWith(fontSize: 25),
        ),
        if (hasUsername) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '@$username',
            style: AppTypography.mono.copyWith(color: AppColors.primary),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        TierPill(isPro: entitlement.isPro, periodLabel: periodLabel),
        if (bio != null && bio.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 270),
            child: Text(
              bio,
              textAlign: TextAlign.center,
              style: AppTypography.chipLabel,
            ),
          ),
        ],
      ],
    );
  }
}

class _StarsPill extends StatelessWidget {
  const _StarsPill({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Text(
        '✦ $stars',
        style: AppTypography.caption.copyWith(
          color: AppColors.background,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
