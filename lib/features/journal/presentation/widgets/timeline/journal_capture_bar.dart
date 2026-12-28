import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/l10n/context_l10n.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_glass.dart';
import '../../../../../core/theme/app_motion.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/glass/glass_film_button.dart';
import '../../../../../core/widgets/glass/glass_glyph.dart';
import '../../../../../core/widgets/glass/glass_press_target.dart';
import '../../../../../core/widgets/glass/glass_scope.dart';
import '../../../../../core/widgets/glass/glass_surface.dart';

/// The Journal day's floating Photo · Note · Film bar, its only bottom
/// control (#410): a glass capsule that hugs its content (#663), centred.
/// When the labels don't fit the screen, Photo and Note show icons only.
///
/// Give it the full screen width at the screen's bottom edge.
class JournalCaptureBar extends StatelessWidget {
  const JournalCaptureBar({
    required this.onPhotoTap,
    required this.onNoteTap,
    this.onFilmTap,
    this.isFilmKept = false,
    this.isFilmDimmed = false,
    this.isFilmPreview = false,
    this.isFilmMaking = false,
    super.key,
  });

  final VoidCallback onPhotoTap;
  final VoidCallback onNoteTap;

  /// The Film action (#577); null hides it (a planned memory).
  final VoidCallback? onFilmTap;

  /// A kept film reads "Watch again" with a ↻.
  final bool isFilmKept;

  /// Not enough content yet: the pill stays, slightly dimmed, and a tap
  /// explains what to add (Leo, #577).
  final bool isFilmDimmed;

  /// The film plays as a preview until it's unlocked: the pill reads
  /// "Preview", same amber and ▶ (#600, FILM_PASSES.md §8 option A).
  final bool isFilmPreview;

  /// The film is being made in the background (#618, spec §4): the pill
  /// turns to glass with an amber rim, a balloon and "Making…"; a tap
  /// reopens the building screen where the build is.
  final bool isFilmMaking;

  static const double height = 72;
  static const double _padding = 8;
  static const double _gap = 4;
  static const double _itemWidth = 72;
  static const double _compactItemWidth = 56;
  static const double _screenMargin = 16;

  /// From the screen's bottom edge: 26 over a home indicator, else 16.
  static double bottomInset(BuildContext context) =>
      math.max(MediaQuery.paddingOf(context).bottom - 8, 16);

  /// The scrolling page's bottom padding, so its end clears the bar.
  static double scrollPadding(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + 150;

  GlassFilmButtonKind get _filmKind => isFilmMaking
      ? GlassFilmButtonKind.making
      : isFilmKept
      ? GlassFilmButtonKind.replay
      : GlassFilmButtonKind.play;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filmLabel = isFilmMaking
        ? l10n.timeline_filmMaking
        : isFilmKept
        ? l10n.timeline_filmWatchAgain
        : isFilmPreview
        ? l10n.timeline_filmPreview
        : l10n.timeline_filmEntry;
    final isCompact =
        onFilmTap != null &&
        _wideWidth(context, filmLabel) >
            MediaQuery.sizeOf(context).width - 2 * _screenMargin;
    final blurred = GlassScope.blurOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _screenMargin,
        0,
        _screenMargin,
        bottomInset(context),
      ),
      child: Center(
        heightFactor: 1,
        // Only a zoomed 320 pt screen with the largest text needs scaling,
        // once compact isn't enough.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: GlassSurface(
            key: const Key('capture-capsule'),
            look: AppGlass.bar(blurred: blurred),
            blurred: blurred,
            child: AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppMotion.glassBarDuration,
              curve: Curves.easeOut,
              child: SizedBox(
                height: height,
                child: Padding(
                  padding: const EdgeInsets.all(_padding),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: _gap,
                    children: [
                      _BarItem(
                        key: const Key('capture-photo'),
                        shape: GlassGlyphShape.camera,
                        label: l10n.timeline_capturePhoto,
                        semanticLabel: l10n.timeline_addPhotoSemantics,
                        width: isCompact ? _compactItemWidth : _itemWidth,
                        showsLabel: !isCompact,
                        onTap: onPhotoTap,
                      ),
                      _BarItem(
                        key: const Key('capture-note'),
                        shape: GlassGlyphShape.note,
                        label: l10n.timeline_captureNote,
                        semanticLabel: l10n.timeline_addNoteSemantics,
                        width: isCompact ? _compactItemWidth : _itemWidth,
                        showsLabel: !isCompact,
                        onTap: onNoteTap,
                      ),
                      if (onFilmTap case final onFilmTap?)
                        Opacity(
                          key: const Key('capture-film-opacity'),
                          opacity: isFilmDimmed && !isFilmMaking ? .55 : 1,
                          child: GlassFilmButton(
                            key: const Key('capture-film'),
                            kind: _filmKind,
                            label: filmLabel,
                            semanticLabel: isFilmMaking
                                ? l10n.timeline_filmMakingSemantics
                                : !isFilmKept && isFilmPreview
                                ? l10n.timeline_filmPreviewSemantics
                                : null,
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              onFilmTap();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The bar's width with every label showing.
  double _wideWidth(BuildContext context, String filmLabel) {
    final label = TextPainter(
      text: TextSpan(
        text: filmLabel,
        style: DefaultTextStyle.of(context).style.merge(
          MediaQuery.boldTextOf(context)
              ? AppTypography.glassFilmLabel.copyWith(
                  fontWeight: FontWeight.bold,
                )
              : AppTypography.glassFilmLabel,
        ),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = label.width;
    label.dispose();
    return 2 * (_padding + _itemWidth + _gap) +
        GlassFilmButton.chromeWidth(_filmKind) +
        width;
  }
}

/// Photo or Note: an amber icon over a cream label, with a fill only while
/// it's held.
class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.shape,
    required this.label,
    required this.semanticLabel,
    required this.width,
    required this.showsLabel,
    required this.onTap,
    super.key,
  });

  final GlassGlyphShape shape;
  final String label;
  final String semanticLabel;
  final double width;
  final bool showsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassPressTarget(
      semanticLabel: semanticLabel,
      pressedScale: AppMotion.glassItemPressScale,
      onPressed: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      builder: (context, isPressed) => Container(
        width: width,
        height: GlassFilmButton.height,
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: isPressed ? AppGlass.itemPressed : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconTheme.merge(
              data: const IconThemeData(size: 24, color: AppColors.primary),
              child: GlassGlyph(shape),
            ),
            if (showsLabel) ...[
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: AppTypography.glassBarItem,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
