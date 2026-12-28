import 'package:flutter/material.dart';

import '../../../../core/l10n/context_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_glass.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass/glass_glyph.dart';
import '../../../../core/widgets/glass/glass_press_target.dart';
import '../../../../core/widgets/glass/glass_surface.dart';
import '../../../../core/widgets/glass/glass_text_button.dart';
import '../kept_memory_labels.dart';

/// "▶ Play the film 1:19" and "Slideshow" under the hero (#279, #663).
/// [filmDuration] shows once the film's schedule is known; [onSlideshow]
/// null (no photos) disables the slideshow.
class KeptMemoryActions extends StatelessWidget {
  const KeptMemoryActions({
    required this.onPlayFilm,
    required this.onSlideshow,
    this.filmDuration,
    super.key,
  });

  final VoidCallback onPlayFilm;
  final VoidCallback? onSlideshow;
  final Duration? filmDuration;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PlayFilmButton(
            key: const Key('kept-memory-play-film'),
            duration: filmDuration,
            onPressed: onPlayFilm,
          ),
        ),
        const SizedBox(width: 10),
        GlassTextButton(
          key: const Key('kept-memory-slideshow'),
          label: context.l10n.keptMemory_slideshow,
          size: GlassTextButtonSize.large,
          onPressed: onSlideshow,
        ),
      ],
    );
  }
}

/// The Film button's amber as wide as it's given, with the film's length.
class _PlayFilmButton extends StatelessWidget {
  const _PlayFilmButton({
    required this.duration,
    required this.onPressed,
    super.key,
  });

  final Duration? duration;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.keptMemory_playFilm;
    final length = switch (duration) {
      null => null,
      final duration => KeptMemoryLabels.filmDuration(duration),
    };
    return GlassPressTarget(
      semanticLabel: [label, ?length].join(', '),
      onPressed: onPressed,
      pressedScale: AppMotion.glassWidePressScale,
      builder: (context, isPressed) => GlassSurface(
        look: AppGlass.film(isPressed: isPressed, glow: .22),
        blurred: false,
        child: Container(
          height: GlassTextButtonSize.large.height,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          // Shrinks beside a wide Slideshow: small phone, large text.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                const IconTheme(
                  data: IconThemeData(size: 15, color: AppColors.background),
                  child: GlassGlyph(GlassGlyphShape.play),
                ),
                Text(
                  label,
                  style: AppTypography.glassFilmLabel.copyWith(
                    color: AppColors.background,
                  ),
                ),
                if (length != null)
                  Text(
                    length,
                    style: AppTypography.mono.copyWith(
                      fontSize: 11,
                      letterSpacing: 0,
                      color: AppColors.tint(AppColors.background, .7),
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
