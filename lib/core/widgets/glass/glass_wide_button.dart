import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_glass.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_typography.dart';
import 'glass_press_target.dart';
import 'glass_pressable.dart';
import 'glass_surface.dart';

/// A full-width sheet button (#672): solid amber like the Film button
/// ([GlassWideButton.filled], 56 pt), or 48 pt glass, plain or amber-tinted
/// ([GlassWideButton.tinted]). A long label
/// wraps and the button grows.
class GlassWideButton extends StatelessWidget {
  const GlassWideButton({
    required this.label,
    required this.onPressed,
    super.key,
  }) : isFilled = false,
       isTinted = false;

  const GlassWideButton.tinted({
    required this.label,
    required this.onPressed,
    super.key,
  }) : isFilled = false,
       isTinted = true;

  const GlassWideButton.filled({
    required this.label,
    required this.onPressed,
    super.key,
  }) : isFilled = true,
       isTinted = false;

  static const double filledHeight = 56;
  static const double glassHeight = 48;
  static const double _filledGlow = .28;

  final String label;
  final VoidCallback onPressed;
  final bool isFilled;
  final bool isTinted;

  @override
  Widget build(BuildContext context) {
    final child = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: double.infinity,
        minHeight: isFilled ? filledHeight : glassHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Center(
          heightFactor: 1,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.glassWideLabel(isFilled: isFilled).copyWith(
              color: isFilled ? AppColors.background : AppGlass.labelSecondary,
            ),
          ),
        ),
      ),
    );
    if (!isFilled) {
      return GlassPressable(
        semanticLabel: label,
        onPressed: onPressed,
        isPrimary: isTinted,
        child: child,
      );
    }
    return GlassPressTarget(
      semanticLabel: label,
      onPressed: onPressed,
      pressedScale: AppMotion.glassPressScale,
      builder: (context, isPressed) => GlassSurface(
        look: AppGlass.film(isPressed: isPressed, glow: _filledGlow),
        blurred: false,
        child: child,
      ),
    );
  }
}
