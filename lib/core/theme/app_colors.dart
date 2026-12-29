import 'package:flutter/material.dart';

/// Color tokens pulled from the Figma "Leo's team library" file (New memory
/// / Add trip frame, node 449:2) — dark navy background with an orange
/// accent. See `docs/issue-backlog.md` #3 for the source frame.
abstract class AppColors {
  static const Color background = Color(0xFF0C0F27);
  static const Color backgroundScrim = Color(0xB30C0F27);
  // "background-50" — `background`'s navy hue scaled darker (not a
  // different, more violet color), so it reads as unmistakably dark blue
  // rather than purple. Cards in the `surface*` navy family read as a
  // distinct layer on top of it instead of blending in (e.g. Plan's quest
  // cards).
  static const Color background50 = Color(0xFF0A0D21);
  static const Color surface = Color(0xB3131736);
  static const Color surfaceBorder = Color(0x991D2248);
  static const Color surfaceDisabled = Color(0xB31D2248);
  // Card fill for idle/unchecked rows on very dark screens (e.g. Plan) where
  // `surface` reads as barely-there — bumped opacity so the card visibly
  // separates from the background instead of melting into it.
  static const Color surfaceElevated = Color(0xCC131736);

  // Hairlines on the Bonus page (#219): card borders and dividers
  // (#1D2248 @ 90%), and the softer row separators (@ 70%).
  static const Color hairline = Color(0xE61D2248);
  static const Color hairlineSoft = Color(0xB31D2248);

  static const Color textPrimary = Color(0xFFFBFAF6);
  static const Color textSecondary = Color(0xFFAEACB7);
  static const Color textTertiary = Color(0xFF6D6D7A);
  static const Color textMuted = Color(0xFF92909E);
  // Overlaid on photography — pure white, distinct from the app's off-white
  // textPrimary, matching the Figma photo-hero/card treatment.
  static const Color textOnPhoto = Color(0xFFFFFFFF);
  static const Color textOnPhotoMuted = Color(0xB3FFFFFF);

  static const Color primary = Color(0xFFF29520);
  static const Color primaryTint = Color(0x26F29520);
  // Warm light variant of primary — serif emphasis spans, headline italics.
  static const Color primaryLight = Color(0xFFF2A65A);
  static const Color accentCoral = Color(0xFFFF6D79);
  static const Color accentCoralTint = Color(0x26FF6D79);
  static const Color accentPurple = Color(0xFF8962C5);
  static const Color accentPurpleTint = Color(0x1A8962C5);
  // Light variant of accentPurple — compare column B text.
  static const Color accentPurpleLight = Color(0xFFC9A9F5);
  // Shopping category color.
  static const Color accentBlue = Color(0xFF4FB0D8);
  // Success / positive — Activities category color.
  static const Color success = Color(0xFF5FBF8E);

  // Add expense sheet (#516): category tile and icon colors that sit
  // between the app's accents — Drinks, Accommodation and Shopping. Each is
  // at least 3:1 on `surface`.
  static const Color expenseDrinks = Color(0xFFB89AE8);
  static const Color expenseAccommodation = Color(0xFFA98BE0);
  static const Color expenseShopping = Color(0xFFFF9AA3);
  // The memory switcher panel, a step above the sheet.
  static const Color sheetRaised = Color(0xFF1A1F45);

  /// Journal timeline (#401, docs/design/journal-notes/): a photo row's dot
  /// on the rail (notes use [primary]).
  static const Color timelinePhotoDot = Color(0xFF4B4A63);

  /// The EARLIER NOTE chip's fill: [accentPurple] at 16%.
  static const Color accentPurpleChip = Color(0x298962C5);

  /// The fill behind a destructive swipe action (a note's Delete, #407).
  static const Color danger = Color(0xFFE2525F);

  /// Destructive text on a dark sheet (the delete-note confirm, #401).
  static const Color dangerText = Color(0xFFFF8A94);

  // Modal barrier scrim — #07091A @ 72%.
  static const Color scrim = Color(0xB807091A);
  // Wrap-Up Film's own background (docs/design/WRAP_UP_FILM_FLUTTER_SPEC.md `bg`) —
  // deliberately distinct from `background`; it's the opaque form of
  // `scrim`'s base color, used pervasively across the film's chrome.
  static const Color filmBackground = Color(0xFF07091A);

  // --- Kept Memory page (#279, docs/design/kept-memory) -----------------
  // Day-note body text — a warm off-white a step softer than textPrimary,
  // so long notes read as quoted voice rather than UI.
  static const Color noteText = Color(0xFFE8E5DD);
  // Full-screen photo viewer ground — darker than filmBackground, so photos
  // pop with no visible frame.
  static const Color viewerBackground = Color(0xFF05060F);

  // --- Paper (Journal note page, docs/design/JOURNAL_NOTE_PAGETURN_SPEC.md
  // §2, #205) ------------------------------------------------------------
  // The notebook is a light island in the dark app; the full-screen
  // backdrop behind it is `filmBackground`.
  static const Color paper = Color(0xFFF3EDE0);

  /// The note editor's sheet, card and tool row (#663).
  static const Color paperSheet = Color(0xFFF1EDE1);
  static const Color paperCard = Color(0xFFF6F3EA);
  static const Color paperDock = Color(0xFFEAE5D8);

