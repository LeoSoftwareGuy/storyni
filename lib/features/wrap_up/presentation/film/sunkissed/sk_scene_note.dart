import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'sk_camera.dart';
import 'sk_draw.dart';
import 'sk_math.dart';
import 'sk_print.dart';
import 'sk_scene.dart';
import 'sk_story.dart';
import 'sk_text.dart';
import 'sk_tokens.dart';

const _w = SkFrame.width;
const _h = SkFrame.height;

/// One finger-written line of the note: its text, when its writing starts
/// and ends (seconds into the scene) and its row.
class SkNoteLine {
  const SkNoteLine(this.text, this.t0, this.t1, this.i);

  final String text;
  final double t0;
  final double t1;
  final int i;
}

class _Drip {
  const _Drip(this.x, this.y, this.len, this.wob, this.a);

  final double x;
  final double y;
  final double len;
  final double wob;
  final double a;
}

/// 9 · Note page (spec §2, plate 09, 6 / 7 / 12 beats, 0–1 photo): the
/// note is written with a finger on a fogged glass, with drips, bubbles
/// and the drink seen through the cleared streaks; an optional photo shows
/// through the liquid.
class SkNoteScene extends SkSceneDef {
  const SkNoteScene();

  static const lineHeight = 56.0;
  static const _fontSize = 50.0;

  /// A light glint sweeps down the glass every 2 s: the fogged page is low
  /// contrast and read as frozen on its own (#549).
  static const glintEvery = 2.0;

  @override
  SkCamera cam(SkSceneSpec spec, double time) {
    final u = spec.still ? 0.0 : time;
    final p = skSat(u / spec.dur);
    return SkCamera(
      s: 1.03 + SkEase.sine(p) * 0.1,
      cx: 0.5 + math.sin(u * 0.45) * 0.012,
      cy: 0.5 + math.sin(u * 0.33) * 0.01,
    ).clamped;
  }

  @override
  SkSlot? slot(SkSceneSpec spec, double u, int k) {
    final c = cam(spec, u);
    final sp = c.toScreen(_w * 0.5, _h * 0.64);
    return SkSlot(sp.dx, sp.dy, _w * 0.5 * c.s, -0.03);
  }

  /// The note broken into lines of at most 0.58 W at 50 px, each written
  /// over a share of 6 %–78 % of the scene by its length.
  static List<SkNoteLine> layout(SkSceneSpec spec) {
    final lines = <String>[];
    for (final para in spec.note.split('\n')) {
      var cur = '';
      for (final word in para.split(' ')) {
        final t = cur.isEmpty ? word : '$cur $word';
        if (SkText.widthOf(t, _fontSize) > _w * 0.58 && cur.isNotEmpty) {
          lines.add(cur);
          cur = word;
        } else {
          cur = t;
        }
      }
      if (cur.isNotEmpty) lines.add(cur);
    }
    final total = lines.fold<int>(0, (a, l) => a + l.length);
    final d = spec.dur;
    final a0 = d * 0.06;
    final a1 = d * 0.78;
    var acc = 0;
    final out = <SkNoteLine>[];
    for (var i = 0; i < lines.length; i++) {
      final s = a0 + (total == 0 ? 0 : acc / total) * (a1 - a0);
      acc += lines[i].length;
      out.add(
        SkNoteLine(
          lines[i],
          s,
          a0 + (total == 0 ? 0 : acc / total) * (a1 - a0),
          i,
        ),
      );
    }
    return out;
  }

  static const _zoneTop = _h * 0.24;
  static const _zoneBot = _h * 0.74;

  /// Line [l]'s baseline at local time [u]: the written lines scroll up
  /// once they pass the bottom of the writing zone.
  static double baselineOf(List<SkNoteLine> lines, SkNoteLine l, double u) {
    final writtenH = lines.where((x) => u > x.t0).length * lineHeight;
    final scroll = math.max(0.0, _zoneTop + writtenH - _zoneBot);
    return _zoneTop +
        l.i * lineHeight +
        40 -
        scroll * SkEase.sine(skSat((u - l.t0) / 1.2));
  }

