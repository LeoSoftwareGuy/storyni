import 'package:flutter/material.dart';

import '../../theme/app_glass.dart';
import '../../theme/app_motion.dart';
import 'glass_scope.dart';
import 'glass_surface.dart';

/// The shared body of `GlassIconButton` and `GlassTextButton`: the glass in
/// its normal, pressed or disabled look, the press scale, the tap and the
/// button semantics.
class GlassPressable extends StatefulWidget {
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
  State<GlassPressable> createState() => _GlassPressableState();
}

class _GlassPressableState extends State<GlassPressable> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed != value) setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final isPressed = _isPressed && isEnabled;
    final blurred =
        widget.surface == GlassSurfaceKind.glass && GlassScope.blurOf(context);
    return Semantics(
      container: true,
      button: true,
      enabled: isEnabled,
      label: widget.semanticLabel,
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // With no callback the tap still stops here, not on the content
        // under the bar.
        onTap: widget.onPressed ?? () {},
        onTapDown: isEnabled ? (_) => _setPressed(true) : null,
        onTapUp: isEnabled ? (_) => _setPressed(false) : null,
        onTapCancel: isEnabled ? () => _setPressed(false) : null,
        child: Padding(
          padding: widget.tapPadding,
          child: AnimatedScale(
            scale: isPressed ? AppMotion.glassPressScale : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.glassPressDuration,
            curve: Curves.easeOut,
            child: GlassSurface(
              look: AppGlass.look(
                surface: widget.surface,
                isPrimary: widget.isPrimary,
                isPressed: isPressed,
                isEnabled: isEnabled,
                blurred: blurred,
              ),
              blurred: blurred,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
