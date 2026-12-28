import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_glass.dart';
import 'glass_glyph.dart';
import 'glass_pressable.dart';

/// A 44 pt round glass button (#663): Back, ⋯, ×, or any [icon].
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.surface = GlassSurfaceKind.glass,
    super.key,
  });

  const GlassIconButton.back({
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  }) : icon = const GlassGlyph(GlassGlyphShape.back),
       surface = GlassSurfaceKind.glass;

  const GlassIconButton.more({
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  }) : icon = const GlassGlyph(GlassGlyphShape.more),
       surface = GlassSurfaceKind.glass;

  const GlassIconButton.close({
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  }) : icon = const GlassGlyph(GlassGlyphShape.close),
       surface = GlassSurfaceKind.glass;

  static const double size = 44;
  static const double iconSize = 20;
  static const double disabledOpacity = .38;

  /// Takes its colour and size from the button ([Icon], [GlassGlyph]).
  final Widget icon;
  final String semanticLabel;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final GlassSurfaceKind surface;

  @override
  Widget build(BuildContext context) {
    final color = surface == GlassSurfaceKind.paper
        ? AppGlass.paperIcon
        : AppGlass.label;
    return GlassPressable(
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      surface: surface,
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: IconTheme.merge(
            data: IconThemeData(
              size: iconSize,
              color: onPressed == null
                  ? AppColors.tint(color, disabledOpacity)
                  : color,
            ),
            child: icon,
          ),
        ),
      ),
    );
  }
}