  /// How far a drip may run under a line with its baseline at [y].
  static double dripRoom(double y) => math.max(0, _h * 0.92 - y - 16);

  /// The vertical spans (top, bottom) of the drips running at local time
  /// [u], with the index of the line each hangs from — for tests.
  static List<(int, double, double)> dripSpans(SkSceneSpec spec, double u) {
    final lines = layout(spec);
    final out = <(int, double, double)>[];
    for (final l in lines) {
      if (skSeg(u, l.t0, l.t1) <= 0 || !drips(l, lines)) continue;
      final y = baselineOf(lines, l, u);
      for (final d in _drips(l, 0, 100, y, u, room: dripRoom(y))) {
        out.add((l.i, d.y, d.y + d.len + 8));
      }
    }
    return out;
  }

  /// Drips form under the note's last line only, for as long as the page
  /// is on screen (#557: drips under line 1 ran down through lines 2–3).
  /// Below the last line there is only fog, so a drip never crosses a
  /// written line.
  static bool drips(SkNoteLine l, List<SkNoteLine> lines) =>
      l.i == lines.length - 1;

  /// The drips under line [l] at local time [u]: their tops at [y] + 8,
  /// and each at most [room] long (the gap below the line, to the bottom
  /// of the writing zone).
  static List<_Drip> _drips(
    SkNoteLine l,
    double x,
    double w,
    double y,
    double u, {
    double room = double.infinity,
  }) {
    final out = <_Drip>[];
    for (var d = 0; d < 6; d++) {
      final ds =
          l.t0 +
          (l.t1 - l.t0) * (0.25 + (d % 3) * 0.3) +
          0.25 +
          (d ~/ 3) * 2.3 +
          skH2(l.i, d + 20) * 0.6;
      final dp = skSat((u - ds) / 3.2);
      if (dp <= 0) continue;
      out.add(
        _Drip(
          x + w * (0.12 + (d % 3) * 0.33 + skH2(l.i, d) * 0.14),
          y + 8,
          math.min(
            room,
            SkEase.out(dp) * _h * (0.07 + skH2(l.i, d + 5) * 0.09),
          ),
          math.sin(dp * 5 + d) * 2.5,
          1 - skSeg(dp, 0.85, 1) * 0.4,
        ),
      );
    }
    return out;
  }

  static final _painters = <String, TextPainter>{};

