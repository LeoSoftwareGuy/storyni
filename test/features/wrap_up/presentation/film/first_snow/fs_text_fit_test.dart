import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_text.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_tokens.dart';

import 'fs_test_fonts.dart';

/// Words fit on the real fonts (#508): a text gets smaller type or more
/// lines, never "…", and every line stays inside its box — Latin and
/// Cyrillic alike.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFirstSnowFonts);

  final text = FsText();
  tearDownAll(text.dispose);

  void expectFits(
    String s,
    FsFont font,
    double maxW,
    int lines,
    double hi,
    double lo,
  ) {
    final f = text.fit(s, font, maxW, lines, hi, lo);
    expect(f.size, inInclusiveRange(lo, hi), reason: s);
    expect(f.lines.join(' ').contains('…'), isFalse, reason: s);
    // Every word is still there, in order.
    expect(
      f.lines.join(' ').replaceAll(RegExp(r'\s+'), ''),
      s.replaceAll(RegExp(r'\s+'), ''),
      reason: s,
    );
    for (final l in f.lines) {
      expect(
        text.measure(l, font, f.size),
        lessThanOrEqualTo(maxW + 0.5),
        reason: '"$l" in "$s"',
      );
    }
  }

  test('every example word fits its box', () {
    for (final name in FsExamples.names) {
      final story = FsExamples.byName(name);
      expectFits(story.title, FsFont.hand, 880, 3, 200, 96);
      for (final s in story.scenes) {
        if (s.line case final line?) {
          expectFits(line, FsFont.hand, 920, 3, 108, 64);
        }
        for (final p in s.photos) {
          if (p.caption case final c?) {
            expectFits(c, FsFont.marker, 520, 2, 58, 40);
          }
        }
      }
    }
  });

  test('Cyrillic and a word longer than the box', () {
    expectFits('Первый снег на Красной Поляне', FsFont.hand, 880, 3, 200, 96);
    expectFits('Достопримечательностями', FsFont.caps, 300, 2, 50, 36);
    expectFits('Гора и ёлки · 14 января', FsFont.serif, 900, 2, 70, 48);
    expectFits(
      'A very long winter caption that keeps going well past its strip',
      FsFont.mono,
      300,
      2,
      30,
      18,
    );
  });

  test('the fonts carry Cyrillic: no glyph falls back to a box', () {
    // Ahem (the fallback) draws every glyph 1 em wide; the real serif
    // doesn't.
    final w = text.measure('ЖЖЖ', FsFont.serif, 100);
    final i = text.measure('ііі', FsFont.serif, 100);
    expect(w, greaterThan(i * 1.5));
  });
}
