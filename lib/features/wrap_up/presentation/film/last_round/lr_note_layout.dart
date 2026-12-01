import 'dart:math' as math;

import '../../../domain/film_text_rules.dart';

/// The note as printed on the check (#476; LAST_ROUND_SPEC §5.7): in
/// capitals, the user's line breaks kept, wrapped at word boundaries to
/// [maxChars] characters a line, at most [maxLines] lines, sized so the
/// longest line fits ([fontSize]). Never cut with "…" (the issue's rule
/// over the prototype's): a longer note keeps its first whole sentences
/// that fit, else there is no Note scene.
class LrNoteLines {
  const LrNoteLines(this.lines, {this.circle});

  final List<String> lines;

  /// The line the red marker circles; null = the second-to-last.
  final int? circle;

  static const maxChars = 16;
  static const maxLines = 5;

  /// The print column's width and the type's largest size on the 1080
  /// frame; [charWidth] is IBM Plex Mono's advance per em.
  static const textWidth = 430.0;
  static const maxSize = 64.0;
  static const charWidth = 0.68;

  int get characters => lines.fold(0, (n, l) => n + l.runes.length);

  /// `fit(longest, 430, 64, 0.68)`.
  double get fontSize {
    final longest = lines.fold(0, (n, l) => math.max(n, l.runes.length));
    return math.min(maxSize, textWidth / (math.max(1, longest) * charWidth));
  }

  /// Each line's height.
  double get lineHeight => fontSize * 1.32;

  /// The circled line.
  int get circled =>
      (circle ?? lines.length - 2).clamp(0, math.max(0, lines.length - 1));

  /// The lines for [note], or null when not even its first sentence fits.
  static LrNoteLines? forNote(String note) {
    bool fits(List<String> l) => l.isNotEmpty && l.length <= maxLines;
    final bySentence = wrap(note);
    if (fits(bySentence)) return LrNoteLines(bySentence);
    final filled = wrap(note, bySentence: false);
    if (fits(filled)) return LrNoteLines(filled);
    final lead = FilmTextRules.leadingSentencesThatFit(
      note,
      (text) => fits(wrap(text, bySentence: false)),
    );
    if (lead == null) return null;
    final short = wrap(lead);
    return LrNoteLines(fits(short) ? short : wrap(lead, bySentence: false));
  }

  /// [note] in capitals, at most [maxChars] a line; a word longer than a
  /// line stands on its own (the type shrinks to fit it). [bySentence]: each
  /// sentence starts a line and is spread evenly over the fewest lines it
  /// needs (the prototype's "BEST NIGHT / OF THE YEAR."); else the words
  /// fill each line.
  static List<String> wrap(String note, {bool bySentence = true}) {
    final lines = <String>[];
    for (final paragraph in note.toUpperCase().split('\n')) {
      final words = paragraph.split(RegExp(r'\s+'))
        ..removeWhere((w) => w.isEmpty);
      if (!bySentence) {
        lines.addAll(_fill(words, maxChars));
        continue;
      }
      var sentence = <String>[];
      for (final word in words) {
        sentence.add(word);
        if (RegExp(r'[.!?…]["»”)]*$').hasMatch(word)) {
          lines.addAll(_balanced(sentence));
          sentence = [];
        }
      }
      if (sentence.isNotEmpty) lines.addAll(_balanced(sentence));
    }
    return lines;
  }

  /// [words] over the fewest lines of [maxChars], each as short as that
  /// allows.
  static List<String> _balanced(List<String> words) {
    final fewest = _fill(words, maxChars).length;
    final length = words.join(' ').runes.length;
    for (var limit = (length / fewest).ceil(); limit < maxChars; limit++) {
      final lines = _fill(words, limit);
      if (lines.length == fewest) return lines;
    }
    return _fill(words, maxChars);
  }

  static List<String> _fill(List<String> words, int limit) {
    final lines = <String>[];
    var line = '';
    for (final word in words) {
      final next = line.isEmpty ? word : '$line $word';
      if (line.isNotEmpty && next.runes.length > limit) {
        lines.add(line);
        line = word;
      } else {
        line = next;
      }
    }
    if (line.isNotEmpty) lines.add(line);
    return lines;
  }
}