  /// The note's text, filled or stroked, at the strength it wipes the fog:
  /// painted normally inside a `dstOut` layer ([draw]), never with a
  /// `dstOut` paint of its own (#635). A saved video renders each paragraph
  /// on its own into an image (`FilmTextCanvas`), where an eraser paint
  /// wipes nothing, and its words were lost. Fog × (1 − stroke) ×
  /// (1 − fill) either way: the same pixels.
  static TextPainter _eraser(
    String text,
    double alpha, {
    required bool stroke,
  }) {
    final a = (alpha * 20).round().clamp(0, 20);
    final key = '$stroke|$a|$text';
    final hit = _painters[key];
    if (hit != null) return hit;
    if (_painters.length > 120) _painters.clear();
    final paint = ui.Paint()
      ..color = ui.Color.fromRGBO(0, 0, 0, a / 20)
      ..style = stroke ? ui.PaintingStyle.stroke : ui.PaintingStyle.fill
      ..strokeWidth = 4
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeCap = ui.StrokeCap.round;
    return _painters[key] = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: SkFonts.bold,
          fontSize: _fontSize,
          height: 1,
          foreground: paint,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  void draw(SkSceneContext c) {
    final canvas = c.canvas;
    final u = c.u;
    final t = c.t;
    final d = c.d;
    final cam = this.cam(c.spec, u);
    canvas.save();
    canvas.transform(cam.matrix());
    SkDraw.plate(canvas, c.images.plate(SkPlate.p09));

    // Palm / straw shadow sways behind (multiplied; as modulate, #634).
    canvas.save();
    canvas.translate(_w * 0.5, _h * 1.1);
    canvas.rotate(-0.5 + math.sin(t * 0.7) * 0.06);
    canvas.drawRect(
      const ui.Rect.fromLTWH(-14, -_h * 1.2, 28, _h * 1.2),
      SkDraw.multiplyPaint(const ui.Color.fromRGBO(0x7A, 0x51, 0x34, 0.16)),
    );
    canvas.restore();
    // The drink through a cleared streak: deeper, more saturated.
    const drink = ui.Rect.fromLTWH(_w * 0.15, _h * 0.06, _w * 0.72, _h * 0.9);
    canvas.drawRect(
      drink,
      SkDraw.multiplyPaint(const ui.Color.fromRGBO(0xEA, 0x8C, 0x58, 0.5)),
    );
    canvas.drawRect(
      drink,
      ui.Paint()
        ..blendMode = ui.BlendMode.saturation
        ..color = const ui.Color.fromRGBO(0xFF, 0x6A, 0x1A, 0.35),
    );

    // Fog with finger-written letters and drips (its own layer).
    final lines = layout(c.spec);
    final fog = c.images.sprite(SkSprite.fog);
    canvas.saveLayer(SkFrame.rect, ui.Paint());
    if (fog != null) {
      canvas.drawImageRect(
        fog,
        ui.Rect.fromLTWH(0, 0, fog.width.toDouble(), fog.height.toDouble()),
        SkFrame.rect,
        ui.Paint()
          ..color = const ui.Color.fromRGBO(0, 0, 0, 0.94)
          ..filterQuality = ui.FilterQuality.medium,
      );
    }
    final allDrips = <_Drip>[];
    final wipe = ui.Paint()
      ..blendMode = ui.BlendMode.dstOut
      ..style = ui.PaintingStyle.stroke
      ..strokeCap = ui.StrokeCap.round;
    final wipeFill = ui.Paint()..blendMode = ui.BlendMode.dstOut;
    for (final l in lines) {
      final p = skSeg(u, l.t0, l.t1);
      if (p <= 0) continue;
      final y = baselineOf(lines, l, u);
      final refog = skSat((u - l.t1) / (d * 2)) * 0.3;
      final alpha = 1 - refog;
      final tw = _eraser(l.text, alpha, stroke: false).width;
      final x = _w * 0.5 - tw / 2;
      final written = ui.Rect.fromLTWH(x - 10, y - 60, (tw + 20) * p, 100);
      canvas.save();
      canvas.clipRect(written);
      canvas.saveLayer(written, ui.Paint()..blendMode = ui.BlendMode.dstOut);
      for (final stroke in [true, false]) {
        final tp = _eraser(l.text, alpha, stroke: stroke);
        final base = tp.computeDistanceToActualBaseline(
          TextBaseline.alphabetic,
        );
        tp.paint(canvas, ui.Offset(x, y - base));
      }
      canvas.restore();
      canvas.restore();
      if (!drips(l, lines)) continue;
      for (final dr in _drips(l, x, tw * p, y, u, room: dripRoom(y))) {
        allDrips.add(dr);
        wipe
          ..strokeWidth = 5
          ..color = ui.Color.fromRGBO(0, 0, 0, dr.a);
        canvas.drawPath(
          ui.Path()
            ..moveTo(dr.x, dr.y)
            ..quadraticBezierTo(
              dr.x + dr.wob,
              dr.y + dr.len * 0.5,
              dr.x + dr.wob * 0.5,
              dr.y + dr.len,
            ),
          wipe,
        );
        wipeFill.color = ui.Color.fromRGBO(0, 0, 0, dr.a);
        canvas.drawCircle(
          ui.Offset(dr.x + dr.wob * 0.5, dr.y + dr.len + 2),
          6,
          wipeFill,
        );
      }
    }
    // The fog re-forms, creeping in from the edges.
    if (fog != null) {
      final ef = 0.15 + skSeg(u, d * 0.2, d * 1.2) * 0.4;
      final r0 = _w * (0.42 - 0.1 * skSeg(u, 0, d)) + math.sin(t * 0.8) * 6;
      canvas.drawRect(
        SkFrame.rect,
        ui.Paint()
          ..blendMode = ui.BlendMode.srcATop
          ..shader = ui.Gradient.radial(
            const ui.Offset(_w / 2, _h / 2),
            _w * 0.8,
            [
              const ui.Color.fromRGBO(250, 240, 230, 0),
              const ui.Color.fromRGBO(250, 240, 230, 0),
              ui.Color.fromRGBO(250, 240, 230, skSat(ef)),
            ],
            [0, skClamp(r0 / (_w * 0.8), 0, 1), 1],
          ),
      );
    }
    canvas.restore();

    _photo(c, cam);

    // Drip highlights and bubbles, visible over the fog.
    final hi = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
    final line = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final dr in allDrips) {
      hi.color = ui.Color.fromRGBO(255, 255, 255, 0.75 * dr.a);
      canvas.drawCircle(
        ui.Offset(dr.x + dr.wob * 0.5 - 1.8, dr.y + dr.len),
        1.8,
        hi,
      );
      line.color = ui.Color.fromRGBO(255, 255, 255, 0.7 * 0.35 * dr.a);
      canvas.drawLine(
        ui.Offset(dr.x - 1.5, dr.y + 4),
        ui.Offset(dr.x + dr.wob * 0.5 - 1.5, dr.y + dr.len - 4),
        line,
      );
    }
    final ring = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final dot = ui.Paint();
    for (var i = 0; i < 36; i++) {
      final sp = 0.05 + skH2(i, 80) * 0.09;
      final q = (skH2(i, 81) + t * sp) % 0.8;
      final y = _h * (0.95 - q);
      final x = _w * (0.2 + skH2(i, 82) * 0.6) + math.sin(t * 2.4 + i) * 4;
      final r = 2 + skH2(i, 83) * 4.5;
      final a = 0.8 * (1 - skSeg(q, 0.65, 0.8));
      ring.color = ui.Color.fromRGBO(255, 255, 255, skSat(0.9 * a));
      canvas.drawCircle(ui.Offset(x, y), r, ring);
      dot.color = ui.Color.fromRGBO(255, 255, 255, skSat(0.85 * a));
      canvas.drawCircle(ui.Offset(x - r * 0.35, y - r * 0.35), r * 0.3, dot);
    }
    _glint(canvas, t);
    SkDraw.dust(canvas, t, 85, 10, 0.4);
    canvas.restore();
  }

