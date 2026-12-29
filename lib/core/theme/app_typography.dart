import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_glass.dart';

/// Typography tokens: Fraunces (serif; Literata in Russian, #239) for headings, Roboto (sans) for body
/// and labels — matching the Figma "Leo's team library" frames, plus the
/// redesign handoff's JetBrains Mono label voice and additional serif roles
/// (see `docs/design/README.md` § Typography).
abstract class AppTypography {
  /// The largest text scale the app honours (#479): iOS's largest regular
  /// size (XXXL, 23 pt body over 17 pt) — every screen was checked at it on
  /// an iPhone SE. The accessibility sizes above it (up to ~3.1×) split
  /// words mid-way and clip numbers, so they're held here.
  static const maxTextScale = 1.35;

  /// The bundled Cyrillic-capable serif (#239).
  static const literata = 'Literata';

  static var _serifIsLiterata = false;

  /// Picks the serif for the UI language (spec Phase 3): Literata for every
  /// serif role in Russian — Latin included, so no line mixes two serifs —
  /// and Fraunces otherwise. Called by the app root whenever the locale
  /// changes, before the tree rebuilds.
  static void useLocale(Locale locale) {
    _serifIsLiterata = locale.languageCode == 'ru';
    _eyebrowEm = switch (locale.languageCode) {
      'ru' => .08,
      _ => _defaultEyebrowEm,
    };
  }

  /// Mono eyebrow tracking in em (spec 4t, "Mono eyebrows"): longer RU
  /// caps get .08em instead of the English ~.14em, so they wrap later.
  static const _defaultEyebrowEm = 1.3 / 9.5;
  static var _eyebrowEm = _defaultEyebrowEm;

  /// Letter-spacing for mono caps at [fontSize] in the current locale.
  static double eyebrowTracking(double fontSize) => fontSize * _eyebrowEm;

  /// Whether serif roles currently render in Literata.
  static bool get serifIsLiterata => _serifIsLiterata;

  /// A serif style in the current locale's serif. Every serif falls back to
  /// Literata, so Russian user text (a note, a memory name) under an
  /// English UI renders in Literata rather than the system
  /// serif.
  static TextStyle serif({
    double? fontSize,
    double? height,
    FontWeight fontWeight = FontWeight.w400,
    FontStyle? fontStyle,
    double? letterSpacing,
    Color? color,
  }) {
    if (_serifIsLiterata) {
      return TextStyle(
        fontFamily: literata,
        fontSize: fontSize,
        height: height,
        fontWeight: fontWeight,
        fontStyle: fontStyle,
        letterSpacing: letterSpacing,
        color: color,
        // A variable font: Flutter doesn't map fontWeight onto `wght`.
        fontVariations: [FontVariation.weight(fontWeight.value.toDouble())],
      );
    }
    return GoogleFonts.fraunces(
      fontSize: fontSize,
      height: height,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      letterSpacing: letterSpacing,
      color: color,
    ).copyWith(fontFamilyFallback: const [literata]);
  }

  /// Hero headline (landing, wrap-up). Callers wrap the emphasis span in
  /// `.copyWith(fontStyle: FontStyle.italic, color: AppColors.primaryLight)`.
  static TextStyle get heroHeadline => serif(
    fontSize: 40,
    height: 1.05,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );

