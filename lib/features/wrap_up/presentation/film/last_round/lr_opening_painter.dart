import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'last_round_story.dart';
import 'lr_motion.dart';
import 'lr_neon.dart';
import 'lr_props.dart';
import 'lr_text.dart';
import 'lr_textures.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// Ignition and Tonight's specials (#476), ported from `last-round.jsx`
/// `Opening` and `Plan` (LAST_ROUND_SPEC §5.1–5.2). [lb] is the scene's
/// local beat and [beat] a beat's length in seconds, so durations the
/// prototype gives in seconds stay seconds at any tempo.
class LrOpeningPainter {
  LrOpeningPainter({
    required this.text,
    required this.words,
    required this.beat,
    this.reduced = false,
  });

  final LrText text;
  final LrWords words;
  final double beat;
  final bool reduced;

  /// `P(T, b(at) + extra s, length s)` in local time.
  double _p(double lb, double at, double length, [double extra = 0]) =>
      LrMotion.p(lb * beat, at * beat + extra, length);

  /// "Friday Drinks" in Title Case, as the prototype's `titleCase`.
  static String titleCase(String s) => s.toLowerCase().replaceAllMapped(
    RegExp(r'(^|\s)\S'),
    (m) => m[0]!.toUpperCase(),
  );

  // --- Ignition -----------------------------------------------------------

  /// The sign buzzes on (the [LrBalloon]); the title writes on in neon at
  /// lb 4 and buzzes at 5.5; the date flips in on a beer mat at lb 6; both
  /// fade from lb 7.4.
  void ignition(Canvas canvas, LastRoundStory story, double lb) {
    final t = lb * beat;
    LrProps.ring(canvas, const Offset(600, 1800), 190);
    final out = 1 - _p(lb, 7.4, .5);
    if (out <= 0) return;
    final title = titleCase(story.title);
    var size = LrType.fit(title, 940, 200, .5);
    final glow = .9 + .3 * math.exp(-((t / beat) % 1) * beat / .14);
    // Measured, so a long title never leaves the frame.
    final probe = text.layout(
      title,
      LrType.script(size, core: LrColors.neonCore, glow: LrColors.neon),
    );
    if (probe.width > 1000) size *= 1000 / probe.width;
    final buzz = t >= 5.5 * beat
        ? LrMotion.tubeOn(t, 5.5 * beat, reduced)
        : 1.0;
    LrNeonScript.draw(
      canvas,
      text,
      title,
      const Offset(540, 870),
      size,
      glow: glow,
      opacity: out * buzz * (reduced ? _p(lb, 4, .3) : 1),
      reveal: reduced ? 1 : _p(lb, 4, 1.5 * beat),
    );
    // The date, chalked on a kraft beer mat that flips in.
    final mat = LrMotion.pop(_p(lb, 6, .5));
    if (mat <= 0) return;
    const centre = Offset(540, 1370);
    final turn = (1 - mat) * math.pi / 2;
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(LrProps.rad(-4))
      ..scale(math.max(.001, math.cos(turn)), 1);
    final layer = (mat * 2).clamp(0.0, 1.0) * out;
    canvas.saveLayer(
      const Rect.fromLTWH(-240, -240, 480, 520),
      Paint()..color = Color.fromRGBO(0, 0, 0, layer),
    );
    canvas
      ..drawCircle(
        const Offset(0, 14),
        180,
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
      )
      ..drawCircle(
        Offset.zero,
        180,
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(-43, -65),
            250,
            const [LrColors.kraft, LrColors.kraftMid, LrColors.kraftDark],
            const [0, .75, 1],
          ),
      );
    final lines = '${words.weekday}\n${words.dayMonth}';
    final s = LrType.fit(lines, 270, 96, .72);
    final date = text.layout(
      lines,
      LrType.hand(
        s,
        color: LrColors.chalk,
        height: 1.1,
        shadows: LrType.chalkEdge(LrColors.chalk),
      ),
      align: TextAlign.center,
    );
    LrChalkMask.text(
      canvas,
      _fitWidth(date, lines, 270, s, align: TextAlign.center),
      Offset.zero,
      anchor: const Offset(.5, .5),
    );
    canvas
      ..restore()
      ..restore();
  }

  /// [painter] laid out again smaller when it is wider than [maxWidth].
  TextPainter _fitWidth(
    TextPainter painter,
    String s,
    double maxWidth,
    double size, {
    TextAlign align = TextAlign.left,
    Color colour = LrColors.chalk,
    double height = 1.1,
  }) {
    if (painter.width <= maxWidth) return painter;
    return text.layout(
      s,
      LrType.hand(
        size * maxWidth / painter.width,
        color: colour,
        height: height,
        shadows: LrType.chalkEdge(colour),
      ),
      align: align,
    );
  }

  /// Chalk [s] at the prototype's `fit(maxWidth, maxSize, k)`, never wider
  /// than [maxWidth].
  TextPainter chalk(
    String s,
    double maxWidth,
    double maxSize,
    double k, {
    Color colour = LrColors.chalk,
    double height = 1,
    TextAlign align = TextAlign.left,
  }) {
    final size = LrType.fit(s, maxWidth, maxSize, k);
    final p = text.layout(
      s,
      LrType.hand(
        size,
        color: colour,
        height: height,
        shadows: LrType.chalkEdge(colour),
      ),
      align: align,
    );
    return _fitWidth(
      p,
      s,
      maxWidth,
      size,
      align: align,
      colour: colour,
      height: height,
    );
  }

  // --- Tonight's specials --------------------------------------------------

  /// At most this many rows; the rest is "+N MORE".
  static const maxRows = 5;

  /// A board of the memory's quests: the heading writes on, rows are
  /// chalked in one after another from lb 1, the done ones ticked one a
  /// beat from lb 3; undone rows stay faint and smudged.
  void specials(Canvas canvas, LastRoundStory story, double lb) {
    final t = lb * beat;
    // The lamp over the board.
    canvas
      ..save()
      ..translate(540, 310)
      ..scale(1, 300 / 520)
      ..drawCircle(
        Offset.zero,
        260,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, 260, const [
            Color.fromRGBO(255, 190, 100, .35),
            Color.fromRGBO(255, 190, 100, 0),
          ]),
      )
      ..restore();
    final exit = _p(lb, 11.4, .5);
    final out = 1 - exit;
    if (out <= 0) return;
    canvas.save();
    if (out < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, out));
    } else {
      canvas.save();
    }
    canvas
      ..translate(540, 960)
      ..scale(1 + .03 * exit)
      ..translate(-540, -960);
    LrProps.board(canvas, const Rect.fromLTWH(50, 290, 980, 1300));
    final heading = chalk(words.specialsTitle, 820, 110, .7);
    final hSize = heading.text!.style!.fontSize!;
    LrChalkMask.text(
      canvas,
      heading,
      const Offset(540, 360),
      anchor: const Offset(.5, 0),
      reveal: reduced ? 1 : _p(lb, 0, .5),
      opacity: reduced ? _p(lb, 0, .3) : 1,
    );
    final line = 800 * LrMotion.enter(_p(lb, .5, .4));
    if (line > 0) {
      final r = Rect.fromLTWH(140, 360 + hSize * 1.1, line, 6);
      LrChalkMask.draw(
        canvas,
        r,
        () => canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(3)),
          Paint()..color = LrColors.chalk.withValues(alpha: .8),
        ),
      );
    }
    final rows = story.specials.take(maxRows).toList();
    var done = 0;
    for (final (i, row) in rows.indexed) {
      final y = 600.0 + 180 * i;
      final wp = _p(lb, 1, .45, .1 * i);
      final at = row.done ? 3.0 + done++ : double.infinity;
      final on = !row.done
          ? 0.0
          : reduced
          ? _p(lb, at, .2)
          : (lb >= at ? 1.0 : 0.0);
      final fl = reduced || !row.done ? 0.0 : LrMotion.flare(t, at * beat, .25);
      final opacity = row.done ? .78 + .22 * on : .34;
      final time = text.layout(
        row.time,
        LrType.hand(
          84,
          color: LrColors.chalkYellow,
          shadows: LrType.chalkEdge(LrColors.chalkYellow),
        ),
      );
      final item = chalk(row.item.toUpperCase(), 480, 84, .7);
      final itemLeft = 110 + time.width + 26;
      // Baselines aligned.
      final base =
          y + time.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      final itemTop =
          base - item.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      final layer = Rect.fromLTWH(60, y - 40, 1000, 180);
      canvas.saveLayer(
        layer,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, opacity)
          ..imageFilter = row.done
              ? null
              : ui.ImageFilter.blur(sigmaX: .8, sigmaY: .8),
      );
      final reveal = reduced ? 1.0 : wp;
      final fade = reduced ? wp : 1.0;
      // One write-on across the row: time, then item.
      final rowWidth = itemLeft + item.width - 110;
      final timeReveal = ((reveal * rowWidth) / time.width).clamp(0.0, 1.0);
      final itemReveal = ((reveal * rowWidth - (itemLeft - 110)) / item.width)
          .clamp(
            0.0,
            1.0,
          );
      LrChalkMask.text(
        canvas,
        time,
        Offset(110, y),
        reveal: timeReveal,
        opacity: fade,
      );
      canvas
        ..save()
        ..translate(itemLeft, itemTop + item.height * .6)
        ..scale(1 + .05 * fl)
        ..translate(-itemLeft, -(itemTop + item.height * .6));
      LrChalkMask.text(
        canvas,
        item,
        Offset(itemLeft, itemTop),
        reveal: itemReveal,
        opacity: fade,
      );
      canvas.restore();
      if (row.done && lb >= at) {
        _tick(canvas, Offset(900, y - 6), _p(lb, at, .25));
      }
      canvas.restore();
    }
    final more = story.specials.length - rows.length;
    if (more > 0) {
      LrChalkMask.text(
        canvas,
        text.layout(
          words.specialsMore(more),
          LrType.hand(48, color: LrColors.chalk),
        ),
        const Offset(380, 1480),
        opacity: .45 * _p(lb, 2, .4),
      );
    }
    canvas
      ..restore()
      ..restore();
  }

  /// The chalk tick: `M4 40 L28 66 L76 6` in an 80 × 72 box drawn 92 × 84.
  static void _tick(Canvas canvas, Offset at, double p) {
    const sx = 92 / 80, sy = 84 / 72;
    final path = Path()
      ..moveTo(at.dx + 4 * sx, at.dy + 40 * sy)
      ..lineTo(at.dx + 28 * sx, at.dy + 66 * sy)
      ..lineTo(at.dx + 76 * sx, at.dy + 6 * sy);
    LrChalkMask.draw(
      canvas,
      Rect.fromLTWH(at.dx, at.dy, 92, 84),
      () => LrProps.drawPartial(
        canvas,
        path,
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9 * sx
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = LrColors.chalk,
      ),
    );
  }
}
