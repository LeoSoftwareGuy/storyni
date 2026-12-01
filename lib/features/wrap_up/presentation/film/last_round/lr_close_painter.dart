import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';

import '../../../../../core/constants/app_constants.dart';
import '../film_eases.dart';
import 'last_round_story.dart';
import 'last_round_timeline.dart';
import 'lr_neon.dart';
import 'lr_note_layout.dart';
import 'lr_props.dart';
import 'lr_random.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_track.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// The Note on a receipt, the Finale and the Ending (#476). Times are
/// local beats `lb`.
class LrClosePainter {
  LrClosePainter({
    required this.text,
    required this.words,
    required this.photos,
    this.reduced = false,
  });

  final LrText text;
  final LrWords words;
  final LrPhotoSource photos;
  final bool reduced;

  static double _p(double lb, double from, double to) =>
      ((lb - from) / (to - from)).clamp(0.0, 1.0);

  // --- Note ---------------------------------------------------------------

  /// The receipt: the print taped above it, "NOTE 04 / 22:31", the note
  /// typed in capitals, a phrase circled in red marker, signed.
  void note(Canvas canvas, LastRoundStory story, LrNoteLines lines, double lb) {
    final note = story.note!;
    if (note.photo case final photo?) {
      final p = FilmEases.power2Out(_p(lb, 0, .5));
      canvas
        ..save()
        ..translate(0, -60 * (1 - p))
        ..translate(375, 292)
        ..rotate(-.02);
      const rect = Rect.fromLTWH(-345, -200, 690, 400);
      LrProps.shadow(canvas, RRect.fromRectXY(rect, 2, 2));
      LrProps.photo(canvas, photos.thumb(photo.id), rect);
      LrProps.tape(canvas, const Rect.fromLTWH(-80, -228, 160, 44), angle: .03);
      canvas.restore();
    }
    LrProps.pen(canvas, const Offset(330, 1905), const Offset(105, 1600));
    canvas
      ..save()
      ..translate(1030, 1760)
      ..rotate(.32);
    LrProps.receipt(
      canvas,
      const Rect.fromLTWH(-200, -260, 420, 560),
      zigBottom: false,
      colour: const Color(0xFFF7F5F0),
    );
    canvas.restore();

    final style = LrNoteLines.styleFor(lines.fontSize);
    final lh = lines.fontSize * 1.42;
    const top = 925.0;
    final bodyTop = top + 225;
    final bottom = math.max(1650.0, bodyTop + lines.lines.length * lh + 170);
    final rise = FilmEases.power2Out(_p(lb, 0, .6));
    canvas
      ..save()
      ..translate(0, 120 * (1 - rise));
    final paper = Rect.fromLTRB(260, top, 810, bottom);
    LrProps.receipt(canvas, paper, zigBottom: false);
    final head = _p(lb, .5, .8);
    final tag = words.noteTag!;
    LrText.draw(
      canvas,
      text.layout(
        tag,
        LrType.mono(40, color: LrColors.ink, weight: 700, letterSpacing: 3),
      ),
      Offset(paper.center.dx, top + 65),
      anchor: const Offset(.5, .5),
      opacity: head,
    );
    if (note.time case final time?) {
      LrText.draw(
        canvas,
        text.layout(
          time,
          LrType.mono(40, color: LrColors.ink, weight: 700, letterSpacing: 3),
        ),
        Offset(paper.center.dx, top + 118),
        anchor: const Offset(.5, .5),
        opacity: head,
      );
    }
    if (head > 0) {
      LrProps.dashes(
        canvas,
        Offset(paper.left + 40, top + 165),
        paper.width - 80,
        dash: 3,
        gap: 5,
      );
    }
    // The note, typed.
    var typed =
        (lb - LastRoundTimeline.noteTypeStart) *
        LastRoundTimeline.noteCharsPerBeat;
    final left = paper.center.dx - LrNoteLines.textWidth / 2;
    for (final (i, line) in lines.lines.indexed) {
      LrText.typed(
        canvas,
        text.layout(line, style),
        Offset(left, bodyTop + i * lh),
        typed,
      );
      typed -= line.runes.length;
    }
    final typedEnd =
        LastRoundTimeline.noteTypeStart +
        lines.characters / LastRoundTimeline.noteCharsPerBeat;
    // The circled phrase.
    final k = lines.circled;
    final circled = text.layout(lines.lines[k], style);
    LrProps.markerCircle(
      canvas,
      Rect.fromLTWH(
        left - 16,
        bodyTop + k * lh - 12,
        circled.width + 32,
        lh + 4,
      ),
      _p(lb, typedEnd + .3, typedEnd + 1.3),
      stroke: 5,
    );
    final rule = bodyTop + lines.lines.length * lh + 30;
    if (lb > typedEnd) {
      LrProps.dashes(
        canvas,
        Offset(paper.left + 40, rule),
        paper.width - 80,
        dash: 3,
        gap: 5,
      );
    }
    if (story.firstName case final name?) {
      LrText.draw(
        canvas,
        text.layout('— $name', LrType.chalk(52, color: LrColors.marker)),
        Offset(paper.center.dx, rule + 75),
        anchor: const Offset(.5, .5),
        reveal: _p(lb, typedEnd + 1.5, typedEnd + 2.3),
      );
    }
    canvas.restore();
  }

