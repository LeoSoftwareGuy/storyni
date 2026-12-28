import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// What a glass control sits on.
enum GlassSurfaceKind {
  /// Night-sky glass, over photos and navy.
  glass,

  /// The note editor's cream sheet: an ink tint, never a blur.
  paper,
}

/// One state of a glass surface, back to front: [shadows], [fills],
/// [sheen], [topHighlight] and [bottomEdge], [rim].
@immutable
class GlassLook {
  const GlassLook({
    required this.fills,
    required this.rim,
    required this.topHighlight,
    this.rimWidth = 1,
    this.sheen,
    this.bottomEdge,
    this.shadows = const [],
  });

  final List<Color> fills;
  final Color rim;

  /// 0 for no rim.
  final double rimWidth;

  /// The 1 pt inner line along the top.
  final Color topHighlight;
  final Gradient? sheen;

  /// The 1 pt inner line along the bottom.
  final Color? bottomEdge;

  /// Drawn outside the surface only, so they never darken the glass.
  final List<BoxShadow> shadows;
}

/// The Storyni glass material (#663,
/// `docs/design/glass-controls/GLASS-CONTROLS.md`; where its prototype
/// differs, the prototype's values).
abstract final class AppGlass {
  static const double blurSigma = 20;

  static const Color _tint = Color(0x990E1030);
  static const Color _tintPressed = Color(0xAD0E1030);
  static const Color _fallback = Color(0xF0171A3E);
  static const Color _pressLight = Color(0x14FFFFFF);
  static const Color _shadow = Color(0xFF030412);

  static const Color label = AppColors.textPrimary;
  static const Color labelSecondary = Color(0xFFE6E4EE);

  /// The top bar's title: cream at 72 %.
  static const Color title = Color(0xB8FBFAF6);

  static const Color paperLabel = Color(0xFF4A4762);
  static const Color paperLabelPrimary = Color(0xFF7A4004);
  static const Color paperIcon = Color(0xFF1F1C31);

  /// Blur, then saturate 150 %, then brightness 55 %: the darkening keeps
  /// cream labels readable over a white sky.
  static final ImageFilter backdrop = ImageFilter.compose(
    outer: const ColorFilter.matrix([
      0.7664, -0.1966, -0.0198, 0, 0, //
      -0.0586, 0.6284, -0.0198, 0, 0, //
      -0.0586, -0.1966, 0.8052, 0, 0, //
      0, 0, 0, 1, 0, //
    ]),
    inner: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
  );