  /// A soft light glint sweeping down the glass, a slanted band that
  /// brightens what it crosses.
  void _glint(ui.Canvas canvas, double t) {
    final q = (t / glintEvery) % 1;
    final y = _h * (-0.15 + 1.3 * q);
    canvas.save();
    canvas.translate(_w * 0.5, y);
    canvas.rotate(-0.32);
    canvas.drawRect(
      const ui.Rect.fromLTWH(-_w, -70, _w * 2, 140),
      ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..shader = ui.Gradient.linear(
          const ui.Offset(0, -70),
          const ui.Offset(0, 70),
          const [
            ui.Color.fromRGBO(255, 240, 215, 0),
            ui.Color.fromRGBO(255, 244, 225, 0.6),
            ui.Color.fromRGBO(255, 240, 215, 0),
          ],
          const [0, 0.5, 1],
        ),
    );
    canvas.restore();
  }

  /// The optional photo, seen through the liquid: a 12 × 14 lens bulge,
  /// slow ripple, tinted by the drink, low opacity.
  void _photo(SkSceneContext c, SkCamera cam) {
    if (c.spec.photos.isEmpty) return;
    final photo = c.spec.photos.first;
    final img = c.images.photo(photo.id);
    if (img == null || c.hide == photo.id) return;
    final canvas = c.canvas;
    final t = c.t;
    // A print carried in (#557) lands as a print on its slot, then sinks
    // into the drink over 0.8 s: the print fades as the liquid image
    // comes up, so nothing pops.
    final carried = photo.id == c.spec.carryIn;
    final sink = carried
        ? skSeg(c.u, SkFrame.transition / 2, SkFrame.transition / 2 + 0.8)
        : 1.0;
    if (carried && sink < 1) {
      final s = slot(c.spec, c.u, 0)!;
      canvas.saveLayer(
        SkFrame.rect,
        ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, 1 - sink),
      );
      // The slot is on screen (where the flight set it down); this is
      // drawn under the camera, so back to world units.
      SkPrint.draw(
        canvas,
        c.print(photo),
        (s.x - _w / 2 - cam.dx) / cam.s + cam.cx * _w,
        (s.y - _h / 2 - cam.dy) / cam.s + cam.cy * _h,
        s.w / cam.s,
        s.rot,
        style: SkPrintStyle(caption: photo.place, capP: 1),
      );
      canvas.restore();
    }
    final w = _w * 0.5;
    final h = w * img.height / img.width;
    final cx0 = _w * 0.5 + math.sin(t * 0.37) * 10;
    final cy0 = _h * 0.64 + math.sin(t * 0.29) * 12;
    const gx = 12;
    const gy = 14;
    final k = 0.22 + math.sin(t * 0.5) * 0.06;
    ui.Offset map(double nx, double ny) {
      final ax = nx * 2 - 1;
      final ay = ny * 2 - 1;
      final r2 = math.min(1.0, ax * ax * 0.8 + ay * ay * 0.8);
      final m = 1 + k * (1 - r2);
      return ui.Offset(
        cx0 + ax * w / 2 * m + math.sin(ny * 3.2 + t * 0.9) * 6,
        cy0 + ay * h / 2 * m + math.sin(nx * 2.6 + t * 0.7) * 5,
      );
    }

