import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'last_round_scene_spec.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_beat.dart';
import 'lr_motion.dart';
import 'lr_props.dart';
import 'lr_random.dart';
import 'lr_text.dart';
import 'lr_textures.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// A chapter's card (#476), ported from `last-round.jsx` `ChapterCard`
/// and `WallOfShame` (LAST_ROUND_SPEC §5.3, §5.3b). [lb] is the card's
/// local beat; durations the prototype gives in seconds stay seconds.
class LrCardPainter {
  LrCardPainter({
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

  /// `P(T, b(at) + extra, length)` with [length] in seconds.
  double _p(double lb, double at, double length, [double extra = 0]) =>
      LrMotion.p(lb * _b, at * _b + extra, length);

  double _flare(double lb, double at, double tau) =>
      LrMotion.flare(lb * _b, at * _b, tau);

  void paint(Canvas canvas, LastRoundStory story, LrCardSpec spec, double lb) {
    final out = 1 - LrMotion.p(lb * _b, spec.beats * _b - .18, .18);
    if (out <= 0) return;
    if (out < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, out));
    }
    if (spec.look == LrCardKind.chalkboard) {
      _card(canvas, story, spec, lb);
    } else {
      _wall(canvas, story, spec, lb);
    }
    if (out < 1) canvas.restore();
  }

  // --- The chalkboard card ---------------------------------------------

  /// The contact sheet (`cardTiles`): 156 × 180 prints, rows of 6.
  static List<Rect> sheetTiles(int count) {
    const pw = 156.0, ph = 180.0, px = 168.0, py = 196.0;
    const x0 = (1080 - (6 * px - 12)) / 2;
    final rows = (count / 6).ceil();
    final y0 = 958 + math.max(0, (588 - rows * py) / 2);
    return [
      for (var k = 0; k < count; k++)
        Rect.fromLTWH(x0 + (k % 6) * px, y0 + (k ~/ 6) * py, pw, ph),
    ];
  }

  void _card(Canvas canvas, LastRoundStory story, LrCardSpec spec, double lb) {
    final c = story.chapters[spec.chapter];
    final n = spec.chapter + 1;
    final timing = spec.timing;
    final fl0 = _flare(lb, 0, reduced ? .4 : .16);
    final count = LrCardKind.chalkboard.shownFor(c.cardPhotos.length);
    final tiles = sheetTiles(count);
    double tileRot(int k) => LrRandom(n * 500 + k).next() * 6 - 3;

    LrProps.board(canvas, const Rect.fromLTWH(-30, 300, 770, 660));
    LrProps.ring(canvas, const Offset(60, 1260), 240, o: .3);
    LrProps.ring(canvas, const Offset(1020, 1180), 220, o: .3);
    _numeral(canvas, '$n', lb, fl0);
    _round(canvas, words.rounds[spec.chapter], lb);
    _coaster(canvas, lb);
    final drop = (1 - LrMotion.enter(_p(lb, .5, .3))) * -260;
    canvas
      ..save()
      ..translate(0, drop);
    LrProps.tornTag(
      canvas,
      text,
      '${words.tags[spec.chapter]}\n${c.title.toUpperCase()}\n'
      '${c.from} – ${c.to}',
      const Offset(70, 16),
      width: 500,
    );
    canvas.restore();
    _band(canvas, spec, lb);

    // Highlights: one a beat from lb 4 until the first zoom.
    final hlEnd = timing.highlightsEnd;
    final hl = <(int, double)>[];
    for (var j = 0; j <= lb.floor() - 4 && 4 + j < hlEnd && count > 0; j++) {
      var k = (LrRandom(n * 1000 + j).next() * count).floor();
      if (hl.isNotEmpty && k == hl.last.$1) k = (k + 3) % count;
      hl.add((k, 4.0 + j));
    }
    ({double h, int age, double at}) hlOf(int k) {
      if (timing.zooms > 0 && lb >= hlEnd) return (h: 0, age: 0, at: 0);
      for (var q = hl.length - 1, age = 0; q >= 0 && age < 3; q--, age++) {
        if (hl[q].$1 == k) {
          final base = const [1.0, .5, .25][age];
          final h = reduced ? base * _p(lb, hl[q].$2, .15) : base;
          return (h: h, age: age, at: hl[q].$2);
        }
      }
      return (h: 0, age: 0, at: 0);
    }

    final pops = <(Offset, double, double)>[];
    final lifted = <int>[];
    for (var pass = 0; pass < 2; pass++) {
      for (var k = 0; k < count; k++) {
        final hk = hlOf(k);
        if ((hk.h > 0) != (pass == 1)) continue;
        final p = _p(lb, 2, .28, .03 * k);
        if (p <= 0) continue;
        final e = LrMotion.enter(p);
        final r = tiles[k];
        final fl = hk.h > 0 && hk.age == 0
            ? _flare(lb, hk.at, .3) * (reduced ? .4 : 1)
            : 0.0;
        LrProps.print(
          canvas,
          text,
          rect: r.translate(0, -(1 - e) * 40),
          image: photos.thumb(c.cardPhotos[k].id),
          rot: tileRot(k) * (1 - .7 * hk.h),
          scale: LrMotion.lerp(1.3, 1, e) * (1 + .1 * hk.h),
          opacity: (p * 3).clamp(0.0, 1.0),
          lift: .2 + .8 * hk.h,
          flash: fl,
          bright: 1 + .25 * hk.h,
        );
        if (hk.h > 0 && hk.age == 0) {
          lifted.add(k);
          LrProps.markerCircle(
            canvas,
            r.inflate(18),
            _p(lb, hk.at, .2),
          );
        }
        if (fl > .02) {
          pops.add((
            Offset(r.left + r.width * .75, r.top + r.height * .25),
            r.width * 2.2,
            fl,
          ));
        }
      }
    }
    _strip(canvas, c.line, lb);
    _progress(canvas, spec, lb);

    // Zooms.
    for (var z = 0; z < spec.zoomTiles.length; z++) {
      final k = spec.zoomTiles[z];
      if (k >= count) continue;
      final at = timing.zoomStart(z);
      final len = timing.zoomLength(z);
      if (lb < at || lb > at + len) continue;
      final r0 = tiles[k];
      final zz =
          LrMotion.enter(_p(lb, at + .5, .5 * _b)) *
          (1 - LrMotion.scroll(_p(lb, at + len - .5, .5 * _b)));
      final rect = Rect.fromLTWH(
        LrMotion.lerp(r0.left, 90, zz),
        LrMotion.lerp(r0.top, 430, zz),
        LrMotion.lerp(r0.width, 900, zz),
        LrMotion.lerp(r0.height, 1030, zz),
      );
      final k0 = reduced ? .4 : 1.0;
      final fl = k0 * math.max(_flare(lb, at, .25), _flare(lb, at + .5, .3));
      canvas.drawRect(
        const Rect.fromLTWH(-60, -60, 1200, 2040),
        Paint()..color = Color.fromRGBO(12, 5, 2, .72 * zz),
      );
      pops.add((r0.center, 320, k0 * _flare(lb, at, .25)));
      final photo = c.cardPhotos[k];
      LrProps.print(
        canvas,
        text,
        rect: rect,
        image: photos.large(photo.id) ?? photos.thumb(photo.id),
        rot: LrMotion.lerp(tileRot(k), -2, zz),
        lift: zz,
        flash: fl,
        kb: .08 * zz * (1 - _p(lb, at + 1, (len - 1) * _b)),
        label: photo.label,
        labelSize: rect.width * .075,
        labelOpacity: _p(lb, at + 1, .3),
      );
    }
    for (final (c, s, a) in pops) {
      LrProps.flashPop(canvas, c, s, a);
    }
    // The card's own flash, top right.
    final cf = (reduced ? .12 : .35) * fl0;
    if (cf > .005) {
      const centre = Offset(1080 * .82, 1920 * .12);
      final radius = math.sqrt(centre.dx * centre.dx + 1690 * 1690);
      canvas.drawRect(
        const Rect.fromLTWH(-60, -60, 1200, 2040),
        Paint()
          ..shader = ui.Gradient.radial(
            centre,
            radius,
            [
              Color.fromRGBO(255, 255, 255, cf),
              Color.fromRGBO(255, 214, 160, .5 * cf),
              const Color.fromRGBO(255, 180, 100, 0),
            ],
            const [0, .22, .62],
          ),
      );
    }
  }

  /// The chapter number in IBM Plex Mono 700, 330 px: a chalk outline,
  /// hatched at −55°, slammed in top to bottom.
  void _numeral(Canvas canvas, String n, double lb, double fl0) {
    final reveal = reduced ? 1.0 : LrMotion.slam(_p(lb, 0, .25));
    final opacity = reduced ? _p(lb, 0, .3) : 1.0;
    if (reveal <= 0 || opacity <= 0) return;
    TextPainter glyph(String key, Paint paint) => text.custom(
      'numeral|$key|$n',
      () => TextPainter(
        text: TextSpan(
          text: n,
          style: LrType.mono(
            330,
            foreground: paint,
            weight: 700,
            letterSpacing: 0,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    final stroke = glyph(
      'stroke',
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = LrColors.chalk,
    );
    final fill = glyph('fill', Paint()..color = const Color(0xFFFFFFFF));
    const at = Offset(200, 290);
    final box = at & stroke.size;
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          box.left - 20,
          box.top - 20,
          box.right + 20,
          box.top + (box.height + 20) * reveal,
        ),
      )
      ..translate(box.left, box.bottom)
      ..scale(1 + .05 * fl0)
      ..translate(-box.left, -box.bottom);
    if (opacity < 1) {
      canvas.saveLayer(
        box.inflate(30),
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
    }
    LrChalkMask.draw(canvas, box, () {
      // The hatch, kept inside the glyph.
      canvas.saveLayer(box.inflate(10), Paint());
      fill.paint(canvas, at);
      canvas
        ..save()
        ..translate(box.center.dx, box.center.dy)
        ..rotate(LrProps.rad(-55));
      final hatch = Paint()
        ..color = LrColors.chalk.withValues(alpha: .55)
        ..blendMode = BlendMode.srcIn;
      final span = box.longestSide;
      for (var y = -span; y < span; y += 11) {
        canvas.drawRect(Rect.fromLTWH(-span, y, 2 * span, 3), hatch);
      }
      canvas
        ..restore()
        ..restore();
      stroke.paint(canvas, at);
    });
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  /// "ROUND / ONE" in chalk on two lines, the second indented a space.
  void _round(Canvas canvas, String title, double lb) {
    final parts = title.split(' ');
    final first = parts.length > 1 ? parts.first : title;
    final rest = parts.length > 1 ? parts.skip(1).join(' ') : '';
    final lines = rest.isEmpty ? first : '$first\n $rest';
    final size = LrType.fit(first, 520, 140, .72);
    var p = text.layout(
      lines,
      LrType.hand(
        size,
        color: LrColors.chalk,
        height: .98,
        shadows: const [Shadow(color: Color(0xFFFFFFFF), blurRadius: 2)],
      ),
    );
    if (p.width > 560) {
      p = text.layout(
        lines,
        LrType.hand(
          size * 560 / p.width,
          color: LrColors.chalk,
          height: .98,
          shadows: const [Shadow(color: Color(0xFFFFFFFF), blurRadius: 2)],
        ),
      );
    }
    LrChalkMask.text(
      canvas,
      p,
      const Offset(70, 640),
      reveal: reduced ? 1 : _p(lb, 1, .5),
      opacity: reduced ? _p(lb, 1, .3) : 1,
    );
  }

  /// The square coaster on the board's corner.
  void _coaster(Canvas canvas, double lb) {
    final s = LrMotion.pop(_p(lb, 1.5, .4));
    if (s <= 0) return;
    canvas
      ..save()
      ..translate(700, 850)
      ..rotate(LrProps.rad(5))
      ..scale(s);
    final r = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-110, -110, 220, 220),
      const Radius.circular(16),
    );
    LrProps.boxShadow(
      canvas,
      r,
      dy: 10,
      blur: 20,
      colour: const Color.fromRGBO(0, 0, 0, .5),
    );
    canvas
      ..drawRRect(
        r,
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(-22, -33),
            200,
            const [LrColors.coaster, LrColors.coasterShade],
          ),
      )
      ..drawCircle(
        const Offset(-5, -5),
        71,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = const Color.fromRGBO(140, 90, 40, .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .5),
      )
      ..restore();
  }

  /// The dark band along the bottom.
  static void _band(Canvas canvas, LrCardSpec spec, double lb) {
    const band = Rect.fromLTWH(-60, 1690, 1200, 290);
    canvas
      ..drawRect(
        band.shift(const Offset(0, -6)),
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawRect(
        band,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 1690),
            const Offset(0, 1920),
            const [LrColors.band, LrColors.bandDark],
          ),
      );
  }

  /// The chapter's line on a strip of receipt that slides in at lb 4 and
  /// types a character a frame. One line, sized to fit: never cut.
  void _strip(Canvas canvas, String? line, double lb) {
    final note = line?.trim().toUpperCase();
    if (note == null || note.isEmpty) return;
    final slide = LrMotion.enter(LrMotion.p(lb * _b, 4 * _b - .15, .3));
    if (slide <= 0) return;
    canvas
      ..save()
      ..translate((1 - slide) * -1100, 0);
    const strip = Rect.fromLTWH(0, 1576, 1080, 96);
    LrProps.boxShadow(
      canvas,
      RRect.fromRectAndRadius(strip, Radius.zero),
      dy: 8,
      blur: 18,
      colour: const Color.fromRGBO(0, 0, 0, .5),
    );
    canvas.drawRect(
      strip,
      Paint()
        ..shader = ui.Gradient.linear(
          strip.topCenter,
          strip.bottomCenter,
          const [LrColors.notebook, Color(0xFFE6E0D4)],
        ),
    );
    var size = LrType.fit(note, 960, 36, .6);
    var p = text.layout(note, LrType.mono(size, color: LrColors.ink));
    if (p.width > 960) {
      size *= 960 / p.width;
      p = text.layout(note, LrType.mono(size, color: LrColors.ink));
    }
    final typed = ((lb * _b - 4 * _b) * LrBeat.fps).floorToDouble();
    LrText.typed(
      canvas,
      p,
      Offset(60, strip.center.dy - p.height / 2),
      typed,
    );
    canvas.restore();
  }

  /// One amber segment per chapter: the done ones full, this one filling.
  void _progress(Canvas canvas, LrCardSpec spec, double lb) {
    final o = _p(lb, 3, .4);
    if (o <= 0) return;
    final total = spec.chapters;
    final w = (628 - (total - 1) * 10) / total;
    for (var k = 0; k < total; k++) {
      final r = Rect.fromLTWH(72 + k * (w + 10), 1790, w, 22);
      final fill = k < spec.chapter
          ? 1.0
          : k == spec.chapter
          ? LrMotion.enter(_p(lb, 3, 2 * _b))
          : 0.0;
      if (fill > 0) {
        final f = Rect.fromLTWH(r.left, r.top, r.width * fill, r.height);
        canvas
          ..drawRect(
            f,
            Paint()
              ..color = LrColors.amber.withValues(alpha: o)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
          )
          ..drawRect(f, Paint()..color = LrColors.amber.withValues(alpha: o));
      }
      canvas.drawRect(
        r.deflate(1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = LrColors.amber.withValues(alpha: o),
      );
    }
  }

  // --- The wall of shame -------------------------------------------------

  static const _wallX = 40.0, _wallY = 410.0, _wallW = 1000.0;
  static const _pw = 150.0, _ph = 196.0;

  /// The wall's prints for [count]: the jittered grid, their tilt, pin
  /// colour and whether they're taped (`WallOfShame` tiles).
  static List<({Rect rect, double rot, Color pin, bool tape})> wallTiles(
    int chapter,
    int count,
  ) {
    const px = 163.0, py = 226.0;
    const x0 = _wallX + (_wallW - (6 * px - 13)) / 2, y0 = _wallY + 44;
    final n = chapter + 1;
    return [
      for (var k = 0; k < count; k++)
        () {
          final r = LrRandom(n * 600 + k);
          final x = x0 + (k % 6) * px + (r.next() * 10 - 5);
          final y = y0 + (k ~/ 6) * py + (r.next() * 10 - 5);
          final rot = r.next() * 6 - 3;
          final pin = LrColors.pins[(r.next() * 4).floor()];
          return (
            rect: Rect.fromLTWH(x, y, _pw, _ph),
            rot: rot,
            pin: pin,
            tape: r.next() > .8,
          );
        }(),
    ];
  }

  void _wall(Canvas canvas, LastRoundStory story, LrCardSpec spec, double lb) {
    final c = story.chapters[spec.chapter];
    final earlier = story.earlierPhotos(spec.chapter);
    final own = c.cardPhotos;
    final count = LrCardKind.wall.shownFor(own.length, earlier: earlier.length);
    final rows = (count / 6).ceil();
    final bh = rows * 226.0 + 70;
    final tiles = wallTiles(spec.chapter, count);
    LrPhoto photoOf(int k) => k < own.length
        ? own[k]
        : earlier[(k - own.length) % math.max(1, earlier.length)];
    final timing = spec.timing;

    _cork(canvas, Rect.fromLTWH(_wallX, _wallY, _wallW, bh));
    for (final (k, tile) in tiles.indexed) {
      final p = _p(lb, .25, .25, .025 * k);
      if (p <= 0) continue;
      final e = LrMotion.slam(p);
      LrProps.print(
        canvas,
        text,
        rect: tile.rect,
        image: photos.thumb(photoOf(k).id),
        rot: tile.rot + (1 - e) * 10,
        scale: LrMotion.lerp(1.25, 1, e),
        opacity: (p * 4).clamp(0.0, 1.0),
        lift: .15 + .6 * (1 - e),
        bright: .9,
        tape: tile.tape ? -4 : null,
      );
      if (!tile.tape) _pin(canvas, tile.rect, tile.pin, e);
    }
    // The wire and the bulbs.
    canvas.drawPath(
      Path()
        ..moveTo(40, _wallY + 20)
        ..quadraticBezierTo(540, _wallY + 140, 1040, _wallY + 20),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF1A0E08),
    );
    final env = beat.pulse(lb * _b);
    for (var k = 0; k < 9; k++) {
      final f = (k + .5) / 9;
      final at = Offset(
        LrMotion.lerp(60, 1020, f),
        _wallY + 30 + 240 * f * (1 - f),
      );
      final glow = at.translate(0, 10);
      canvas
        ..drawCircle(
          glow,
          60,
          Paint()
            ..shader = ui.Gradient.radial(
              glow,
              60,
              [
                Color.fromRGBO(255, 200, 110, .75 * (.75 + .25 * env)),
                const Color.fromRGBO(255, 170, 70, 0),
              ],
              const [0, .62],
            ),
        )
        ..drawOval(
          Rect.fromLTWH(at.dx - 10, at.dy - 4, 20, 28),
          Paint()
            ..shader = ui.Gradient.radial(
              at.translate(0, 13),
              16,
              const [Color(0xFFFFF6D8), LrColors.bulb],
            ),
        );
    }
    _sign(canvas, lb);
    final slipTop = math.min(1650.0, _wallY + bh + 30);
    LrProps.slip(
      canvas,
      text,
      '${words.tags[spec.chapter]} · ${c.title.toUpperCase()}\n'
      '${c.from} – ${c.to}',
      Offset(48, slipTop),
      size: 34,
      rot: -1.5,
      opacity: _p(lb, 1, .3),
    );

    // Zooms: a neon circle and arrow find the print, then it flies up.
    final pops = <(Offset, double)>[];
    for (var z = 0; z < spec.zoomTiles.length; z++) {
      final k = spec.zoomTiles[z];
      if (k >= count) continue;
      final at = timing.zoomStart(z);
      final len = timing.zoomLength(z);
      if (lb < at || lb > at + len) continue;
      final t0 = tiles[k];
      final zz =
          LrMotion.enter(_p(lb, at + .5, .5 * _b)) *
          (1 - LrMotion.scroll(_p(lb, at + len - .5, .5 * _b)));
      final rect = Rect.fromLTWH(
        LrMotion.lerp(t0.rect.left, 90, zz),
        LrMotion.lerp(t0.rect.top, 430, zz),
        LrMotion.lerp(_pw, 900, zz),
        LrMotion.lerp(_ph, 1030, zz),
      );
      final k0 = reduced ? .4 : 1.0;
      final fl = k0 * math.max(_flare(lb, at, .25), _flare(lb, at + .5, .3));
      canvas.drawRect(
        const Rect.fromLTWH(-60, -60, 1200, 2040),
        Paint()..color = Color.fromRGBO(12, 5, 2, .72 * zz),
      );
      final cx = t0.rect.center.dx, cy = t0.rect.center.dy;
      const r = 150.0;
      final mark = 1 - _p(lb, at + .5, .25);
      final ap = _p(lb, at, .25);
      if (mark > 0) {
        LrProps.markerCircle(
          canvas,
          Rect.fromCircle(center: Offset(cx, cy), radius: r),
          ap,
          colour: LrColors.neon,
          stroke: 7,
          opacity: mark,
          neon: true,
        );
        _arrow(canvas, cx, cy, r, ap, mark);
      }
      final photo = photoOf(k);
      LrProps.print(
        canvas,
        text,
        rect: rect,
        image: photos.large(photo.id) ?? photos.thumb(photo.id),
        rot: LrMotion.lerp(t0.rot, -2, zz),
        lift: zz,
        flash: fl,
        kb: .06 * zz,
        label: photo.label,
        labelSize: rect.width * .075,
        labelOpacity: _p(lb, at + 1, .25),
      );
      pops.add((Offset(cx, cy), k0 * _flare(lb, at, .25)));
    }
    for (final (c, a) in pops) {
      LrProps.flashPop(canvas, c, 320, a);
    }
  }

  /// The corkboard: an 18 px wooden frame, cork with two dot patterns.
  static void _cork(Canvas canvas, Rect rect) {
    final outer = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    LrProps.boxShadow(
      canvas,
      outer,
      dy: 20,
      blur: 40,
      colour: const Color.fromRGBO(0, 0, 0, .6),
    );
    canvas.drawRRect(outer, Paint()..color = LrColors.corkFrame);
    final inner = rect.deflate(18);
    canvas
      ..save()
      ..clipRect(inner)
      ..drawRect(
        inner,
        Paint()
          ..shader = ui.Gradient.linear(
            inner.topCenter,
            inner.bottomCenter,
            const [LrColors.cork, LrColors.corkDark],
          ),
      );
    final dark = Paint()..color = const Color.fromRGBO(60, 30, 10, .28);
    final light = Paint()..color = const Color.fromRGBO(255, 220, 170, .2);
    for (var y = inner.top + 3.5; y < inner.bottom; y += 7) {
      for (var x = inner.left + 3.5; x < inner.right; x += 7) {
        canvas.drawCircle(Offset(x, y), 1.2, dark);
      }
    }
    for (var y = inner.top + 8.5; y < inner.bottom; y += 9) {
      for (var x = inner.left + 7.5; x < inner.right; x += 9) {
        canvas.drawCircle(Offset(x, y), 1.2, light);
      }
    }
    final inset = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(inner.inflate(40))
      ..addRect(inner);
    canvas
      ..drawPath(
        inset,
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
      )
      ..restore();
  }

  static void _pin(Canvas canvas, Rect print, Color colour, double e) {
    final c = Offset(print.center.dx, print.top + 3);
    canvas
      ..drawCircle(
        c.translate(0, 3),
        9,
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, .5 * e)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..drawCircle(
        c,
        9,
        Paint()
          ..shader = ui.Gradient.radial(
            c.translate(-2.7, -2.7),
            12.7,
            [
              const Color(0x88FFFFFF).withValues(alpha: .53 * e),
              colour.withValues(alpha: e),
            ],
            const [0, .45],
          ),
      );
  }

  /// "THE WALL / OF SHAME" on a torn kraft sign that slams down.
  void _sign(Canvas canvas, double lb) {
    final e = LrMotion.slam(_p(lb, 0, .3));
    if (e <= 0) return;
    const w = 580.0, h = 300.0;
    canvas
      ..save()
      ..translate(250 + w / 2, 70 + h / 2 + (1 - e) * -420)
      ..rotate(LrProps.rad(-1.5))
      ..translate(-w / 2, -h / 2);
    const pts = [
      (0.0, .04), (.06, 0.0), (.40, .02), (.72, 0.0), (1.0, .03), //
      (.98, .40), (1.0, .78), (.97, 1.0), (.60, .97), (.30, 1.0),
      (.02, .97), (0.0, .60),
    ];
    final torn = Path()..moveTo(pts[0].$1 * w, pts[0].$2 * h);
    for (final (x, y) in pts.skip(1)) {
      torn.lineTo(x * w, y * h);
    }
    torn.close();
    canvas.drawPath(
      torn,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(w * .4, h * .3),
          w * .75,
          const [LrColors.sign, LrColors.signDark],
        ),
    );
    final lines = _halves(words.wallOfShame);
    var p = text.layout(
      lines,
      LrType.hand(96, color: LrColors.signInk),
      align: TextAlign.center,
    );
    if (p.width > w - 40 || p.height > h - 20) {
      final k = math.min((w - 40) / p.width, (h - 20) / p.height);
      p = text.layout(
        lines,
        LrType.hand(96 * k, color: LrColors.signInk),
        align: TextAlign.center,
      );
    }
    LrText.draw(
      canvas,
      p,
      const Offset(w / 2, h / 2),
      anchor: const Offset(.5, .5),
    );
    canvas.restore();
  }

  /// "THE WALL OF SHAME" as "THE WALL\nOF SHAME".
  static String _halves(String s) {
    final w = s.split(' ');
    if (w.length < 2) return s;
    final cut = (w.length / 2).ceil();
    return '${w.take(cut).join(' ')}\n${w.skip(cut).join(' ')}';
  }

  /// The neon arrow curving in to the circled print.
  static void _arrow(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    double ap,
    double opacity,
  ) {
    final side = cx > 540 ? -1.0 : 1.0;
    final v = cy < 900 ? -1.0 : 1.0;
    final sx = cx + side * 260, sy = cy - v * 300;
    final ex = cx + side * r * .75, ey = cy - v * r * .72;
    final shaft = Path()
      ..moveTo(sx, sy)
      ..quadraticBezierTo(sx + side * 30, ey + 20 * v, ex, ey);
    final head = Path()
      ..moveTo(ex + side * 40, ey - 6 * v)
      ..lineTo(ex, ey)
      ..lineTo(ex + side * 18, ey - 40 * v);
    Paint stroke([double sigma = 0]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = LrColors.neon.withValues(alpha: opacity)
      ..maskFilter = sigma > 0
          ? MaskFilter.blur(BlurStyle.normal, sigma)
          : null;
    for (final sigma in const [8.0, 3.0, 0.0]) {
      LrProps.drawPartial(canvas, shaft, ap, stroke(sigma));
      if (ap >= 1) canvas.drawPath(head, stroke(sigma));
    }
  }
}
