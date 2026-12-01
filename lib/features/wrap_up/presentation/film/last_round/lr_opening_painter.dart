import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../film_eases.dart';
import 'last_round_story.dart';
import 'lr_neon.dart';
import 'lr_props.dart';
import 'lr_text.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';
import 'lr_words.dart';

/// Ignition and Tonight's specials (#476). Times are the scene's local
/// beats `lb`. The neon sign itself is the persistent [LrBalloon].
abstract final class LrOpeningPainter {
  /// Ignition: the sign draws itself (lb 0–3), the title writes in neon
  /// (lb 3.5–5), the date coaster drops (lb 6).
  static void ignition(
    Canvas canvas,
    LrText text,
    LastRoundStory story,
    LrWords words,
    double lb,
  ) {
    // The title in neon script, fitted to the frame.
    var size = 150.0;
    final width = LrNeon.scriptWidth(text, story.title, size);
    if (width > 960) size *= 960 / width;
    LrNeon.script(
      canvas,
      text,
      story.title,
      const Offset(540, 960),
      size,
      reveal: FilmEases.power2Out(_p(lb, 3.5, 5)),
    );
    // The date on a round coaster.
    final drop = _p(lb, 6, 6.5);
    if (drop > 0) {
      final scale = 1.3 - .3 * FilmEases.backOut(drop);
      canvas
        ..save()
        ..translate(540, 1380)
        ..scale(scale)
        ..translate(-540, -1380);
      LrProps.roundCoaster(canvas, const Offset(540, 1380), 186);
      final style = LrType.chalk(64, color: const Color(0xFFFAF1DC));
      LrText.draw(
        canvas,
        text.layout(words.weekday, style),
        const Offset(540, 1350),
        anchor: const Offset(.5, .5),
        opacity: drop,
      );
      LrText.draw(
        canvas,
        text.layout(words.dayMonth, style),
        const Offset(540, 1420),
        anchor: const Offset(.5, .5),
        opacity: drop,
      );
      canvas.restore();
    }
  }

  /// The board's place on the frame.
  static const board = Rect.fromLTWH(36, 270, 1008, 1335);

  /// The most rows the board shows; a longer plan ends on "+N MORE".
  static const maxRows = 6;

  /// Tonight's specials: the board (lb 0–0.6), the heading writes on
  /// (lb 0–1.5), the rows chalk in one by one, the done ones are ticked
  /// one a beat from lb 3; the rest stay dim.
  static void specials(
    Canvas canvas,
    LrText text,
    LastRoundStory story,
    LrWords words,
    double lb,
  ) {
    final rise = FilmEases.power2Out(_p(lb, 0, .6));
    canvas
      ..save()
      ..translate(0, 60 * (1 - rise));
    LrProps.chalkboard(canvas, board, frame: 22);
    final heading = text.layout(
      words.specialsTitle,
      LrType.chalk(
        _fit(text, words.specialsTitle, 64, 820),
        color: LrColors.chalk,
      ),
    );
    LrText.draw(
      canvas,
      heading,
      Offset(board.center.dx, board.top + 105),
      anchor: const Offset(.5, .5),
      reveal: _p(lb, .2, 1.5),
    );
    final underline = _p(lb, 1.2, 1.8);
    if (underline > 0) {
      final y = board.top + 150;
      final half = math.min(heading.width / 2 + 40, 440.0);
      canvas.drawLine(
        Offset(board.center.dx - half, y),
        Offset(board.center.dx - half + 2 * half * underline, y),
        Paint()
          ..color = LrColors.chalk.withValues(alpha: .8)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
    final rows = rowsOf(story.specials);
    final more = story.specials.length - rows.length;
    final count = rows.length + (more > 0 ? 1 : 0);
    final top = board.top + 270;
    final bottom = board.bottom - 110;
    final step = math.min(187.0, (bottom - top) / math.max(1, count - 1));
    var done = 0;
    for (final (i, row) in rows.indexed) {
      final y = top + step * i;
      final reveal = _p(lb, .8 + .3 * i, 1.4 + .3 * i);
      final timeColour = row.done ? LrColors.chalkYellow : LrColors.chalkDim;
      final itemColour = row.done ? LrColors.chalk : LrColors.chalkDim;
      final time = text.layout(row.time, LrType.chalk(66, color: timeColour));
      LrText.draw(
        canvas,
        time,
        Offset(board.left + 64, y),
        anchor: const Offset(0, .5),
        reveal: reveal,
      );
      final item = row.item.toUpperCase();
      final itemLeft = board.left + 64 + time.width + 26;
      final room = board.right - 140 - itemLeft;
      final small = text.layout(
        item,
        LrType.chalk(
          _fit(text, item, row.done ? 34 : 54, room),
          color: itemColour,
        ),
        maxWidth: room,
      );
      LrText.draw(
        canvas,
        small,
        Offset(itemLeft, y + 6),
        anchor: const Offset(0, .5),
        reveal: reveal,
      );
      if (row.done) {
        LrProps.tick(
          canvas,
          Offset(board.right - 118, y - 30),
          56,
          _p(lb, 3.0 + done, 3.5 + done),
        );
        done++;
      }
    }
    if (more > 0) {
      LrText.draw(
        canvas,
        text.layout(
          words.specialsMore(more),
          LrType.chalk(44, color: LrColors.chalkDim),
        ),
        Offset(board.left + 64, top + step * rows.length),
        anchor: const Offset(0, .5),
        reveal: _p(lb, .8 + .3 * rows.length, 1.4 + .3 * rows.length),
      );
    }
    canvas.restore();
  }

  /// The rows the board shows: all of [specials] up to [maxRows], else
  /// one less and a "+N MORE" row.
  static List<LrSpecial> rowsOf(List<LrSpecial> specials) =>
      specials.length <= maxRows ? specials : specials.sublist(0, maxRows - 1);

  /// [size], or smaller so [label] fits [width].
  static double _fit(LrText text, String label, double size, double width) {
    final w = text
        .layout(label, LrType.chalk(size, color: LrColors.chalk))
        .width;
    return w <= width ? size : math.max(size * .55, size * width / w);
  }

  static double _p(double lb, double from, double to) =>
      ((lb - from) / (to - from)).clamp(0.0, 1.0);
}
