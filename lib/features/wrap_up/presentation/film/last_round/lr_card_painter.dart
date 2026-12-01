import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../film_eases.dart';
import 'last_round_scene_spec.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_props.dart';
import 'lr_random.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// A chapter's card (#476): the chalkboard over a contact sheet, or the
/// wall of shame; the receipt tab, the caption band, the progress
/// segments and the marker-circled zooms. Times are local beats `lb`.
class LrCardPainter {
  LrCardPainter({
    required this.text,
    required this.words,
    required this.photos,
    this.reduced = false,
  });

  final LrText text;
  final LrWords words;
  final LrPhotoSource photos;
  final bool reduced;

  void paint(Canvas canvas, LastRoundStory story, LrCardSpec spec, double lb) {
    final c = story.chapters[spec.chapter];
    final tiles = c.cardPhotos.take(spec.look.tiles).toList();
    final rects = spec.look == LrCardKind.chalkboard
        ? sheetTiles(tiles.length)
        : wallTiles(tiles.length);
    final timing = spec.timing;
    if (spec.look == LrCardKind.chalkboard) {
      _board(canvas, spec, lb);
      _tab(canvas, c, spec, lb, bottom: false);
    } else {
      _wall(canvas, lb);
      _tab(canvas, c, spec, lb, bottom: true);
    }
    // The prints pop onto the sheet / get pinned, one after another.
    for (final (k, photo) in tiles.indexed) {
      final appear = spec.look == LrCardKind.chalkboard
          ? 1.5 + .1 * k
          : .5 + .05 * k;
      final p = ((lb - appear) / .35).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final r = LrRandom(LrSeeds.tile(spec.chapter, k));
      final angle = (r.next() - .5) * .07;
      final rect = rects[k];
      final drop = 1 + .25 * (1 - FilmEases.backOut(p));
      LrProps.polaroid(
        canvas,
        text,
        centre: rect.center,
        width: rect.width * drop,
        angle: angle,
        image: photos.thumb(photo.id),
        opacity: math.min(1, p * 2),
        shadowed: tiles.length <= 12,
      );
      if (spec.look == LrCardKind.wall && p >= 1) {
        canvas.drawCircle(
          Offset(rect.center.dx, rect.top + 4),
          9,
          Paint()..color = LrColors.pins[k % LrColors.pins.length],
        );
      }
    }
    if (c.line case final line?) _band(canvas, line, timing.lineStart, lb);
    _progress(canvas, spec, lb);
    for (var z = 0; z < spec.zoomTiles.length; z++) {
      final k = spec.zoomTiles[z];
      if (k >= tiles.length) continue;
      _zoom(canvas, spec, timing, z, rects[k], tiles[k], lb);
    }
  }

  // --- The chalkboard ---------------------------------------------------

  static const board = Rect.fromLTRB(-24, 285, 744, 960);

  void _board(Canvas canvas, LrCardSpec spec, double lb) {
    final slide = FilmEases.power2Out(((lb) / .6).clamp(0.0, 1.0));
    canvas
      ..save()
      ..translate(-80 * (1 - slide), 0);
    LrProps.chalkboard(canvas, board, frame: 20);
    // The chapter number: chalk outline, hatched inside.
    final number = '${spec.chapter + 1}';
    final outline = text.custom(
      'chalk-number|$number',
      () => TextPainter(
        text: TextSpan(
          text: number,
          style: LrType.numeral(
            250,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..color = LrColors.chalk,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    final fill = text.layout(
      number,
      LrType.numeral(250, color: LrColors.chalk),
    );
    final at = Offset(300 - fill.width / 2, 315);
    final write = ((lb - .3) / .8).clamp(0.0, 1.0);
    if (write > 0) {
      final rect = at & fill.size;
      canvas
        ..save()
        ..clipRect(
          Rect.fromLTWH(
            rect.left,
            rect.top,
            rect.width,
            rect.height * write + 1,
          ),
        )
        ..saveLayer(rect.inflate(10), Paint());
      final hatch = Paint()
        ..color = LrColors.chalk.withValues(alpha: .6)
        ..strokeWidth = 4;
      for (var x = rect.left - rect.height; x < rect.right; x += 16) {
        canvas.drawLine(
          Offset(x, rect.bottom),
          Offset(x + rect.height, rect.top),
          hatch,
        );
      }
      // Keep the hatch inside the glyph only.
      canvas.saveLayer(rect.inflate(10), Paint()..blendMode = BlendMode.dstIn);
      fill.paint(canvas, at);
      canvas.restore();
      canvas.restore();
      outline.paint(canvas, at);
      canvas.restore();
    }
    // "ROUND ONE" on two lines when it's two words.
    final title = words.rounds[spec.chapter];
    final lines = _twoLines(title);
    final size = _fitLines(lines, 120, 600);
    for (final (i, line) in lines.indexed) {
      LrText.draw(
        canvas,
        text.layout(line, LrType.chalk(size, color: LrColors.chalk)),
        Offset(54 + (i == 1 ? 30 : 0), 650 + i * size * 1.1),
        reveal: ((lb - 1 - .45 * i) / .6).clamp(0.0, 1.0),
      );
    }
    canvas.restore();
    // A beer mat on the board's corner.
    final mat = ((lb - 1.6) / .4).clamp(0.0, 1.0);
    if (mat > 0) {
      LrProps.beerMat(
        canvas,
        Offset(693, 849 - 40 * (1 - FilmEases.power2Out(mat))),
        200,
        angle: .08,
      );
    }
  }

  static List<String> _twoLines(String title) {
    final words = title.split(' ');
    if (words.length < 2) return [title];
    final cut = (words.length / 2).ceil();
    return [words.take(cut).join(' '), words.skip(cut).join(' ')];
  }

  double _fitLines(List<String> lines, double size, double width) {
    var widest = 0.0;
    for (final l in lines) {
      widest = math.max(
        widest,
        text.layout(l, LrType.chalk(size, color: LrColors.chalk)).width,
      );
    }
    return widest <= width ? size : size * width / widest;
  }

  /// The contact sheet's tiles for [n] prints: rows of 6 (up to 3), the
  /// last row centred; 1–3 prints larger.
  static List<Rect> sheetTiles(int n) {
    if (n <= 0) return const [];
    if (n <= 3) {
      const w = 300.0;
      final left = (1080 - (n * w + (n - 1) * 30)) / 2;
      return [
        for (var k = 0; k < n; k++)
          Rect.fromLTWH(left + k * (w + 30), 1080, w, w * 1.14),
      ];
    }
    const w = 168.0;
    const gap = 9.0;
    final rows = (n / 6).ceil().clamp(1, 3);
    final top = switch (rows) {
      3 => 948.0,
      2 => 1056.0,
      _ => 1150.0,
    };
    return [
      for (var k = 0; k < n; k++)
        () {
          final row = k ~/ 6;
          final inRow = math.min(6, n - row * 6);
          final left = (1080 - (inRow * w + (inRow - 1) * gap)) / 2;
          return Rect.fromLTWH(
            left + (k % 6) * (w + gap),
            top + row * 200,
            w,
            w * 1.14,
          );
        }(),
    ];
  }

  // --- The wall of shame ------------------------------------------------

  static const cork = Rect.fromLTRB(21, 390, 1059, 1395);

  void _wall(Canvas canvas, double lb) {
    // The kraft sign.
    final sign = ((lb) / .5).clamp(0.0, 1.0);
    canvas
      ..save()
      ..translate(532, 190)
      ..rotate(-.02)
      ..scale(.9 + .1 * FilmEases.backOut(sign));
    final paper = Rect.fromCenter(center: Offset.zero, width: 585, height: 290);
    LrProps.receipt(canvas, paper, zigTop: true, colour: LrColors.kraft);
    final lines = _twoLines(words.wallOfShame);
    final size = _fitLines(lines, 92, 520);
    for (final (i, line) in lines.indexed) {
      LrText.draw(
        canvas,
        text.layout(line, LrType.chalk(size, color: const Color(0xFF1E140C))),
        Offset(0, (i - (lines.length - 1) / 2) * size * 1.05),
        anchor: const Offset(.5, .5),
        opacity: sign,
      );
    }
    canvas.restore();
    // The corkboard.
    final frame = RRect.fromRectAndRadius(cork, const Radius.circular(8));
    LrProps.shadow(canvas, frame, blur: 18);
    canvas.drawRRect(frame, Paint()..color = LrColors.frameDark);
    final inner = cork.deflate(16);
    canvas.drawRect(inner, Paint()..color = LrColors.cork);
    final r = LrRandom(4761);
    final speck = Paint()..color = LrColors.corkDark.withValues(alpha: .5);
    for (var k = 0; k < 420; k++) {
      canvas.drawCircle(
        Offset(
          inner.left + r.next() * inner.width,
          inner.top + r.next() * inner.height,
        ),
        1.5 + 2.5 * r.next(),
        speck,
      );
    }
    // String lights across the top, lit one by one.
    final wire = Path()
      ..moveTo(inner.left - 10, inner.top + 20)
      ..quadraticBezierTo(
        inner.center.dx,
        inner.top + 80,
        inner.right + 10,
        inner.top + 20,
      );
    canvas.drawPath(
      wire,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF1A1410),
    );
    final metric = wire.computeMetrics().first;
    const bulbs = 13;
    for (var k = 0; k < bulbs; k++) {
      final pos = metric
          .getTangentForOffset(metric.length * (k + .5) / bulbs)!
          .position
          .translate(0, 12);
      final on = ((lb - .2 - .05 * k) / .2).clamp(0.0, 1.0);
      final glow = on * (reduced ? .8 : .7 + .3 * math.sin(lb * 2 + k));
      canvas
        ..drawCircle(
          pos,
          26,
          Paint()
            ..color = LrColors.bulb.withValues(alpha: .35 * glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        )
        ..drawCircle(
          pos,
          8,
          Paint()
            ..color = Color.lerp(const Color(0xFF5A4A30), LrColors.bulb, on)!,
        );
    }
  }

  /// The wall's pinned prints for [n] photos: up to 6 × 4, fewer columns
  /// and bigger prints for a smaller chapter.
  static List<Rect> wallTiles(int n) {
    if (n <= 0) return const [];
    final cols = n <= 4
        ? 2
        : n <= 9
        ? 3
        : n <= 16
        ? 4
        : 6;
    final rows = (n / cols).ceil();
    final inner = cork.deflate(30);
    final top = inner.top + 70;
    final cellW = inner.width / cols;
    final cellH = (inner.bottom - top) / rows;
    final w = math.min(cellW * .9, cellH * .86 / 1.14);
    return [
      for (var k = 0; k < n; k++)
        () {
          final row = k ~/ cols;
          final inRow = math.min(cols, n - row * cols);
          final left = inner.left + (inner.width - inRow * cellW) / 2;
          return Rect.fromCenter(
            center: Offset(
              left + (k % cols + .5) * cellW,
              top + (row + .5) * cellH,
            ),
            width: w,
            height: w * 1.14,
          );
        }(),
    ];
  }

  // --- Shared -----------------------------------------------------------

  /// The receipt tab: "CH 01/03", the chapter's title, its times. Hangs
  /// from the top (chalkboard card) or sits bottom-left (wall).
  void _tab(
    Canvas canvas,
    LrChapter c,
    LrCardSpec spec,
    double lb, {
    required bool bottom,
  }) {
    final p = FilmEases.power2Out(((lb - .5) / .5).clamp(0.0, 1.0));
    if (p <= 0) return;
    final style = LrType.mono(bottom ? 26 : 30, color: LrColors.ink);
    final lines = bottom
        ? [
            '${words.tags[spec.chapter]} · ${c.title.toUpperCase()}',
            '${c.from} – ${c.to}',
          ]
        : [
            words.tags[spec.chapter],
            c.title.toUpperCase(),
            '${c.from} – ${c.to}',
          ];
    final painters = [
      for (final l in lines) text.layout(l, style, maxWidth: 560),
    ];
    final width = painters.fold(0.0, (w, t) => math.max(w, t.width)) + 60;
    final height =
        painters.fold(0.0, (h, t) => h + t.height) + (bottom ? 36 : 60);
    final rect = bottom
        ? Rect.fromLTWH(30, 1425 + 30 * (1 - p), width, height)
        : Rect.fromLTWH(90, -12 - height * (1 - p), width, height);
    LrProps.receipt(canvas, rect, zigBottom: !bottom);
    var y = rect.top + (bottom ? 18 : 24);
    for (final t in painters) {
      LrText.draw(canvas, t, Offset(rect.left + 30, y));
      y += t.height;
    }
  }

  /// The caption band: the user's line typed in mono capitals. Long lines
  /// wrap; the band grows upward.
  void _band(Canvas canvas, String line, double start, double lb) {
    final shown = ((lb - start) / .4).clamp(0.0, 1.0);
    if (shown <= 0) return;
    final style = LrType.mono(
      34,
      color: LrColors.ink,
      weight: 600,
      letterSpacing: 2,
    );
    final lines = _wrap(line.toUpperCase(), style, 990);
    final lineHeight = text.layout('X', style).height;
    final height = 52 + lines.length * lineHeight;
    final rect = Rect.fromLTRB(0, 1696 - height, 1080, 1696);
    canvas.drawRect(
      rect,
      Paint()..color = LrColors.receipt.withValues(alpha: .93 * shown),
    );
    var typed = (lb - start - .2) * 11;
    for (final (i, l) in lines.indexed) {
      LrText.typed(
        canvas,
        text.layout(l, style),
        Offset(42, rect.top + 26 + i * lineHeight),
        typed,
      );
      typed -= l.runes.length + 1;
    }
  }

  List<String> _wrap(String s, TextStyle style, double width) {
    final lines = <String>[];
    var line = '';
    for (final word in s.split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final next = line.isEmpty ? word : '$line $word';
      if (line.isNotEmpty && text.layout(next, style).width > width) {
        lines.add(line);
        line = word;
      } else {
        line = next;
      }
    }
    if (line.isNotEmpty) lines.add(line);
    return lines;
  }

  /// One segment per chapter at the bottom: the done ones full, this one
  /// filling over the card.
  void _progress(Canvas canvas, LrCardSpec spec, double lb) {
    final n = spec.chapters;
    const gap = 12.0;
    final w = math.min(210.0, (972 - gap * (n - 1)) / n);
    for (var i = 0; i < n; i++) {
      final rect = Rect.fromLTWH(54 + i * (w + gap), 1810, w, 10);
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = LrColors.chalkYellow.withValues(alpha: .7),
      );
      final fill = i < spec.chapter
          ? 1.0
          : i == spec.chapter
          ? ((lb - .5) / 2).clamp(0.0, 1.0)
          : 0.0;
      if (fill > 0) {
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, rect.width * fill, rect.height),
          Paint()..color = LrColors.chalkYellow,
        );
      }
    }
  }

  /// Zoom [z]: the marker circles its tile, then the print flies up big
  /// with its caption (or its time), holds and flies back.
  void _zoom(
    Canvas canvas,
    LrCardSpec spec,
    LrCardTiming timing,
    int z,
    Rect tile,
    LrPhoto photo,
    double lb,
  ) {
    final start = timing.zoomStart(z);
    final length = timing.zoomLength(z);
    final lead = timing.circleLead;
    final circle = ((lb - (start - lead)) / (lead * .8)).clamp(0.0, 1.0);
    final afterEnd = lb - (start + length);
    if (circle > 0 && afterEnd < .5) {
      LrProps.markerCircle(
        canvas,
        tile.inflate(tile.width * .12),
        circle,
        opacity: afterEnd > 0 ? 1 - afterEnd / .5 : 1,
      );
      if (!reduced) {
        LrProps.glint(
          canvas,
          tile.center.translate(tile.width * .15, -tile.height * .2),
          tile.width * .55,
          1 - ((lb - (start - lead)) / lead).clamp(0.0, 1.0),
        );
      }
    }
    const fly = .35;
    final inP = ((lb - start) / fly).clamp(0.0, 1.0);
    final outP = ((lb - (start + length - fly)) / fly).clamp(0.0, 1.0);
    if (inP <= 0 || outP >= 1) return;
    final p = FilmEases.power2Out(inP) * (1 - FilmEases.power2In(outP));
    final big = spec.look == LrCardKind.chalkboard
        ? (centre: const Offset(540, 945), width: 960.0, angle: -.03)
        : (centre: const Offset(532, 920), width: 915.0, angle: .015);
    // The room dims a little behind the print.
    canvas.drawRect(
      const Rect.fromLTWH(-40, -40, 1160, 2000),
      Paint()..color = Color.fromRGBO(10, 4, 2, .35 * p),
    );
    LrProps.polaroid(
      canvas,
      text,
      centre: Offset.lerp(tile.center, big.centre, p)!,
      width: tile.width + (big.width - tile.width) * p,
      angle: big.angle * p,
      image: photos.large(photo.id) ?? photos.thumb(photo.id),
      label: photo.label,
    );
  }
}
