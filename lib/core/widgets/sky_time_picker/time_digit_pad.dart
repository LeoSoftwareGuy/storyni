import 'package:flutter/material.dart';

import '../../l10n/context_l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_haptics.dart';

/// The time picker's own number pad (#537), rising from the bottom of the
/// sheet over the quick picks, under the dial, while the hours or minutes are
/// typed: 1–5 · 6–0 · ⌫ ✓. It lives
/// inside the sheet, so typing never brings up the system keyboard and the
/// sheet never moves. Every key is at least 44 pt.
class TimeDigitPad extends StatelessWidget {
  const TimeDigitPad({
    required this.onDigit,
    required this.onBackspace,
    required this.onDone,
    super.key,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;

  /// ✓: typing is over, the dial shows again.
  final VoidCallback onDone;

  static const _gap = 8.0;

  /// Three rows of 44 pt keys with their gaps: the least the zone's area
  /// may be, so full-size keys always fit.
  static const minHeight = 3 * 44 + 4 * _gap + 2; // + the 1 pt border

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget digits(List<int> row) => Expanded(
      child: Row(
        children: [
          for (final d in row) ...[
            if (d != row.first) const SizedBox(width: _gap),
            Expanded(
              child: _Key(
                key: Key('time-pad-$d'),
                label: '$d',
                onTap: () => onDigit(d),
                child: Text(
                  '$d',
                  style: AppTypography.serif(
                    fontSize: 26,
                    height: 1,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return Container(
      key: const Key('time-pad'),
      padding: const EdgeInsets.all(_gap),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: Column(
        children: [
          digits(const [1, 2, 3, 4, 5]),
          const SizedBox(height: _gap),
          digits(const [6, 7, 8, 9, 0]),
          const SizedBox(height: _gap),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _Key(
                    key: const Key('time-pad-backspace'),
                    label: l10n.timePicker_padBackspace,
                    onTap: onBackspace,
                    child: const Icon(
                      Icons.backspace_outlined,
                      size: 22,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: _Key(
                    key: const Key('time-pad-done'),
                    label: l10n.timePicker_padDone,
                    onTap: onDone,
                    fill: AppColors.tint(AppColors.primary, .2),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 24,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.label,
    required this.onTap,
    required this.child,
    this.fill,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: fill ?? AppColors.tint(AppColors.textPrimary, .06),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            AppHaptics.tick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
