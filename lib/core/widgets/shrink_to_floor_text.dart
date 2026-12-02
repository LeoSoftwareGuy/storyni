import 'package:flutter/material.dart';

/// A UI label that shrinks rather than truncates (localization spec 4t,
/// "SHRINK"): first tightens letter-spacing down to [minLetterSpacing],
/// then steps the font size down to [minFontSize] to stay on one line.
/// If it still doesn't fit at the floor it wraps onto up to [maxLines]
/// lines. Never an ellipsis — UI labels don't truncate (#241).
///
/// With [fitLongestWord] the label may wrap between words from the start;
/// it only shrinks until its longest word fits on a line, so no word is
/// ever split in two (#479: "Путешественни/к" on an iPhone SE).
class ShrinkToFloorText extends StatelessWidget {
  const ShrinkToFloorText(
    this.text, {
    required this.style,
    required this.minFontSize,
    this.minLetterSpacing,
    this.maxLines = 1,
    this.textAlign,
    this.fitLongestWord = false,
    this.maxWidth,
    super.key,
  });

  final String text;
  final TextStyle style;
  final double minFontSize;
  final double? minLetterSpacing;
  final int maxLines;
  final TextAlign? textAlign;
  final bool fitLongestWord;

  /// The width to fit when the caller already knows it. Without one the
  /// label measures its constraints with a `LayoutBuilder` — which can't
  /// sit under an `IntrinsicHeight` (the achievement rows, #479).
  final double? maxWidth;

  static const _step = .5;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    // Measure what `Text` will actually draw: [style] merged over the
    // ambient default (theme letter-spacing, locale…). Measuring [style]
    // alone could call a word fitting that then wraps mid-way (#479).
    final drawn = DefaultTextStyle.of(context).style.merge(style);
    Text fit(double width) {
      final fitted = fittedStyle(
        text: fitLongestWord ? longestWord(text) : text,
        style: drawn,
        maxWidth: width,
        minFontSize: minFontSize,
        minLetterSpacing: minLetterSpacing,
        textScaler: scaler,
        textDirection: direction,
      );
      return Text(
        text,
        style: fitted.style,
        textAlign: textAlign,
        maxLines: fitted.fitsOnOneLine && !fitLongestWord ? 1 : maxLines,
        softWrap: fitLongestWord || !fitted.fitsOnOneLine,
      );
    }

    final width = maxWidth;
    if (width != null) return fit(width);
    return LayoutBuilder(
      builder: (context, constraints) => fit(constraints.maxWidth),
    );
  }

  /// The word of [text] with the most characters — the one that must fit.
  @visibleForTesting
  static String longestWord(String text) => text
      .split(RegExp(r'\s+'))
      .fold(
        '',
        (longest, word) => word.length > longest.length ? word : longest,
      );

  /// The largest style (tracking first, then size) that fits [text] on one
  /// line within [maxWidth]; the floor style when nothing does.
  @visibleForTesting
  static ({TextStyle style, bool fitsOnOneLine}) fittedStyle({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required double minFontSize,
    double? minLetterSpacing,
    TextScaler textScaler = TextScaler.noScaling,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    bool fits(TextStyle candidate) {
      if (!maxWidth.isFinite) return true;
      final painter = TextPainter(
        text: TextSpan(text: text, style: candidate),
        maxLines: 1,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout();
      final ok = !painter.didExceedMaxLines && painter.width <= maxWidth;
      painter.dispose();
      return ok;
    }

    var candidate = style;
    if (fits(candidate)) return (style: candidate, fitsOnOneLine: true);
    if (minLetterSpacing != null &&
        (candidate.letterSpacing ?? 0) > minLetterSpacing) {
      candidate = candidate.copyWith(letterSpacing: minLetterSpacing);
      if (fits(candidate)) return (style: candidate, fitsOnOneLine: true);
    }
    var size = candidate.fontSize ?? 14;
    while (size - _step >= minFontSize - 1e-9) {
      size -= _step;
      candidate = candidate.copyWith(fontSize: size);
      if (fits(candidate)) return (style: candidate, fitsOnOneLine: true);
    }
    return (style: candidate, fitsOnOneLine: false);
  }
}