  // --- Finale -------------------------------------------------------------

  /// The big balloon: 660 wide at (210, 240).
  static const _balloonLeft = 210.0;
  static const _balloonTop = 240.0;
  static const _balloonScale = 3.3;

  static final _cells = <int, List<Rect>>{};

  /// The print cells that fill the balloon's envelope for [photos]
  /// photos: about one per photo, 12–24 (the reference's 22 big prints).
  static List<Rect> cellsFor(int photos) =>
      _cells[photos.clamp(12, 24)] ??= () {
        final target = photos.clamp(12, 24);
        final envelope = LrBalloon.envelope.transform(
          _scaleTranslate(_balloonScale, _balloonLeft, _balloonTop),
        );
        final bounds = envelope.getBounds();
        var cells = <Rect>[];
        for (var s = 190.0; s >= 70; s -= 4) {
          cells = [];
          final cols = (bounds.width / s).floor();
          final rows = (bounds.height / s).floor();
          final left = bounds.center.dx - cols * s / 2;
          final top = bounds.top + (bounds.height - rows * s) / 2;
          for (var r = 0; r < rows; r++) {
            for (var c = 0; c < cols; c++) {
              final cell = Rect.fromLTWH(left + c * s, top + r * s, s, s);
              if (envelope.contains(cell.center)) {
                cells.add(cell.deflate(s * .04));
              }
            }
          }
          if (cells.length >= target) break;
        }
        return cells;
      }();

