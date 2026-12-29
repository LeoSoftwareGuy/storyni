import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_glass.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/balloon/balloon_drawing.dart';
import '../../../../core/widgets/balloon/balloon_pose.dart';
import 'director_pose.dart';

/// The sample memory's words, in the app's language.
@immutable
class DirectorSample {
  const DirectorSample({
    required this.note,
    required this.title,
    required this.kicker,
  });

  final String note;
  final String title;
  final String kicker;

  @override
  bool operator ==(Object other) =>
      other is DirectorSample &&
      other.note == note &&
      other.title == title &&
      other.kicker == kicker;

  @override
  int get hashCode => Object.hash(note, title, kicker);
}

/// Draws the [DirectorPose] at [time] (or its [DirectorPose.still] frame
/// when null). [photos] are the sample's three balloon photos, the hero
/// last; one still loading leaves its window dark.
class DirectorPainter extends CustomPainter {
  DirectorPainter({
    required this.photos,
    required this.sample,
    required this.time,
  }) : super(
         repaint: Listenable.merge([
           time,
           // A font that loads late is drawn too, also when still.
           PaintingBinding.instance.systemFonts,
         ]),
       );

  final List<ui.Image?> photos;
  final DirectorSample sample;
  final ValueListenable<double>? time;

  static const _shadowOffset = Offset(0, 8);