    final alpha = 0.55 * (carried ? sink : skSeg(c.u, 0, 0.5));
    if (alpha <= 0) return;
    // The layer covers only the lens: outside its radius the mask below
    // clears everything anyway. A full-frame blurred layer took ~300 MB of
    // GPU memory for as long as the page played (#634).
    final lens = ui.Rect.fromCircle(
      center: ui.Offset(cx0, cy0),
      radius: math.max(w, h) * 0.62 + 6,
    );
    canvas.saveLayer(
      lens,
      ui.Paint()
        ..color = ui.Color.fromRGBO(0, 0, 0, alpha)
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: 1.2,
          sigmaY: 1.2,
        ),
    );
    final cell = ui.Paint()..filterQuality = ui.FilterQuality.low;
    for (var j = 0; j < gy; j++) {
      for (var i = 0; i < gx; i++) {
        final a = map(i / gx, j / gy);
        final b = map((i + 1) / gx, (j + 1) / gy);
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(
            i / gx * img.width,
            j / gy * img.height,
            img.width / gx,
            img.height / gy,
          ),
          ui.Rect.fromLTWH(a.dx, a.dy, b.dx - a.dx + 1, b.dy - a.dy + 1),
          cell,
        );
      }
    }
    canvas.drawRect(
      SkFrame.rect,
      ui.Paint()
        ..blendMode = ui.BlendMode.srcATop
        ..color = const ui.Color.fromRGBO(236, 134, 78, 0.5),
    );
    canvas.drawRect(
      SkFrame.rect,
      ui.Paint()
        ..blendMode = ui.BlendMode.dstIn
        ..shader = ui.Gradient.radial(
          ui.Offset(cx0, cy0),
          math.max(w, h) * 0.62,
          const [ui.Color(0xFF000000), ui.Color(0x00000000)],
          [math.min(w, h) * 0.25 / (math.max(w, h) * 0.62), 1],
        ),
    );
    canvas.restore();
  }
}
