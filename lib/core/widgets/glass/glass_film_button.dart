import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_glass.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_typography.dart';
import '../balloon/inline_balloon.dart';
import 'glass_glyph.dart';
import 'glass_press_target.dart';
import 'glass_scope.dart';
import 'glass_surface.dart';

/// What a [GlassFilmButton] offers.
enum GlassFilmButtonKind {
  /// ▶ on solid amber.
  play,

  /// ↻ on solid amber: a kept film.
  replay,

  /// The balloon on glass with an amber rim: an amber balloon can't be seen
  /// on amber.
  making,
}

/// The one main action over any photo (#663): a 56 pt solid amber pill with
/// a glass sheen, as wide as its label.
class GlassFilmButton extends StatelessWidget {
  const GlassFilmButton({
    required this.label,
    required this.onPressed,
    this.kind = GlassFilmButtonKind.play,
    this.semanticLabel,
    super.key,
  });

  static const double height = 56;
  static const double _iconSize = 15;
  static const double _balloonSize = 28;

  /// Everything but the label. The balloon's square is wider than its
  /// drawing, so its paddings are smaller for the same look.
  static ({double left, double icon, double gap}) _metrics(
    GlassFilmButtonKind kind,
  ) => kind == GlassFilmButtonKind.making
      ? (left: 9, icon: _balloonSize, gap: 5)
      : (left: 18, icon: _iconSize, gap: 8);

  static const double _right = 22;

  /// The button's width beside its label, for a bar that must know whether
  /// it fits.
  static double chromeWidth(GlassFilmButtonKind kind) {
    final m = _metrics(kind);
    return m.left + m.icon + m.gap + _right;
  }

  final String label;
  final VoidCallback onPressed;
  final GlassFilmButtonKind kind;

  /// Read instead of [label] when given.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final isMaking = kind == GlassFilmButtonKind.making;
    final foreground = isMaking ? AppGlass.label : AppColors.background;
    final m = _metrics(kind);
    return GlassPressTarget(
      semanticLabel: semanticLabel ?? label,
      onPressed: onPressed,
      pressedScale: AppMotion.glassFilmPressScale,
      builder: (context, isPressed) => GlassSurface(
        look: isMaking
            ? AppGlass.making(blurred: GlassScope.blurOf(context))
            : AppGlass.film(isPressed: isPressed),
        // The bar behind it already blurs.
        blurred: false,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: EdgeInsets.only(left: m.left, right: _right),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isMaking)
                  const InlineBalloon()
                else
                  IconTheme.merge(
                    data: IconThemeData(size: _iconSize, color: foreground),
                    child: GlassGlyph(
                      kind == GlassFilmButtonKind.replay
                          ? GlassGlyphShape.replay
                          : GlassGlyphShape.play,
                    ),
                  ),
                SizedBox(width: m.gap),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: AppTypography.glassFilmLabel.copyWith(
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