  void finale(Canvas canvas, LastRoundStory story, double lb) {
    final ids = story.finaleIds;
    final cells = cellsFor(ids.length);
    final fade = 1 - _p(lb, 15, 16);
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
    // The prints fly in one by one and settle into the envelope.
    for (final (k, cell) in cells.indexed) {
      final land = .5 + 6 * k / cells.length;
      final p = _p(lb, land - .6, land);
      if (p <= 0) continue;
      final r = LrRandom(LrSeeds.finale(k));
      final away = Offset.fromDirection(
        r.next() * math.pi * 2,
        700 + 300 * r.next(),
      );
      final e = FilmEases.power2Out(p);
      final settle = (r.next() - .5) * .14;
      LrProps.polaroid(
        canvas,
        text,
        centre: Offset.lerp(cell.center + away, cell.center, e)!,
        width: cell.width,
        angle: settle + (1 - e) * (r.next() - .5) * 2,
        image: photos.thumb(ids[k % ids.length]),
        marginRatio: .12,
        shadowed: cells.length <= 24,
      );
    }
    // The neon outline draws over them, then the basket lights.
    final outline = _p(lb, 3.5, 5.5);
    if (outline > 0) {
      canvas
        ..save()
        ..translate(_balloonLeft, _balloonTop)
        ..scale(_balloonScale);
      final w = 9 / _balloonScale;
      LrNeon.tube(
        canvas,
        LrBalloon.envelope,
        LrColors.neonPink,
        LrColors.neonPinkCore,
        width: w,
        level: 1,
        drawn: outline,
        scale: _balloonScale,
      );
      final basket = _p(lb, 5.3, 5.8);
      LrNeon.tube(
        canvas,
        LrBalloon.ropes,
        LrColors.neonPink,
        LrColors.neonPinkCore,
        width: w * .8,
        level: 1,
        drawn: basket,
        scale: _balloonScale,
      );
      LrNeon.tube(
        canvas,
        LrBalloon.basket,
        LrColors.neonYellow,
        LrColors.neonYellowCore,
        width: w,
        level: basket,
        drawn: basket,
        scale: _balloonScale,
      );
      canvas.restore();
    }
    // Two pints slide in and clink on the hit.
    const hit = LastRoundTrack.finaleHitBeat;
    final slide = FilmEases.power2InOut(_p(lb, 5, hit));
    final bounce = _p(lb, hit, hit + .6);
    final apart = math.sin(bounce * math.pi) * 22;
    final tilt = .17 * slide;
    // They meet at the rims, their feet apart.
    LrProps.pint(
      canvas,
      Rect.fromLTWH(-400 + 550 * slide - apart, 1390, 250, 420),
      angle: tilt,
    );
    LrProps.pint(
      canvas,
      Rect.fromLTWH(1230 - 760 * slide + apart, 1390, 250, 420),
      angle: -tilt,
    );
    if (lb >= hit) {
      final p = _p(lb, hit, hit + 2.2);
      LrProps.spray(
        canvas,
        const Offset(530, 1380),
        p,
        count: reduced ? 20 : 46,
      );
      final flash = (reduced ? .06 : .22) * (1 - _p(lb, hit, hit + .8));
      if (flash > 0) {
        canvas.drawRect(
          const Rect.fromLTWH(-40, -40, 1160, 2000),
          Paint()..color = Color.fromRGBO(255, 214, 150, flash),
        );
      }
    }
    // The headline.
    final headline = words.headline;
    var size = 76.0;
    final w = text
        .layout(headline, LrType.chalk(size, color: LrColors.chalk))
        .width;
    if (w > 680) size *= 680 / w;
    LrText.draw(
      canvas,
      text.layout(
        headline,
        LrType.chalk(size, color: LrColors.chalk, onPhoto: true),
      ),
      const Offset(530, 120),
      anchor: const Offset(.5, .5),
      reveal: _p(lb, hit + .5, hit + 1.5),
    );
    canvas.restore();
  }

  // --- Ending -------------------------------------------------------------

  static const _receiptLeft = 420.0;
  static const _receiptWidth = 615.0;