  /// Screen title (Fraunces 26–30/1.15 in the spec).
  static TextStyle get screenTitle => serif(
    fontSize: 28,
    height: 1.15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Big number: totals, stats, day counts (Fraunces 21–42/1).
  static TextStyle get bigNumber => serif(
    fontSize: 30,
    height: 1.0,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Italic pull-quote / narrative copy.
  static TextStyle get pullQuote => serif(
    fontSize: 15,
    height: 1.7,
    fontWeight: FontWeight.w400,
    fontStyle: FontStyle.italic,
    color: AppColors.textSecondary,
  );

  /// Body emphasis / list item (Roboto 500, 12.5–14).
  static TextStyle get bodyEmphasis => GoogleFonts.roboto(
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  /// Eyebrow / metadata label voice: dates, counts, category names, section
  /// headers. Always rendered uppercase — callers apply `.toUpperCase()` to
  /// the string themselves, since [TextStyle] has no text-transform.
  static TextStyle get mono => GoogleFonts.jetBrainsMono(
    fontSize: 9.5,
    height: 1.3,
    fontWeight: FontWeight.w500,
    // ~.14em in English (spec range .10–.18em); .08em in Russian.
    letterSpacing: eyebrowTracking(9.5),
    color: AppColors.textTertiary,
  );

  /// Journal timeline (#401, docs/design/journal-notes/ §3): a note's body.
  static TextStyle get timelineNote => serif(
    fontSize: 14.5,
    height: 1.6,
    fontStyle: FontStyle.italic,
    color: AppColors.textPrimary,
  );

  /// Journal timeline: a time on the rail or a photo's pill (Mono 500 11).
  static TextStyle get timelineTime => GoogleFonts.jetBrainsMono(
    fontSize: 11,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 11 * .03,
    color: AppColors.primaryLight,
  );

  /// Journal timeline: "more" / "less" / "＋ Add a note" (Roboto 600 11).
  static TextStyle get timelineLink => GoogleFonts.roboto(
    fontSize: 11,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  /// Journal timeline: a photo's caption (Roboto 400 11.5/1.4).
  static TextStyle get timelineCaption => GoogleFonts.roboto(
    fontSize: 11.5,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Journal timeline: the "On photo" chip and day subtitle (Roboto 500).
  static TextStyle get timelineMeta => GoogleFonts.roboto(
    fontSize: 10.5,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  static TextStyle get displaySerif => serif(
    fontSize: 22,
    height: 33 / 22,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static TextStyle get headlineSerif => serif(
    fontSize: 20,
    height: 30 / 20,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// The film-building screen's headline (#618): Fraunces 28/1.15, cream
  /// (Russian falls back to Literata).
  static TextStyle get filmBuildHeadline =>
      serif(fontSize: 28, height: 1.15, color: AppColors.textPrimary);

  /// The film-building screen's small line (#618): Roboto 14/1.45.
  static TextStyle get filmBuildLine => GoogleFonts.roboto(
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// The save sheet's headline (#617, BALLOON-LOADING.md §3.1): Fraunces
  /// 24/1.2, cream.
  static TextStyle get filmSaveHeadline =>
      serif(fontSize: 24, height: 1.2, color: AppColors.textPrimary);

  /// The save sheet's small line: Roboto 13/1.45, muted.
  static TextStyle get filmSaveLine => GoogleFonts.roboto(
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// The film options row (Save video, "Saving · 42%"): Roboto 500 14,
  /// cream (§4).
  static TextStyle get filmOptionsRow => GoogleFonts.roboto(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  // The Storyni Director's sheets (#672, STORYNI-DIRECTOR.md §4–5).
  /// The sign-up screen's kicker and headline (smaller on a short phone).
  static TextStyle get directorEyebrow => GoogleFonts.jetBrainsMono(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 10 * .2,
    color: AppColors.primaryLight,
  );

  static TextStyle directorHeadline({required bool isCompact}) => serif(
    fontSize: isCompact ? 29 : 34,
    height: 1.1,
    color: AppColors.textPrimary,
  );

  /// The Profile row, and the turn-off dialog's title.
  static TextStyle get directorProfileTitle => GoogleFonts.roboto(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get directorProfileLine => GoogleFonts.roboto(
    fontSize: 13,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static TextStyle get directorDialogTitle =>
      serif(fontSize: 21, height: 1.2, color: AppColors.textPrimary);

  static TextStyle get directorSheetTitle =>
      serif(fontSize: 24, height: 1.2, color: AppColors.textPrimary);

  static TextStyle get directorSentence => GoogleFonts.roboto(
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.directorSentence,
  );

  static TextStyle get directorLead => GoogleFonts.roboto(
    fontSize: 13.5,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.directorSentence,
  );

  static TextStyle get directorFact => GoogleFonts.roboto(
    fontSize: 13,
    height: 1.42,
    fontWeight: FontWeight.w400,
    color: AppColors.directorFact,
  );

  static TextStyle get directorLink => GoogleFonts.roboto(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.primaryLight,
    decoration: TextDecoration.underline,
    decorationColor: AppColors.tint(AppColors.primaryLight, .45),
  );

  static TextStyle get directorGroupLabel => GoogleFonts.jetBrainsMono(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 10 * .16,
    color: AppColors.label,
  );

  static TextStyle get directorRow => GoogleFonts.roboto(
    fontSize: 14.5,
    height: 1.35,
    fontWeight: FontWeight.w400,
    color: AppGlass.labelSecondary,
  );

  /// The full-width buttons' labels: the amber one and the glass one.
  static TextStyle glassWideLabel({required bool isFilled}) =>
      GoogleFonts.roboto(
        fontSize: isFilled ? 16.5 : 15.5,
        fontWeight: isFilled ? FontWeight.w600 : FontWeight.w500,
      );

  /// The animation's small label over the title; its size is set per frame.
  static TextStyle get directorKicker => GoogleFonts.jetBrainsMono(
    fontWeight: FontWeight.w500,
    color: AppColors.primaryLight,
  );

  static TextStyle get buttonLabel => GoogleFonts.roboto(
    fontSize: 15,
    height: 18 / 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// A glass text button's label (#663): Roboto 15, 600 for primary, 500
  /// for secondary.
  static TextStyle glassLabel({required bool isPrimary}) => GoogleFonts.roboto(
    fontSize: 15,
    fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w500,
  );

  /// The small glass button's label (the note editor's language pill).
  static TextStyle get glassLabelSmall => GoogleFonts.jetBrainsMono(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 13 * .06,
  );

  /// The Film button's label (#663).
  static TextStyle get glassFilmLabel => GoogleFonts.roboto(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// Photo / Note in the Journal's bottom bar.
  static TextStyle get glassBarItem => GoogleFonts.roboto(
    fontSize: 11.5,
    height: 1.2,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
    color: AppGlass.label,
  );

  /// The glass top bar's title: Mono 11, .2em, cream at 72 %.
  static TextStyle get glassBarTitle => GoogleFonts.jetBrainsMono(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 11 * .2,
    color: AppGlass.title,
  );

  static TextStyle get bodyInput => GoogleFonts.roboto(
    fontSize: 14,
    height: 21 / 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static TextStyle get fieldLabel => GoogleFonts.roboto(
    fontSize: 13,
    height: 19.5 / 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  static TextStyle get chipLabel => GoogleFonts.roboto(
    fontSize: 12.5,
    height: 15 / 12.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  static TextStyle get caption => GoogleFonts.roboto(
    fontSize: 10,
    height: 15 / 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.25,
    color: AppColors.textMuted,
  );

  // --- Journal note page (docs/design/JOURNAL_NOTE_PAGETURN_SPEC.md §2–4,
  // #205) ----------------------------------------------------------------

  /// Forces every body line onto one grid, so the text keeps sitting on the
  /// rules whatever the font's own metrics are.
  static const StrutStyle noteBodyStrut = StrutStyle(
    fontSize: 20,
    height: 1.4,
    forceStrutHeight: true,
  );

  /// Note body: Fraunces italic 20 on a 28px line (#663).
  static TextStyle get noteBody => serif(
    fontSize: 20,
    height: 1.4,
    fontWeight: FontWeight.w400,
    fontStyle: FontStyle.italic,
    color: AppColors.paperInk,
  );

  /// A photo's note in its navy editor (#663).
  static TextStyle get photoNoteBody => serif(
    fontSize: 19,
    height: 1.5,
    fontStyle: FontStyle.italic,
    color: AppColors.textPrimary,
  );

  /// Writing-page title.
  static TextStyle get noteTitle => serif(
    fontSize: 32,
    height: 1.15,
    fontWeight: FontWeight.w400,
    color: AppColors.paperInk,
  );

  /// "DAY 2 · 13 AUG" on the writing page (uppercase by caller).
  static TextStyle get noteStamp =>
      mono.copyWith(fontSize: 9.5, color: AppColors.paperInkMuted);

  /// The dock's "Aa" button glyph.
  static TextStyle get noteDockAa => serif(
    fontSize: 20,
    height: 1,
    fontWeight: FontWeight.w500,
    color: AppColors.paperInk,
  );

  /// Label under the mic button.
  static TextStyle get noteDockLabel => GoogleFonts.roboto(
    fontSize: 13,
    height: 1.25,
    fontWeight: FontWeight.w500,
    color: AppColors.paperDockLabel,
  );

  /// The word count under the language pill.
  static TextStyle get noteDockCounter => mono.copyWith(
    fontSize: 10,
    letterSpacing: 10 * .12,
    color: AppColors.paperInkMuted,
  );

  /// "LISTENING · 0:07" above the dock while dictating — Mono 10, .12em.
  static TextStyle get noteListening => mono.copyWith(
    fontSize: 10,
    letterSpacing: 1.2,
    color: AppColors.paperListenInk,
  );

  /// Inline "Microphone is off…" notice under the dock.
  static TextStyle get noteNotice => GoogleFonts.roboto(
    fontSize: 12,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.paperInkMuted,
  );

  /// Title-page stamp — Mono 10, .2em.
  static TextStyle get titlePageStamp => mono.copyWith(
    fontSize: 10,
    letterSpacing: 2,
    color: AppColors.paperInkMuted,
  );

  /// Title-page title — Fraunces 32/1.15, centred by caller.
  static TextStyle get titlePageTitle => serif(
    fontSize: 32,
    height: 1.15,
    fontWeight: FontWeight.w400,
    color: AppColors.paperInk,
  );

  /// "128 words · 5 photos" under the polaroid.
  static TextStyle get titlePageMeta => serif(
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w400,
    fontStyle: FontStyle.italic,
    color: AppColors.paperInkMuted,
  );
}
