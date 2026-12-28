import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_glass.dart';
import '../../theme/app_typography.dart';
import 'glass_pressable.dart';

/// The heights of a [GlassTextButton].
enum GlassTextButtonSize {
  /// 44: the top bar.
  regular(height: 44, padding: 18, minWidth: 64),

  /// 56: Kept memory's Slideshow.
  large(height: 56, padding: 22, minWidth: 64),

  /// 36, tappable over 44: the note editor's language pill.
  small(height: 36, padding: 14, minWidth: 0);

  const GlassTextButtonSize({
    required this.height,
    required this.padding,
    required this.minWidth,
  });

  final double height;
  final double padding;
  final double minWidth;
}

/// A glass capsule with a label (#663): primary (Edit, Done, Save) is
/// amber-tinted, secondary (Cancel) plain. The label never wraps or
/// truncates; the capsule hugs it.
class GlassTextButton extends StatelessWidget {
  const GlassTextButton({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    this.size = GlassTextButtonSize.regular,
    this.surface = GlassSurfaceKind.glass,
    this.semanticLabel,
    super.key,
  });

  /// A disabled label's opacity. The prototype dims it twice, by .38 each
  /// (the spec says once); the prototype wins (Leo, #663).
  static const double disabledOpacity = .38 * .38;

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final bool isPrimary;
  final GlassTextButtonSize size;
  final GlassSurfaceKind surface;

  /// Read instead of [label] when given.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final color = switch ((surface, isPrimary)) {
      (GlassSurfaceKind.glass, true) => AppGlass.label,
      (GlassSurfaceKind.glass, false) => AppGlass.labelSecondary,
      (GlassSurfaceKind.paper, true) => AppGlass.paperLabelPrimary,
      (GlassSurfaceKind.paper, false) => AppGlass.paperLabel,
    };
    final style = size == GlassTextButtonSize.small
        ? AppTypography.glassLabelSmall
        : AppTypography.glassLabel(isPrimary: isPrimary);
    return GlassPressable(
      semanticLabel: semanticLabel ?? label,
      onPressed: onPressed,
      surface: surface,
      isPrimary: isPrimary,
      tapPadding: size == GlassTextButtonSize.small
          ? const EdgeInsets.all(4)
          : EdgeInsets.zero,
      child: Container(
        height: size.height,
        constraints: BoxConstraints(minWidth: size.minWidth),
        padding: EdgeInsets.symmetric(horizontal: size.padding),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: style.copyWith(
              color: onPressed == null
                  ? AppColors.tint(color, disabledOpacity)
                  : color,
            ),
          ),
        ),
      ),
    );
  }
}
