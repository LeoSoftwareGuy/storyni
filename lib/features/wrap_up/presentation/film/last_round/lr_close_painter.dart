import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../../../../core/constants/app_constants.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_beat.dart';
import 'lr_motion.dart';
import 'lr_neon.dart';
import 'lr_note_layout.dart';
import 'lr_props.dart';
import 'lr_random.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_track.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// One line of the ending receipt.
typedef LrReceiptLine = ({
  String text,
  double size,
  bool bold,
  bool centre,
});

/// The Note, the Finale and the Ending (#476), ported from
/// `last-round.jsx` `NoteMoment`, `Collage`, `Cheers`, `Splash`,
/// `FinaleText` and `Ending` (LAST_ROUND_SPEC §5.7–5.9).
class LrClosePainter {
  LrClosePainter({
    required this.text,
    required this.words,
    required this.photos,
    required this.beat,
    this.reduced = false,
  });

  final LrText text;
  final LrWords words;
  final LrPhotoSource photos;
  final LrBeat beat;
  final bool reduced;

  double get _b => beat.beat;

  double _p(double lb, double at, double length, [double extra = 0]) =>
      LrMotion.p(lb * _b, at * _b + extra, length);

  double _flare(double lb, double at, double tau) =>
      LrMotion.flare(lb * _b, at * _b, tau);

  // --- Note ----------------------------------------------------------------

