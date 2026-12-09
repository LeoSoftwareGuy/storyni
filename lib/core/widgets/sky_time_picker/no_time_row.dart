import 'package:flutter/material.dart';

import '../../l10n/context_l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

/// The full-width "No time" switch row (spec § 2). Turning it on makes the
/// item untimed; any time input turns it off again.
class NoTimeRow extends StatelessWidget {
  const NoTimeRow({required this.isOn, required this.onChanged, super.key});

  final bool isOn;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      toggled: isOn,
      label: l10n.timePicker_noTime,
      hint: l10n.timePicker_noTimeSub,
      excludeSemantics: true,
      onTap: () => onChanged(!isOn),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!isOn),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: isOn
                ? AppColors.tint(AppColors.accentPurple, .16)
                : AppColors.tint(AppColors.background, .6),
            border: Border.all(
              color: isOn
                  ? AppColors.tint(AppColors.accentPurple, .5)
                  : AppColors.surfaceBorder,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.timePicker_noTime,
                      style: AppTypography.bodyInput.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.timePicker_noTimeSub,
                      style: AppTypography.caption.copyWith(
                        fontSize: 11,
                        letterSpacing: 0,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _Switch(isOn: isOn, animate: !reduceMotion),
            ],
          ),
        ),
      ),
    );
  }
}

/// The 38 × 22 switch.
class _Switch extends StatelessWidget {
  const _Switch({required this.isOn, required this.animate});

  final bool isOn;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: animate ? 150 : 0),
      width: 38,
      height: 22,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        color: isOn
            ? AppColors.accentPurple
            : AppColors.tint(AppColors.textSecondary, .25),
      ),
      child: AnimatedAlign(
        duration: Duration(milliseconds: animate ? 150 : 0),
        alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.textOnPhoto,
            ),
          ),
        ),
      ),
    );
  }
}
