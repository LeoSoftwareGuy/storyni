import 'package:flutter/material.dart';

import '../../theme/app_glass.dart';
import 'glass_press_target.dart';
import 'glass_scope.dart';
import 'glass_surface.dart';

/// The shared body of `GlassIconButton` and `GlassTextButton`: the glass in
/// its normal, pressed or disabled look on a [GlassPressTarget].
class GlassPressable extends StatelessWidget {
  const GlassPressable({
    required this.semanticLabel,
    required this.onPressed,
    required this.child,
    this.surface = GlassSurfaceKind.glass,
    this.isPrimary = false,
    this.tapPadding = EdgeInsets.zero,
    super.key,
  });

  final String semanticLabel;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final Widget child;
  final GlassSurfaceKind surface;
  final bool isPrimary;

  /// Extra tappable room around the visible surface.
  final EdgeInsets tapPadding;

  @override
  Widget build(BuildContext context) {
    final blurred =
        surface == GlassSurfaceKind.glass && GlassScope.blurOf(context);
    return GlassPressTarget(
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      tapPadding: tapPadding,
      builder: (context, isPressed) => GlassSurface(
        look: AppGlass.look(
          surface: surface,
          isPrimary: isPrimary,
          isPressed: isPressed,
          isEnabled: onPressed != null,
          blurred: blurred,
        ),
        blurred: blurred,
        child: child,
      ),
    );
  }
}
