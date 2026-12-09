import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import 'hold_repeat.dart';

/// The 44 px − / + circle beside the big time: one minute on a press, and
/// repeating while it is held (spec § 4). It is disabled while untimed.
class StepButton extends StatefulWidget {
  const StepButton({
    required this.direction,
    required this.label,
    required this.onStep,
    this.enabled = true,
    this.onRelease,
    super.key,
  });

  /// −1 or +1.
  final int direction;
  final String label;
  final void Function(int delta, {required bool repeat}) onStep;
  final bool enabled;

  /// The press ended (or a screen reader activated it): one announcement
  /// per gesture, not per repeat.
  final VoidCallback? onRelease;

  @override
  State<StepButton> createState() => _StepButtonState();
}

class _StepButtonState extends State<StepButton> {
  late final HoldRepeat _hold = HoldRepeat(
    direction: widget.direction,
    onStep: (delta, {required repeat}) => widget.onStep(delta, repeat: repeat),
  );
  var _pressed = false;

  @override
  void dispose() {
    _hold.stop();
    super.dispose();
  }

  void _down(PointerDownEvent _) {
    if (!widget.enabled) return;
    setState(() => _pressed = true);
    _hold.start();
  }

  void _up() {
    _hold.stop();
    if (_pressed) {
      setState(() => _pressed = false);
      widget.onRelease?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      // Screen readers, switch control and keyboards activate it once.
      onTap: enabled
          ? () {
              widget.onStep(widget.direction, repeat: false);
              widget.onRelease?.call();
            }
          : null,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: (_) => _up(),
        onPointerCancel: (_) => _up(),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _pressed
                ? AppColors.tint(AppColors.primary, .18)
                : AppColors.tint(AppColors.surface, .9),
            border: Border.all(color: AppColors.surfaceBorder),
          ),
          child: Text(
            widget.direction < 0 ? '−' : '+',
            style: AppTypography.bodyInput.copyWith(
              fontSize: 22,
              height: 1,
              color: enabled ? AppColors.textPrimary : AppColors.textTertiary,
            ),
          ),
        ),
      ),
    );
  }
}
