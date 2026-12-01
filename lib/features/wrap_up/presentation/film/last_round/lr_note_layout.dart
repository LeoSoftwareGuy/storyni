import 'package:flutter/painting.dart';

import '../../../domain/film_text_rules.dart';
import 'lr_tokens.dart';
import 'lr_type.dart';

/// The note as typed on the receipt (#476): uppercase, the user's line
/// breaks kept, wrapped to the receipt's text width as the device lays it
/// out (so the film is measured with its real fonts). Never cut with "…":
/// smaller type on more lines, else the note's first whole sentences that
/// fit, else no Note scene.
class LrNoteLines {
  const LrNoteLines(this.lines, this.fontSize);

  final List<String> lines;
  final double fontSize;

  int get characters => lines.fold(0, (n, l) => n + l.runes.length);

  /// The receipt's text column, px on the 1080 frame: about 15
  /// characters at the largest size, like the reference.
  static const textWidth = 380.0;

  /// (font size, most lines) the receipt tries, in order.
  static const layouts = [(38.0, 7), (32.0, 9), (27.0, 12)];

  static TextStyle styleFor(double size) => LrType.mono(
    size,
    weight: 600,
    color: LrColors.ink,
    letterSpacing: 1,
  );

  /// The lines for [note], or null when not even its first sentence fits.
  static LrNoteLines? forNote(String note) {
    for (final (size, maxLines) in layouts) {
      final lines = wrap(note, size);
      if (lines.isNotEmpty && lines.length <= maxLines) {
        return LrNoteLines(lines, size);
      }
    }
    final (size, maxLines) = layouts.last;
    final lead = FilmTextRules.leadingSentencesThatFit(
      note,
      (text) => wrap(text, size).length <= maxLines,
    );
    return lead == null ? null : LrNoteLines(wrap(lead, size), size);
  }

  /// [note] in capitals, wrapped greedily by measured width at [size]; a
  /// new sentence starts a new line, like the reference receipt.
  static List<String> wrap(String note, double size) {
    final style = styleFor(size);
    double width(String s) {
      final p = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = p.width;
      p.dispose();
      return w;
    }

    final lines = <String>[];
    for (final paragraph in note.toUpperCase().split('\n')) {
      var line = '';
      for (final word in paragraph.split(RegExp(r'\s+'))) {
        if (word.isEmpty) continue;
        final next = line.isEmpty ? word : '$line $word';
        final ended = RegExp(r'[.!?…]$').hasMatch(line);
        if (line.isNotEmpty && (ended || width(next) > textWidth)) {
          lines.add(line);
          line = word;
        } else {
          line = next;
        }
      }
      if (line.isNotEmpty) lines.add(line);
    }
    // A single word wider than the receipt: it doesn't fit at this size.
    if (lines.any((l) => !l.contains(' ') && width(l) > textWidth)) {
      return List.filled(99, '');
    }
    return lines;
  }

  /// The line the marker circles: the first line of the note's last
  /// sentence (the reference circles "BEST NIGHT").
  int get circled {
    for (var i = lines.length - 1; i > 0; i--) {
      if (RegExp(r'[.!?…]$').hasMatch(lines[i - 1].trim())) return i;
    }
    return lines.length - 1;
  }
}