  static const Gradient _sheen = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x1AFFFFFF), Color(0x08FFFFFF), Color(0x00FFFFFF)],
    stops: [0, .45, 1],
  );

  /// The pinned top bar's scroll fade: dark, never blurred.
  static const Gradient scrollFade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xF70B0D24), Color(0xF00B0D24), Color(0x000B0D24)],
    stops: [0, .78, 1],
  );

  /// The look of a control. [blurred] false gives the solid fallback.
  static GlassLook look({
    required GlassSurfaceKind surface,
    required bool isPrimary,
    required bool isPressed,
    required bool isEnabled,
    required bool blurred,
  }) => surface == GlassSurfaceKind.paper
      ? _paper(isPrimary, isPressed && isEnabled, isEnabled)
      : _glass(isPrimary, isPressed && isEnabled, isEnabled, blurred);

  static GlassLook _glass(
    bool isPrimary,
    bool isPressed,
    bool isEnabled,
    bool blurred,
  ) {
    final tint = isPressed ? _tintPressed : _tint;
    return GlassLook(
      fills: [
        blurred ? tint : _fallback,
        if (isPrimary) AppColors.tint(AppColors.primary, isPressed ? .36 : .26),
        // Primary glass and the solid fallback lose their sheen when
        // pressed; this light stands in for it.
        if (isPressed) _pressLight,
      ],
      sheen: isPressed && (isPrimary || !blurred) ? null : _sheen,
      rim: isPrimary
          ? AppColors.tint(AppColors.primary, .5)
          : const Color(0x29FFFFFF),
      topHighlight: const Color(0x38FFFFFF),
      bottomEdge: isPressed || !isEnabled
          ? null
          : AppColors.tint(AppColors.primary, .14),
      shadows: !isEnabled
          ? const []
          : isPressed
          ? [_drop(.35, 4, 12)]
          : [_drop(.40, 8, 24), _drop(.35, 1, 2)],
    );
  }

  static GlassLook _paper(bool isPrimary, bool isPressed, bool isEnabled) {
    const ink = paperIcon;
    final isDisabledPrimary = isPrimary && !isEnabled;
    final fill = isPrimary
        ? AppColors.tint(
            AppColors.primary,
            isDisabledPrimary
                ? .08
                : isPressed
                ? .26
                : .16,
          )
        : AppColors.tint(ink, isPressed ? .10 : .05);
    return GlassLook(
      fills: [fill],
      sheen: isPressed || isDisabledPrimary
          ? null
          : LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.tint(Colors.white, isPrimary ? .45 : .55),
                AppColors.tint(Colors.white, 0),
              ],
              stops: const [0, .6],
            ),
      rim: isPrimary
          ? AppColors.tint(AppColors.balloonShade, isEnabled ? .55 : .25)
          : AppColors.tint(ink, .14),
      topHighlight: AppColors.tint(Colors.white, isPressed ? .5 : .7),
      shadows: isPressed
          ? const []
          : [
              BoxShadow(
                color: AppColors.tint(ink, .10),
                offset: const Offset(0, 1),
                blurRadius: 2,
              ),
            ],
    );
  }

  /// The bottom bar's glass: the resting look with a deeper shadow.
  static GlassLook bar({required bool blurred}) => GlassLook(
    fills: [blurred ? _tint : _fallback],
    sheen: _sheen,
    rim: const Color(0x29FFFFFF),
    topHighlight: const Color(0x38FFFFFF),
    bottomEdge: AppColors.tint(AppColors.primary, .14),
    shadows: [_drop(.5, 14, 40), _drop(.35, 1, 2)],
  );

  /// The Film button: solid amber with a glass sheen. [glow] is its amber
  /// shadow at rest.
  static GlassLook film({required bool isPressed, double glow = .30}) =>
      GlassLook(
        fills: [isPressed ? AppColors.balloonShade : AppColors.primary],
        sheen: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.tint(Colors.white, isPressed ? .14 : .22),
            AppColors.tint(Colors.white, 0),
          ],
          stops: const [0, .5],
        ),
        rim: Colors.transparent,
        rimWidth: 0,
        topHighlight: AppColors.tint(Colors.white, isPressed ? .3 : .4),
        bottomEdge: isPressed ? null : const Color(0x40783C00),
        shadows: [
          BoxShadow(
            color: AppColors.tint(
              AppColors.primary,
              isPressed ? math.min(.25, glow) : glow,
            ),
            offset: Offset(0, isPressed ? 3 : 6),
            blurRadius: isPressed ? 10 : 18,
          ),
        ],
      );

  /// The Film button while the film is being made: glass, amber rim.
  static GlassLook making({required bool blurred}) => GlassLook(
    fills: [blurred ? _tint : _fallback],
    sheen: _sheen,
    rim: AppColors.tint(AppColors.primary, .6),
    rimWidth: 1.5,
    topHighlight: const Color(0x38FFFFFF),
    shadows: [_drop(.3, 4, 14)],
  );

  /// A bottom bar item while it's held.
  static const Color itemPressed = Color(0x1AFFFFFF);

  static BoxShadow _drop(double opacity, double dy, double blur) => BoxShadow(
    color: AppColors.tint(_shadow, opacity),
    offset: Offset(0, dy),
    blurRadius: blur,
  );
}
