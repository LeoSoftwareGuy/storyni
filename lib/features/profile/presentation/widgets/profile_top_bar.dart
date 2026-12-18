import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';

/// Back arrow + mono `PROFILE` eyebrow, matching Journal/Plan's header
/// back button (issue #176). Sits above the page's async content so the way
/// back is there in the loading and error states too.
class ProfileTopBar extends StatelessWidget {
  const ProfileTopBar({required this.onBack, this.onEdit, super.key});

  final VoidCallback onBack;

  /// Null while the profile isn't loaded: no Edit then.
  final VoidCallback? onEdit;

  static const _buttonSize = 36.0;
  static const _sideWidth = 80.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: _sideWidth,
          child: Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              key: const Key('profile-back-button'),
              onTap: onBack,
              customBorder: const CircleBorder(),
              child: Container(
                width: _buttonSize,
                height: _buttonSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.surfaceBorder),
                  borderRadius: AppRadius.pillRadius,
                ),
                child: const Icon(
                  Icons.arrow_back,
                  color: AppColors.textPrimary,
                  size: 16,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Text(
              context.l10n.profile_eyebrow.toUpperCase(),
              style: AppTypography.mono.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ),
        // Same width as the back button's side, so the eyebrow stays centred.
        SizedBox(
          width: _sideWidth,
          child: Align(
            alignment: Alignment.centerRight,
            child: onEdit == null
                ? null
                : TextButton(
                    key: const Key('profile-edit-button'),
                    onPressed: onEdit,
                    child: Text(context.l10n.common_edit),
                  ),
          ),
        ),
      ],
    );
  }
}
