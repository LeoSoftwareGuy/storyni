import 'package:flutter/material.dart';

import '../../theme/app_motion.dart';

/// The press behaviour every glass control shares (#663): the whole area
/// tappable, [builder] told whether it's held, a small scale while it is,
/// and one button for screen readers.
class GlassPressTarget extends StatefulWidget {
  const GlassPressTarget({
    required this.semanticLabel,
    required this.onPressed,
    required this.builder,
    this.pressedScale = AppMotion.glassPressScale,
    this.tapPadding = EdgeInsets.zero,
    super.key,
  });

  final String semanticLabel;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, bool isPressed) builder;
  final double pressedScale;

  /// Extra tappable room around the visible surface.
  final EdgeInsets tapPadding;

  @override
  State<GlassPressTarget> createState() => _GlassPressTargetState();
}

class _GlassPressTargetState extends State<GlassPressTarget> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed != value) setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    final isPressed = _isPressed && isEnabled;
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
            scale: isPressed ? widget.pressedScale : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.glassPressDuration,
            curve: Curves.easeOut,
            child: widget.builder(context, isPressed),
          ),
        ),
      ),
    );
  }
}