  /// The check: the photo taped above, "NOTE 04 / 22:31", the note
  /// printed line by line, a phrase circled in red, signed.
  void note(
    Canvas canvas,
    LastRoundStory story,
    LrNoteLines lines,
    int beats,
    double lb,
  ) {
    final note = story.note!;
    final out = 1 - LrMotion.p(lb * _b, beats * _b - .25, .25);
    if (out <= 0) return;
    if (out < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, out));
    }
    if (note.photo case final photo?) {
      canvas
        ..save()
        ..translate(290, 310)
        ..rotate(LrProps.rad(-1.2));
      const box = Rect.fromLTWH(-260, -190, 520, 380);
      LrProps.boxShadow(
        canvas,
        RRect.fromRectAndRadius(box, Radius.zero),
        dy: 10,
        blur: 22,
        colour: const Color.fromRGBO(0, 0, 0, .55),
      );
      LrProps.photo(
        canvas,
        photos.large(photo.id) ?? photos.thumb(photo.id),
        box,
        bright: .85,
      );
      LrProps.tapeStrip(
        canvas,
        const Rect.fromLTWH(-80, -210, 180, 44),
        rot: -3,
      );
      canvas.restore();
    }
    _napkin(canvas);
    _check(canvas, story, lines, lb);
    _pen(canvas);
    if (out < 1) canvas.restore();
  }

  void _napkin(Canvas canvas) {
    canvas
      ..save()
      ..translate(1030, 1740)
      ..rotate(LrProps.rad(-14));
    const r = Rect.fromLTWH(-190, -220, 380, 440);
    LrProps.boxShadow(
      canvas,
      RRect.fromRectAndRadius(r, Radius.zero),
      dy: 8,
      blur: 16,
      colour: const Color.fromRGBO(0, 0, 0, .45),
    );
    canvas
      ..drawRect(r, Paint()..color = const Color(0xFFF4F1EA))
      ..clipRect(r)
      ..rotate(LrProps.rad(45));
    final weave = Paint()..color = const Color.fromRGBO(0, 0, 0, .03);
    for (var x = -400.0; x < 400; x += 7) {
      canvas.drawRect(Rect.fromLTWH(x, -400, 2, 800), weave);
    }
    canvas.restore();
  }

  void _pen(Canvas canvas) {
    canvas
      ..save()
      ..translate(110, 1511)
      ..rotate(LrProps.rad(62));
    const body = Rect.fromLTWH(0, -11, 560, 22);
    LrProps.boxShadow(
      canvas,
      RRect.fromRectAndRadius(body, const Radius.circular(11)),
      dy: 6,
      blur: 10,
      colour: const Color.fromRGBO(0, 0, 0, .45),
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(body, const Radius.circular(11)),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, -11),
            const Offset(0, 11),
            const [
              Color.fromRGBO(240, 245, 250, .85),
              Color.fromRGBO(170, 180, 190, .7),
            ],
          ),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, -13, 150, 26),
          const Radius.circular(10),
        ),
        Paint()..color = LrColors.pen,
      )
      ..restore();
  }

  void _check(
    Canvas canvas,
    LastRoundStory story,
    LrNoteLines lines,
    double lb,
  ) {
    const rx = 270.0, rw = 540.0, ry = 930.0;
    final note = story.note!;
    final head = [?words.noteTag, ?note.time];
    final size = lines.fontSize, lh = lines.lineHeight;
    final bodyTop = 70 + head.length * 62 + 44.0;
    final n = lines.lines.length;
    final rh = bodyTop + n * lh + 40 + 130;
    final slide = LrMotion.enter(_p(lb, 0, .35));
    canvas
      ..save()
      ..translate(rx + rw / 2, ry + rh / 2 + (1 - slide) * 900)
      ..rotate(LrProps.rad(-.8))
      ..translate(-rw / 2, -rh / 2);
    final paper = Rect.fromLTWH(0, 0, rw, rh);
    LrProps.boxShadow(
      canvas,
      RRect.fromRectAndRadius(paper, Radius.zero),
      dy: 16,
      blur: 34,
      colour: const Color.fromRGBO(0, 0, 0, .55),
    );
    canvas.drawRect(
      paper,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, rh),
          const [Color(0xFFFAF8F2), Color(0xFFEEE9DE)],
        ),
    );
    final headIn = _p(lb, .5, .2);
    for (final (k, h) in head.indexed) {
      var p = text.layout(
        h,
        LrType.mono(52, color: LrColors.ink, weight: 600, letterSpacing: 4),
      );
      if (p.width > rw - 40) {
        p = text.layout(
          h,
          LrType.mono(
            52 * (rw - 40) / p.width,
            color: LrColors.ink,
            weight: 600,
            letterSpacing: 4,
          ),
        );
      }
      LrText.draw(
        canvas,
        p,
        Offset(rw / 2, 70.0 + k * 62),
        anchor: const Offset(.5, 0),
        opacity: headIn,
      );
    }
    _rule(
      canvas,
      bodyTop - 18,
      rw,
      dash: 10,
      gap: 6,
      thickness: 3,
      alpha: .5 * headIn,
    );
    for (final (i, line) in lines.lines.indexed) {
      final at = LastRoundTimeline.noteLineAt(i);
      final p = text.layout(
        line,
        LrType.mono(size, color: LrColors.ink, weight: 700, letterSpacing: 2),
      );
      final top = Offset(50, bodyTop + i * lh);
      if (reduced) {
        LrText.draw(canvas, p, top, opacity: _p(lb, at, .3));
      } else {
        final chars = ((lb - at) * _b * LrBeat.fps * 2).floorToDouble();
        LrText.typed(canvas, p, top, chars);
      }
    }
    if (n > 0) {
      final ci = lines.circled;
      final p = text.layout(
        lines.lines[ci],
        LrType.mono(size, color: LrColors.ink, weight: 700, letterSpacing: 2),
      );
      LrProps.markerCircle(
        canvas,
        Rect.fromLTWH(
          22,
          bodyTop + ci * lh - size * .32,
          p.width + 70,
          size * 1.95,
        ),
        _p(lb, 2.0 + ci * 2, .3),
        stroke: 6,
      );
    }
    _rule(
      canvas,
      bodyTop + n * lh + 16,
      rw,
      dash: 4,
      gap: 6,
      thickness: 4,
      alpha: .55 * headIn,
      round: true,
    );
    if (story.firstName case final name?) {
      final sigAt = LastRoundTimeline.noteLineAt(n);
      LrText.draw(
        canvas,
        text.layout('— $name', LrType.hand(58, color: LrColors.red)),
        Offset(rw / 2, bodyTop + n * lh + 50),
        anchor: const Offset(.5, 0),
        reveal: reduced ? 1 : _p(lb, sigAt, .4),
        opacity: reduced ? _p(lb, sigAt, .4) : 1,
      );
    }
    canvas.restore();
  }

  static void _rule(
    Canvas canvas,
    double y,
    double width, {
    required double dash,
    required double gap,
    required double thickness,
    required double alpha,
    bool round = false,
  }) {
    if (alpha <= 0) return;
    final paint = Paint()..color = Color.fromRGBO(42, 36, 32, alpha);
    for (var x = 50.0; x < width - 50; x += dash + gap) {
      final w = math.min(dash, width - 50 - x);
      if (round) {
        canvas.drawCircle(
          Offset(x + w / 2, y + thickness / 2),
          thickness / 2,
          paint,
        );
      } else {
        canvas.drawRect(Rect.fromLTWH(x, y, w, thickness), paint);
      }
    }
  }

  // --- Finale --------------------------------------------------------------

  /// The big balloon: the viewBox at (240, 300), ×3.
  static const _bx = 240.0, _by = 300.0, _bs = 3.0;

  static List<Offset>? _cells;

  /// The cells of the balloon collage (`balloonCells`): 140 px squares
  /// every 150 px whose centre and at least two inset corners fall inside
  /// the envelope, neck or basket.
  static List<Offset> get cells => _cells ??= () {
    final shapes = [LrBalloon.envelope, LrBalloon.neck, LrBalloon.basket];
    bool inside(double x, double y) {
      final p = Offset((x - _bx) / _bs, (y - _by) / _bs);
      return shapes.any((s) => s.contains(p));
    }

    const step = 150.0, cs = 140.0, w = 200 * _bs;
    final cols = ((w + 4) / step).floor();
    final off = (w - (cols * step - 4)) / 2;
    final out = <Offset>[];
    for (var y = _by; y + cs <= _by + 300 * _bs; y += step) {
      for (var x = _bx + off; x + cs <= _bx + w; x += step) {
        final corners = [
          (x + 30, y + 30),
          (x + cs - 30, y + 30),
          (x + 30, y + cs - 30),
          (x + cs - 30, y + cs - 30),
        ].where((c) => inside(c.$1, c.$2)).length;
        if (inside(x + cs / 2, y + cs / 2) && corners >= 2) {
          out.add(Offset(x, y));
        }
      }
    }
    return out;
  }();

  static List<int>? _order;

  /// When each cell lands (`cellOrder`): a seeded shuffle.
  static List<int> get order => _order ??= () {
    final n = cells.length;
    final r = LrRandom(424242);
    final idx = [for (var k = 0; k < n; k++) k];
    for (var k = n - 1; k > 0; k--) {
      final j = (r.next() * (k + 1)).floor();
      final t = idx[k];
      idx[k] = idx[j];
      idx[j] = t;
    }
    final rank = List.filled(n, 0);
    for (final (r, cell) in idx.indexed) {
      rank[cell] = r;
    }
    return rank;
  }();

  /// The Finale's layers, still playing over the Ending: the prints fill
  /// the balloon and its outline lights; the pints clink twice; the
  /// headline. [lb] counts from the Finale's start, [beats] is its length.
  void finale(Canvas canvas, LastRoundStory story, int beats, double lb) {
    LrProps.ring(canvas, const Offset(150, 1500), 230, o: .35);
    _collage(canvas, story, beats, lb);
    _cheers(canvas, lb);
    LrProps.splash(
      canvas,
      (lb - LastRoundTrack.finaleHitBeat) * _b,
      1,
    );
    LrProps.splash(
      canvas,
      (lb - LastRoundTrack.secondClinkBeat) * _b,
      2,
      count: 40,
    );
    _headline(canvas, beats, lb);
  }

  void _collage(Canvas canvas, LastRoundStory story, int beats, double lb) {
    final ids = story.finaleIds;
    const hit = LastRoundTrack.finaleHitBeat;
    final gl = _flare(lb, hit, .5);
    final outP = _p(lb, beats.toDouble(), 1.5 * _b);
    if (outP >= 1) return;
    final draw = LrMotion.enter(_p(lb, 6, 2 * _b));
    final bounce = lb >= hit ? _flare(lb, lb.floorToDouble(), .12) : 0.0;
    final sc =
        LrMotion.lerp(1, .85, outP) * (1 + (reduced ? .015 : .03) * bounce);
    final g = (lb >= hit ? 1.3 : .9) + (reduced ? .3 : .9) * gl;
    if (outP > 0) {
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, 1 - outP),
      );
    } else {
      canvas.save();
    }
    canvas
      ..translate(540, 750)
      ..scale(sc)
      ..translate(-540, -750);
    final n = cells.length;
    final byRank = [for (var k = 0; k < n; k++) k]
      ..sort((a, b) => order[a].compareTo(order[b]));
    for (final k in byRank) {
      final appear = .5 + 5.5 * order[k] / n;
      if (lb < appear || ids.isEmpty) continue;
      final r = LrRandom(k * 31 + 5);
      final rotF = r.next() * 12 - 6;
      final rot0 = rotF + (r.next() > .5 ? 28 : -28);
      final e = LrMotion.slam(_p(lb, appear, .22));
      final fl = _flare(lb, appear, .25) * (reduced ? .4 : 1);
      final c = cells[k];
      final box = Rect.fromLTWH(c.dx - 12, c.dy - 16, 164, 182);
      canvas
        ..save()
        ..translate(box.center.dx, box.center.dy)
        ..rotate(LrProps.rad(LrMotion.lerp(rot0, rotF, e)))
        ..scale(LrMotion.lerp(1.5, 1, e));
      final local = Rect.fromCenter(
        center: Offset.zero,
        width: 164,
        height: 182,
      );
      LrProps.boxShadow(
        canvas,
        RRect.fromRectAndRadius(local, Radius.zero),
        dy: 3 + 14 * (1 - e),
        blur: 6 + 20 * (1 - e),
        colour: const Color.fromRGBO(0, 0, 0, .55),
      );
      canvas.drawRect(
        local,
        Paint()
          ..shader = ui.Gradient.linear(
            local.topLeft,
            local.bottomRight.translate(-140, 0),
            const [LrColors.print, LrColors.printShade],
          ),
      );
      final id = ids[(k * ids.length / n).floor() % ids.length];
      LrProps.photo(
        canvas,
        photos.thumb(id),
        Rect.fromLTWH(local.left + 9, local.top + 9, 146, 140),
        bright: 1 + .5 * gl + .5 * fl + (lb > hit ? .1 : 0),
      );
      canvas.restore();
    }
    if (draw > 0) {
      canvas
        ..save()
        ..translate(_bx, _by)
        ..scale(_bs)
        ..translate(-4, -6)
        ..scale(1.04);
      for (final (k, path) in [
        LrBalloon.envelope,
        LrBalloon.neck,
        LrBalloon.ropes,
        LrBalloon.basket,
      ].indexed) {
        LrBalloon.tube(
          canvas,
          [path],
          k == 3 ? LrColors.amber : LrColors.neon,
          width: 2.6,
          glow: 1.4 * g,
          drawn: draw,
          coreWidth: .9 / 2.6,
        );
      }
      canvas.restore();
    }
    canvas.restore();
  }

  /// Two pints swing in and clink on the hit, bounce, part and clink
  /// again, then swing out (`Cheers`).
  void _cheers(Canvas canvas, double lb) {
    if (lb < 7 || lb > 15.6) return;
    final double sep;
    if (lb < 8) {
      sep = 1100 * (1 - LrMotion.inQ(lb - 7));
    } else if (lb < 11) {
      sep = _bounce(lb - 8);
    } else if (lb < 11.6) {
      sep = 90 * LrMotion.enter((lb - 11) / .6);
    } else if (lb < 12) {
      sep = 90 * (1 - LrMotion.inQ((lb - 11.6) / .4));
    } else if (lb < 14) {
      sep = _bounce(lb - 12);
    } else {
      sep = 1200 * LrMotion.inQ((lb - 14) / 1.5);
    }
    const gw = 230.0, gh = 390.0, y = 1380.0;
    LrProps.pint(
      canvas,
      Rect.fromLTWH(400 - gw / 2 - sep / 2, y, gw, gh),
      rot: 13,
    );
    LrProps.pint(
      canvas,
      Rect.fromLTWH(680 - gw / 2 + sep / 2, y, gw, gh),
      rot: -13,
    );
  }

  static double _bounce(double d) =>
      34 * (math.sin(math.pi * d / .5)).abs() * math.exp(-d * 2.4);

  /// The headline in white marker with a red edge, popped in at lb 9.
  void _headline(Canvas canvas, int beats, double lb) {
    final fade = 1 - _p(lb, beats.toDouble(), 1.5 * _b);
    if (fade <= 0 || lb < 9) return;
    final h = words.headline;
    var size = LrType.fit(h, 620, 140, .7);
    TextPainter layout(
      double s,
      Paint? fg,
      List<Shadow>? shadows,
    ) => text.custom(
      'headline|$h|${s.toStringAsFixed(2)}|${fg == null ? 'fill' : 'stroke'}',
      () => TextPainter(
        text: TextSpan(
          text: h,
          style: LrType.hand(
            s,
            color: fg == null ? const Color(0xFFFFFFFF) : null,
            foreground: fg,
            shadows: shadows,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    var fill = layout(size, null, null);
    if (fill.width > 980) {
      size *= 980 / fill.width;
      fill = layout(size, null, null);
    }
    final stroke = layout(
      size,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * .18
        ..strokeJoin = StrokeJoin.round
        ..color = LrColors.headlineStroke,
      const [
        Shadow(
          color: Color.fromRGBO(0, 0, 0, .6),
          offset: Offset(0, 8),
          blurRadius: 20,
        ),
      ],
    );
    final p = LrMotion.pop(_p(lb, 9, .4));
    final reveal = reduced ? 1.0 : _p(lb, 9, .45);
    final opacity = (reduced ? _p(lb, 9, .3) : 1.0) * fade;
    canvas
      ..save()
      ..translate(540, 110 + fill.height / 2)
      ..scale(LrMotion.lerp(1.3, 1, p))
      ..rotate(LrProps.rad(-3));
    final at = Offset(0, -fill.height / 2);
    LrText.draw(
      canvas,
      stroke,
      at,
      anchor: const Offset(.5, 0),
      reveal: reveal,
      opacity: opacity,
    );
    LrText.draw(
      canvas,
      fill,
      at,
      anchor: const Offset(.5, 0),
      reveal: reveal,
      opacity: opacity,
    );
    canvas.restore();
  }

  // --- Ending ----------------------------------------------------------------

  /// The receipt's lines: only real data, no zero counts.
  List<LrReceiptLine> receiptLines(LastRoundStory story) {
    final totals = story.endTotals;
    String dots(String label, String value) =>
        '$label ${'.' * math.max(2, 20 - label.runes.length - value.length - 2)}'
        ' $value';
    final title = story.title.toUpperCase();
    final rule = (text: '-' * 22, size: 38.0, bold: false, centre: true);
    final quote = story.quote?.trim();
    return [
      (
        text: title,
        size: LrType.fit(title, 510, 46, .7),
        bold: true,
        centre: true,
      ),
      (
        text: '${words.weekday} ${words.dayMonth} · ${story.startTime}',
        size: 32,
        bold: false,
        centre: true,
      ),
      rule,
      for (final (label, value) in [
        (words.receiptPlaces, totals.places),
        (words.receiptPhotos, totals.photos),
        (words.receiptNotes, totals.notes),
        (words.receiptHours, totals.hoursOut),
      ])
        if (value > 0)
          (text: dots(label, '$value'), size: 38, bold: false, centre: false),
      rule,
      if (quote != null && quote.isNotEmpty)
        (text: '"${quote.toUpperCase()}"', size: 34, bold: false, centre: true),
      (text: words.receiptTotal, size: 36, bold: true, centre: false),
    ];
  }

  /// When the balloon sticker stamps the receipt, in the Ending's beats.
  static double stampBeat(int lines) => 1.5 + .5 * lines + .5;

  /// The receipt prints a line every half beat, the balloon sticker
  /// stamps it, "Storyni" lights in neon, the signature rises.
  void ending(Canvas canvas, LastRoundStory story, double lb) {
    const rx = 430.0, rw = 600.0, ry = 170.0, lh = 60.0, padT = 76.0;
    final bg = _p(lb, 0, 1.5 * _b);
    final lines = receiptLines(story);
    LrProps.ring(canvas, const Offset(640, 1820), 200, o: .35 * bg);
    final printed = [
      for (var k = 0; k < lines.length; k++)
        if (lb >= 1.5 + .5 * k) k,
    ].length;
    final feed = printed > 0
        ? LrMotion.enter(_p(lb, 1.5 + .5 * (printed - 1), .15))
        : 0.0;
    final rh =
        padT +
        math.max(0, printed - 1 + feed) * lh +
        (printed > 0 ? lh : 0) +
        50 +
        230 * LrMotion.enter(_p(lb, 1.5 + .5 * lines.length, .3));
    if (bg > 0) {
      canvas
        ..save()
        ..saveLayer(
          const Rect.fromLTWH(rx - 40, ry - 80, rw + 80, 1300),
          Paint()..color = Color.fromRGBO(0, 0, 0, bg),
        )
        ..translate(rx, ry);
      final paper = Rect.fromLTWH(0, 0, rw, rh);
      final zig = Path()
        ..moveTo(0, 0)
        ..lineTo(rw, 0)
        ..lineTo(rw, rh);
      for (var x = rw; x > 0; x -= 20) {
        zig
          ..lineTo(x - 10, rh + 10)
          ..lineTo(x - 20, rh);
      }
      zig.close();
      canvas
        ..drawPath(
          zig.shift(const Offset(0, 16)),
          Paint()
            ..color = const Color.fromRGBO(0, 0, 0, .55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
        )
        ..drawPath(
          zig,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              Offset(0, rh),
              const [Color(0xFFF7F4EC), Color(0xFFECE7DC)],
            ),
        )
        ..save()
        ..clipRect(paper);
      for (var k = 0; k < printed; k++) {
        final l = lines[k];
        var p = text.layout(
          l.text,
          LrType.mono(
            l.size,
            color: LrColors.ink,
            weight: l.bold ? 700 : 500,
            letterSpacing: 1,
          ),
        );
        if (p.width > rw - 80) {
          p = text.layout(
            l.text,
            LrType.mono(
              l.size * (rw - 80) / p.width,
              color: LrColors.ink,
              weight: l.bold ? 700 : 500,
              letterSpacing: 1,
            ),
          );
        }
        LrText.draw(
          canvas,
          p,
          Offset(l.centre ? rw / 2 : 40, padT + k * lh),
          anchor: Offset(l.centre ? .5 : 0, 0),
        );
      }
      canvas.restore();
      final stampAt = stampBeat(lines.length);
      if (lb >= stampAt) {
        final st = LrMotion.slam(_p(lb, stampAt, .2));
        canvas
          ..save()
          ..translate(rw / 2, rh - 135)
          ..scale(LrMotion.lerp(1.8, 1, st))
          ..rotate(LrProps.rad(LrMotion.lerp(-30, 12, st)))
          ..saveLayer(
            const Rect.fromLTWH(-130, -130, 260, 260),
            Paint()..color = Color.fromRGBO(0, 0, 0, (st * 3).clamp(0.0, 1.0)),
          );
        LrProps.balloonSticker(canvas, Offset.zero, 200, LrBalloon.sticker);
        canvas
          ..restore()
          ..restore();
      }
      canvas.restore();
      // The clip.
      const clip = Rect.fromLTWH(rx + rw / 2 - 60, ry - 46, 120, 70);
      final r = RRect.fromRectAndRadius(clip, const Radius.circular(10));
      LrProps.boxShadow(
        canvas,
        r,
        dy: 6,
        blur: 12,
        colour: const Color.fromRGBO(0, 0, 0, .5),
      );
      canvas
        ..drawRRect(
          r,
          Paint()
            ..shader = ui.Gradient.linear(
              clip.topCenter,
              clip.bottomCenter,
              const [LrColors.brass, LrColors.brassDark],
            ),
        )
        ..drawCircle(
          Offset(clip.left + 60, clip.top - 12),
          15,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = const Color(0xFF8A6A3A),
        )
        ..restore();
    }
    // "Storyni" in neon, then the name and month.
    final s0 = LrMotion.enter(_p(lb, 8, .5));
    if (s0 > 0) {
      canvas
        ..save()
        ..translate(0, (1 - s0) * 24);
      LrNeonScript.draw(
        canvas,
        text,
        AppConstants.appName,
        const Offset(540, 1300),
        190,
        glow: 1.1,
        opacity: s0,
      );
      canvas.restore();
    }
    final s1 = LrMotion.enter(_p(lb, 8.5, .5));
    if (s1 > 0) {
      final signature = [?story.firstName, words.monthYear].join(' · ');
      LrText.draw(
        canvas,
        text.layout(
          signature,
          LrType.mono(40, color: LrColors.cream, letterSpacing: 3),
        ),
        Offset(540, 1540 + (1 - s1) * 24),
        anchor: const Offset(.5, 0),
        opacity: s1,
      );
    }
  }
}