  /// The writing card's border and caret while typing: 3.2:1 on the sheet.
  static const Color paperFocus = Color(0xFFC46F0E);
  static const Color paperHint = Color(0xFF77748A);
  static const Color micStart = Color(0xFFE8963A);
  static const Color micEnd = Color(0xFFEC6E7C);
  // Stacked page edges peeking out behind the writing page (front → back).
  static const Color paperEdge = Color(0xFFE2DCCB);
  static const Color paperEdgeBack = Color(0xFFD6CFBC);
  // Light end of the turned page's back-face gradient.
  static const Color paperBackLight = Color(0xFFEAE2D0);
  static const Color paperInk = Color(0xFF1E1B3A);
  // Existing (read-only) entry text — faded ink.
  static const Color paperInkOld = Color(0xFF625D7A);
  static const Color paperInkMuted = Color(0xFF5A5770);
  // Ruled lines and the dock divider — ink @ 10%.
  static const Color paperRule = Color(0x1A1E1B3A);
  static const Color paperDockLabel = Color(0xFF4A4762);
  // Voice dictation (#206): waveform bars and the "LISTENING · 0:07" line.
  // The recording mic itself is `accentCoral`.
  static const Color paperWave = Color(0xFFE2525F);
  static const Color paperListenInk = Color(0xFFA2343F);
  static const Color polaroid = Color(0xFFFFFFFF);
  // Drop shadow under the turning page — black @ 25%.
  static const Color paperDropShadow = Color(0x40000000);

  // Film passes (#600, FILM_PASSES.md §3).
  /// The preview's end card: navy @ .82 over an 18 px backdrop blur.
  static const Color glassCard = Color(0xD10E1031);

  /// The glass card's border: fg2 @ .18.
  static const Color glassBorder = Color(0x2EAEACB7);

  /// Small mono labels on navy (footer, "per year"): 4.5:1, where
  /// [textTertiary] isn't.
  static const Color label = Color(0xFF8E8C9B);

  /// An option card's badge fill.
  static const Color badgeFill = Color(0xFF2A2240);

  /// A used pass in the Profile's pass counter: fg2 @ .3.
  static const Color passUsed = Color(0x4DAEACB7);

  // The Storyni balloon (assets/images/create/balloon.svg), shared by the
  // create journey, the film-building screen and the inline balloon (#618):
  // envelope [primary], light gore [primaryLight], band [accentCoral].
  /// The envelope's left, shaded gore.
  static const Color balloonShade = Color(0xFFD9821A);

  /// The cream highlight on the envelope (drawn at 32 %).
  static const Color balloonHighlight = Color(0xFFFFF3DC);

  /// The ropes (drawn at 75 %): the cream text colour.
  static const Color balloonRopes = Color(0xBFFBFAF6);
  static const Color balloonBasket = Color(0xFF8A5A2B);
  static const Color balloonBasketBand = Color(0xFF5E3B19);

  /// The burner's flame.
  static const Color balloonFlame = Color(0xFFFFC15A);

  /// The burner's light on the envelope's underside (alpha set per frame).
  static const Color balloonGlow = Color(0xFFFFC46E);

  // The film-building screen's night sky (#618, BALLOON-LOADING.md §0).
  static const Color buildSkyTop = Color(0xFF14123A);
  static const Color buildSkyBottom = Color(0xFF1C1850);

  /// The save sheet's gradient middle stop (#617, BALLOON-LOADING.md §3.1:
  /// skyBottom → `#16133F` → skyTop).
  static const Color buildSkyMid = Color(0xFF16133F);

  /// Behind the save sheet, over the paused film: `rgba(5,6,18,.6)`.
  static const Color saveSheetScrim = Color(0x99050612);

  /// Clouds, drawn at 7–16 %.
  static const Color buildCloud = Color(0xFFC4BEE8);

  /// The blank polaroids the balloon collects, and their window.
  static const Color buildPolaroid = Color(0xFFF4EBDD);
  static const Color buildPolaroidWindow = Color(0xFFD9CCB8);

  /// The polaroids' soft shadow: black at 25 %.
  static const Color buildCardShadow = Color(0x40000000);

  // The Storyni Director (#672, docs/design/storyni-director/).
  /// The sentence, and the facts under it.
  static const Color directorSentence = Color(0xFFC9C7D4);
  static const Color directorFact = Color(0xFFD6D4E0);

  /// The sheet's top edge, grab handle and list lines.
  static const Color directorSheetEdge = Color(0x29AEACB7);
  static const Color directorGrabber = Color(0x59AEACB7);

  /// The sample memory's polaroids, note ink, film title and corners.
  static const Color directorCard = Color(0xFFFBF7EE);
  static const Color directorInk = Color(0xFF2A2640);
  static const Color directorTitle = Color(0xFFFBF3E4);

  /// The finished page's grade, top to bottom.
  static const Color directorGradeTop = Color(0xFF140E28);
  static const Color directorGradeMid = Color(0xFF0C0A1E);
  static const Color directorGradeBottom = Color(0xFF0A081A);

  /// The veil behind the status bar over a photo hero (#663).
  static const Color heroVeil = Color(0xFF07091A);

  /// Tints an accent [color] to the given [opacity] (0–1) for icon-chip
  /// fills, card washes and borders — the 10–18% alpha fills used throughout
  /// the redesign (e.g. `AppColors.tint(AppColors.primary, .16)`).
  static Color tint(Color color, double opacity) =>
      color.withValues(alpha: opacity);
}
