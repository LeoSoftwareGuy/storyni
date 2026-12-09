import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import 'calendar_metrics.dart';

/// The cream pill that floats above the finger while dragging:
/// "Apr 1 – May 3 · 33 days".
class DragRangeLabel extends StatelessWidget {
  const DragRangeLabel({required this.range, required this.days, super.key});

  final String range;
  final String days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            range,
            style: AppTypography.serif(
              fontSize: 15,
              color: AppColors.background,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 3,
            height: 3,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.paperDoneInk,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            days,
            style: AppTypography.mono.copyWith(
              fontSize: 10.5,
              color: AppColors.paperDoneInk,
            ),
          ),
        ],
      ),
    );
  }
}

/// Puts the label centred on the finger, [lift] above it and kept 10 px
/// inside the screen, so the finger never covers it.
class DragLabelLayout extends SingleChildLayoutDelegate {
  const DragLabelLayout({required this.pointer, required this.isMouse});

  final Offset pointer;
  final bool isMouse;

  /// The overlay hands down the whole screen, tightly; the pill takes only
  /// what it needs (else it fills the screen, #527).
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final lift = isMouse
        ? CalendarMetrics.labelLiftMouse
        : CalendarMetrics.labelLiftTouch;
    final maxX = size.width - childSize.width - 10;
    final x = (pointer.dx - childSize.width / 2).clamp(
      10.0,
      maxX < 10 ? 10.0 : maxX,
    );
    final y = (pointer.dy - lift - childSize.height).clamp(
      10.0,
      double.infinity,
    );
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(DragLabelLayout oldDelegate) =>
      oldDelegate.pointer != pointer || oldDelegate.isMouse != isMouse;
}