  /// The receipt prints line by line under its clip, the coaster stamp,
  /// "Storyni" in neon and the signature; the film fades to black.
  void ending(Canvas canvas, LastRoundStory story, double lb) {
    final totals = story.endTotals;
    final mono = LrType.mono(
      30,
      color: LrColors.ink,
      weight: 500,
      letterSpacing: 0,
    );
    const cols = 28;
    String row(String label, int value) {
      final v = '$value';
      final dots = math.max(2, cols - label.length - v.length - 2);
      return '$label ${'.' * dots} $v';
    }

    final quote = story.quote?.trim();
    // (line, style, at lb, gap above)
    final lines = <(String?, TextStyle, double, double)>[
      (
        story.title.toUpperCase(),
        LrType.mono(40, color: LrColors.ink, weight: 700, letterSpacing: 1),
        1,
        0,
      ),
      (
        '${words.weekday} ${words.dayMonth} · ${story.startTime}',
        LrType.mono(26, color: LrColors.inkSoft),
        1.3,
        4,
      ),
      (null, mono, 1.8, 22),
      (row(words.receiptPlaces, totals.places), mono, 2.5, 22),
      (row(words.receiptPhotos, totals.photos), mono, 3, 8),
      (row(words.receiptNotes, totals.notes), mono, 3.5, 8),
      (row(words.receiptHours, totals.hoursOut), mono, 4, 8),
      (null, mono, 4.6, 22),
      if (quote != null && quote.isNotEmpty)
        ('"${quote.toUpperCase()}"', mono, 5.2, 22),
      (
        words.receiptTotal,
        LrType.mono(30, color: LrColors.ink, weight: 700, letterSpacing: 0),
        5.8,
        14,
      ),
    ];
    const contentWidth = _receiptWidth - 60;
    var y = 215.0;
    var printed = 215.0;
    final draws = <void Function()>[];
    for (final (s, style, at, gap) in lines) {
      y += gap;
      final p = _p(lb, at, at + .3);
      if (s == null) {
        final yy = y;
        if (p > 0) {
          draws.add(
            () => LrProps.dashes(
              canvas,
              const Offset(_receiptLeft + 30, 0).translate(0, yy),
              contentWidth,
            ),
          );
          printed = y + 12;
        }
        y += 4;
        continue;
      }
      final t = text.layout(
        s,
        style,
        maxWidth: contentWidth,
        align: TextAlign.center,
      );
      final yy = y;
      if (p > 0) {
        draws.add(
          () => LrText.draw(
            canvas,
            t,
            Offset(_receiptLeft + _receiptWidth / 2, yy),
            anchor: const Offset(.5, 0),
            opacity: p,
          ),
        );
        printed = y + t.height;
      }
      y += t.height;
    }
    final stamp = _p(lb, 7, 7.4);
    final stampCentre = Offset(_receiptLeft + _receiptWidth / 2, y + 140);
    if (stamp > 0) printed = y + 260;
    final bottom = math.max(printed + 40, 320.0);
    final appear = _p(lb, .4, .9);
    if (appear > 0) {
      canvas
        ..save()
        ..translate(0, -80 * (1 - appear));
      LrProps.receipt(
        canvas,
        Rect.fromLTRB(_receiptLeft, 150, _receiptLeft + _receiptWidth, bottom),
      );
      for (final d in draws) {
        d();
      }
      if (stamp > 0) {
        LrProps.roundCoaster(
          canvas,
          stampCentre,
          100,
          colour: const Color(0xFFF1E6CF),
        );
        canvas
          ..save()
          ..translate(stampCentre.dx - 42, stampCentre.dy - 63)
          ..scale(.42);
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeJoin = StrokeJoin.round
          ..color = LrColors.marker.withValues(alpha: stamp);
        canvas
          ..drawPath(LrBalloon.envelope, paint)
          ..drawPath(LrBalloon.gores, paint..strokeWidth = 5)
          ..drawPath(LrBalloon.basket, paint)
          ..restore();
      }
      // The binder clip.
      canvas
        ..drawRRect(
          RRect.fromLTRBR(684, 112, 774, 168, const Radius.circular(8)),
          Paint()..color = const Color(0xFF9C7A3C),
        )
        ..drawArc(
          const Rect.fromLTWH(704, 76, 50, 56),
          math.pi,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = const Color(0xFF6E5528),
        )
        ..restore();
    }
    // Storyni in neon, then the signature.
    LrNeon.script(
      canvas,
      text,
      AppConstants.appName,
      const Offset(548, 1425),
      150,
      reveal: FilmEases.power2Out(_p(lb, 8, 9)),
    );
    final signature = [?story.firstName, words.monthYear].join(' · ');
    LrText.draw(
      canvas,
      text.layout(
        signature,
        LrType.mono(32, color: const Color(0xFFE9DCCB), letterSpacing: 2),
      ),
      const Offset(548, 1584),
      anchor: const Offset(.5, .5),
      opacity: _p(lb, 9, 9.6),
    );
  }

  /// The film's last beats go to black (drawn over everything).
  static double fadeOut(double lb) => _p(lb, 10.5, 12);
}

/// A 4 × 4 matrix that scales by [s] then moves by ([x], [y]).
Float64List _scaleTranslate(double s, double x, double y) =>
    Float64List.fromList([
      s, 0, 0, 0, //
      0, s, 0, 0,
      0, 0, 1, 0,
      x, y, 0, 1,
    ]);
