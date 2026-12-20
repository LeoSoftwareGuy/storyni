import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'film_preview_gate.dart';

/// The preview's freeze over the film (#600, FILM_PASSES.md §3–§4): at the
/// stop the held frame blurs, darkens and grows slightly (blur 14,
/// brightness .62, saturation .9, scale 1.06) over 600 ms ease-out; once
/// the film is unlocked it clears over 400 ms. With Reduce Motion the
/// frame is shown already blurred, and cleared at once.
class FilmPreviewFreeze extends StatefulWidget {
  const FilmPreviewFreeze({required this.gate, required this.child, super.key});

  final FilmPreviewGate gate;
  final Widget child;

  static const freezeIn = Duration(milliseconds: 600);
  static const thawOut = Duration(milliseconds: 400);

  static const blur = 14.0;
  static const brightness = 0.62;
  static const saturation = 0.9;
  static const scale = 1.06;

  /// The colour matrix for the freeze at [t] (0 = none, 1 = frozen):
  /// saturation, then brightness, both eased from 1.
  static List<double> colorMatrix(double t) {
    final s = 1 + (saturation - 1) * t;
    final b = 1 + (brightness - 1) * t;
    // Rec. 709 luma weights, as CSS saturate().
    const r = 0.2126, g = 0.7152, bl = 0.0722;
    return [
      (r + (1 - r) * s) * b, (g - g * s) * b, (bl - bl * s) * b, 0, 0, //
      (r - r * s) * b, (g + (1 - g) * s) * b, (bl - bl * s) * b, 0, 0, //
      (r - r * s) * b, (g - g * s) * b, (bl + (1 - bl) * s) * b, 0, 0, //
      0, 0, 0, 1, 0,
    ];
  }

  @override
  State<FilmPreviewFreeze> createState() => _FilmPreviewFreezeState();
}

class _FilmPreviewFreezeState extends State<FilmPreviewFreeze>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this);
  bool _frozen = false;

  @override
  void initState() {
    super.initState();
    widget.gate.addListener(_onGate);
  }

  @override
  void didUpdateWidget(FilmPreviewFreeze oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gate != widget.gate) {
      oldWidget.gate.removeListener(_onGate);
      widget.gate.addListener(_onGate);
    }
  }

  void _onGate() {
    final frozen = widget.gate.reached;
    if (frozen == _frozen) return;
    _frozen = frozen;
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _t.value = frozen ? 1 : 0;
    } else if (frozen) {
      _t.animateTo(
        1,
        duration: FilmPreviewFreeze.freezeIn,
        curve: Curves.easeOut,
      );
    } else {
      _t.animateBack(
        0,
        duration: FilmPreviewFreeze.thawOut,
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    widget.gate.removeListener(_onGate);
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      // One widget structure at every t: changing it would remount the
      // film under it, and the film would start again from the top.
      builder: (context, child) {
        final t = _t.value;
        final sigma = FilmPreviewFreeze.blur * t;
        return ClipRect(
          child: Transform.scale(
            scale: 1 + (FilmPreviewFreeze.scale - 1) * t,
            child: ImageFiltered(
              enabled: t > 0,
              imageFilter: ui.ImageFilter.compose(
                outer: ColorFilter.matrix(FilmPreviewFreeze.colorMatrix(t)),
                inner: ui.ImageFilter.blur(
                  sigmaX: sigma,
                  sigmaY: sigma,
                  tileMode: TileMode.clamp,
                ),
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