  /// CSS's blur radius is twice the standard deviation.
  static const _shadowBlur = MaskFilter.blur(BlurStyle.normal, 10);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final pose = DirectorPose(time?.value ?? DirectorPose.still, size);
    _card(canvas, pose.cardA, photos[0]);
    _card(canvas, pose.cardB, photos[1]);
    _card(canvas, pose.heroFrame, null, window: false);
    _card(canvas, pose.cardC, photos[2]);
    _hero(canvas, pose);
    _grade(canvas, pose.page);
    _paper(canvas, pose.notePaper);
    _words(
      canvas,
      pose.noteWords,
      sample.note,
      pose.noteFont,
      AppColors.directorInk,
    );
    _kicker(canvas, pose);
    _words(
      canvas,
      pose.title,
      sample.title,
      pose.titleFont,
      AppColors.directorTitle,
      shadow: true,
    );
    _border(canvas, pose.page);
    _stamp(canvas, pose.stamp);
    for (final (i, corner) in pose.corners.indexed) {
      _corner(canvas, corner, DirectorPose.cornerDirections[i]);
    }
  }

  /// Runs [draw] with the origin at the box's centre, turned and scaled.
  void _in(Canvas canvas, DirectorBox box, void Function(Rect rect) draw) {
    if (box.opacity <= 0) return;
    canvas
      ..save()
      ..translate(box.center.dx, box.center.dy)
      ..rotate(box.degrees * math.pi / 180)
      ..scale(box.scale);
    draw(
      Rect.fromCenter(
        center: Offset.zero,
        width: box.size.width,
        height: box.size.height,
      ),
    );
    canvas.restore();
  }

  static Color _dim(Color color, double opacity) =>
      color.withValues(alpha: color.a * opacity.clamp(0.0, 1.0));

  void _shadow(Canvas canvas, RRect shape, double alpha) => canvas.drawRRect(
    shape.shift(_shadowOffset),
    Paint()
      ..color = _dim(Colors.black, alpha)
      ..maskFilter = _shadowBlur,
  );

  void _card(
    Canvas canvas,
    DirectorBox box,
    ui.Image? photo, {
    bool window = true,
  }) => _in(canvas, box, (rect) {
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(3));
    _shadow(canvas, shape, .35 * box.opacity);
    canvas.drawRRect(
      shape,
      Paint()..color = _dim(AppColors.directorCard, box.opacity),
    );
    if (!window) return;
    _photo(
      canvas,
      Rect.fromLTRB(
        rect.left + rect.width * .06,
        rect.top + rect.height * .06,
        rect.right - rect.width * .06,
        rect.bottom - rect.height * .20,
      ),
      photo,
      box.opacity,
    );
  });

  /// [photo] covering [into], its crop placed by [alignment].
  void _photo(
    Canvas canvas,
    Rect into,
    ui.Image? photo,
    double opacity, {
    Alignment alignment = Alignment.center,
  }) {
    if (photo == null) {
      canvas.drawRect(
        into,
        Paint()..color = _dim(AppColors.buildSkyBottom, opacity),
      );
      return;
    }
    final source = Size(photo.width.toDouble(), photo.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, source, into.size);
    canvas.drawImageRect(
      photo,
      alignment.inscribe(fitted.source, Offset.zero & source),
      into,
      Paint()
        ..color = _dim(Colors.black, opacity)
        ..filterQuality = FilterQuality.medium,
    );
  }

  void _hero(Canvas canvas, DirectorPose pose) =>
      _in(canvas, pose.hero, (rect) {
        canvas
          ..clipRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(pose.heroRadius)),
          )
          ..scale(pose.heroZoom);
        _photo(
          canvas,
          rect,
          photos[2],
          pose.hero.opacity,
          // `background-position: 50% 35%`.
          alignment: const Alignment(0, -.3),
        );
      });

  static RRect _pageShape(Rect rect) => RRect.fromRectAndRadius(
    rect,
    const Radius.circular(DirectorPose.pageRadius),
  );

  void _grade(Canvas canvas, DirectorBox box) => _in(canvas, box, (rect) {
    final shape = _pageShape(rect);
    canvas
      ..clipRRect(shape)
      ..drawRect(
        rect,
        Paint()..color = _dim(AppColors.primary, .12 * box.opacity),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _dim(AppColors.directorGradeTop, .25 * box.opacity),
              _dim(AppColors.directorGradeTop, 0),
              _dim(AppColors.directorGradeMid, .15 * box.opacity),
              _dim(AppColors.directorGradeBottom, .88 * box.opacity),
            ],
            stops: const [0, .35, .55, 1],
          ).createShader(rect),
      )
      // The inner vignette: a blurred frame around the page, seen inside it.
      ..drawDRRect(
        RRect.fromRectAndRadius(rect.inflate(60), Radius.zero),
        shape,
        Paint()
          ..color = _dim(Colors.black, .45 * box.opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
      );
  });

  void _border(Canvas canvas, DirectorBox box) => _in(canvas, box, (rect) {
    final shape = _pageShape(rect);
    canvas
      ..save()
      // The glow only shows around the page.
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(60))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.shift(const Offset(0, 10)),
        Paint()
          ..color = _dim(AppColors.primary, .16 * box.opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
      )
      ..restore()
      ..drawRRect(
        shape.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = _dim(AppColors.primary, .55 * box.opacity),
      );
  });

  void _paper(Canvas canvas, DirectorBox box) => _in(canvas, box, (rect) {
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    _shadow(canvas, shape, .30 * box.opacity);
    canvas
      ..drawRRect(
        shape,
        Paint()..color = _dim(AppColors.paperSheet, box.opacity),
      )
      ..clipRRect(shape);
    final rule = Paint()..color = _dim(AppGlass.paperIcon, .08 * box.opacity);
    for (var y = rect.top + 15; y < rect.bottom; y += 16) {
      canvas.drawRect(Rect.fromLTWH(rect.left, y, rect.width, 1), rule);
    }
  });

  void _words(
    Canvas canvas,
    DirectorBox box,
    String text,
    double fontSize,
    Color color, {
    bool shadow = false,
  }) => _in(canvas, box, (rect) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style:
            AppTypography.serif(
              fontSize: fontSize,
              height: 1.2,
              fontStyle: FontStyle.italic,
              color: _dim(color, box.opacity),
            ).copyWith(
              shadows: [
                if (shadow)
                  Shadow(
                    color: _dim(Colors.black, .4 * box.opacity),
                    offset: const Offset(0, 1),
                    blurRadius: 8,
                  ),
              ],
            ),
      ),
      textDirection: TextDirection.ltr,
    );
    _layoutBalanced(painter, rect.width);
    painter
      ..paint(canvas, rect.topLeft)
      ..dispose();
  });

  /// Lines of about the same length (`text-wrap: balance`): the narrowest
  /// width that takes no more lines.
  static void _layoutBalanced(TextPainter painter, double maxWidth) {
    painter.layout(maxWidth: maxWidth);
    final lines = painter.computeLineMetrics().length;
    if (lines < 2) return;
    var low = maxWidth / 2;
    var high = maxWidth;
    for (var i = 0; i < 6; i++) {
      final width = (low + high) / 2;
      painter.layout(maxWidth: width);
      if (painter.computeLineMetrics().length > lines) {
        low = width;
      } else {
        high = width;
      }
    }
    painter.layout(maxWidth: high);
  }

  void _kicker(Canvas canvas, DirectorPose pose) =>
      _in(canvas, pose.kicker, (rect) {
        final style = AppTypography.directorKicker;
        TextPainter(
            text: TextSpan(
              text: sample.kicker.toUpperCase(),
              style: style.copyWith(
                fontSize: pose.kickerFont,
                letterSpacing: pose.kickerFont * .16,
                color: _dim(style.color!, pose.kicker.opacity),
              ),
            ),
            maxLines: 1,
            textDirection: TextDirection.ltr,
          )
          ..layout()
          ..paint(canvas, rect.topLeft)
          ..dispose();
      });

  void _stamp(Canvas canvas, DirectorBox box) => _in(canvas, box, (rect) {
    const art = directorBalloonArt;
    final k = math.min(rect.width / art.width, rect.height / art.height);
    canvas
      ..scale(k)
      ..translate(-art.width / 2, -art.height / 2);
    paintDirectorBalloon(canvas, opacity: box.opacity);
  });

  void _corner(Canvas canvas, DirectorBox box, (double, double) direction) =>
      _in(canvas, box, (rect) {
        const width = 1.6;
        const radius = 3 - width / 2;
        // Drawn as the bottom-right corner, then mirrored into place.
        canvas.scale(direction.$1, direction.$2);
        final edge = rect.right - width / 2;
        final path = Path()
          ..moveTo(edge, rect.top)
          ..lineTo(edge, edge - radius)
          ..arcToPoint(
            Offset(edge - radius, edge),
            radius: const Radius.circular(radius),
          )
          ..lineTo(rect.left, edge);
        final stroke = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width;
        canvas
          ..drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = width
              ..color = _dim(AppColors.primary, .45 * box.opacity)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
          )
          ..drawPath(
            path,
            stroke..color = _dim(AppColors.directorTitle, box.opacity),
          );
      });

  @override
  bool shouldRepaint(DirectorPainter old) =>
      !listEquals(old.photos, photos) ||
      old.sample != sample ||
      old.time != time;
}

/// The size [paintDirectorBalloon] draws at.
const directorBalloonArt = Size(62, 94);

/// The balloon with a tiny clapperboard hanging off its basket.
void paintDirectorBalloon(Canvas canvas, {double opacity = 1}) {
  BalloonDrawing.paint(
    canvas,
    center: const Offset(30, 42),
    height: BalloonDrawing.artboard.height,
    pose: BalloonPose(alpha: opacity),
  );
  paintDirectorClapper(canvas, opacity: opacity);
}

/// The clapperboard on its cream line, in the balloon drawing's units
/// (60 × 84), below and right of the basket.
void paintDirectorClapper(Canvas canvas, {double opacity = 1}) {
  Color dim(Color c, [double alpha = 1]) =>
      c.withValues(alpha: alpha * opacity);
  Paint line(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = color;
  const cream = AppColors.textPrimary;
  const navy = AppGlass.paperIcon;

  canvas
    ..drawPath(
      Path()
        ..moveTo(36.4, 74.5)
        ..relativeCubicTo(4, 1, 7, 3, 9, 5.5),
      line(dim(cream, .6), 1),
    )
    ..save()
    ..translate(44, 79)
    ..drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 4.2, 15, 9.6),
        const Radius.circular(1.2),
      ),
      Paint()..color = dim(cream),
    )
    ..drawPath(
      Path()
        ..moveTo(2.5, 7.6)
        ..relativeLineTo(10, 0)
        ..moveTo(2.5, 10.4)
        ..relativeLineTo(6.5, 0),
      line(dim(navy, .5), .9),
    )
    ..translate(0, 3)
    ..rotate(-16 * math.pi / 180)
    ..translate(0, -3)
    ..drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 15, 3.4),
        const Radius.circular(.8),
      ),
      Paint()..color = dim(cream),
    )
    ..drawPath(
      Path()
        ..moveTo(3.4, 0)
        ..lineTo(1.8, 3.4)
        ..moveTo(7.4, 0)
        ..lineTo(5.8, 3.4)
        ..moveTo(11.4, 0)
        ..lineTo(9.8, 3.4),
      line(dim(navy), 1.5),
    )
    ..restore();
}
