import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../../l10n/app_localizations.dart';
import 'field_notes_story.dart';

/// Every word Field Notes adds itself (#494, spec §1): the fixed labels,
/// counts and dates — in the film's language (`content.language`, the
/// notes' language), not the phone's. Nothing else on screen is ours: the
/// rest is the user's captions, lines, places, titles and name.
class FnWords {
  FnWords(this.story)
    : _l10n = lookupAppLocalizations(Locale(story.language)),
      _lang = story.language;

  final FieldNotesStory story;
  final AppLocalizations _l10n;
  final String _lang;

  String get plan => _l10n.fieldNotes_plan;
  // Stamps are capitals; the ARB keeps copy in sentence case.
  String get roll => _l10n.fieldNotes_roll.toUpperCase();
  String get ring => _l10n.fieldNotes_stampRing.toUpperCase();

  /// `DAY 3`, or `DAYS 3–4` for a group.
  String dayStamp(int first, int last) =>
      (first == last
              ? _l10n.fieldNotes_day(first)
              : _l10n.fieldNotes_days(first, last))
          .toUpperCase();

  /// The note page's signature day: `day 3`.
  String noteDay(int day) => _l10n.fieldNotes_noteDay(day);

  String days(int n) => _l10n.fieldNotes_countDays(n);

  String places(int n) => _l10n.fieldNotes_countPlaces(n);

  /// The closing's counts, zeros hidden: `4 days · 35 photos · …`.
  List<String> get counts {
    final c = story.counts;
    return [
      if (c.days > 0) _l10n.fieldNotes_countDays(c.days),
      if (c.photos > 0) _l10n.fieldNotes_countPhotos(c.photos),
      if (c.notes > 0) _l10n.fieldNotes_countNotes(c.notes),
      if (c.places > 0) _l10n.fieldNotes_countPlaces(c.places),
    ];
  }

  /// The opening's line under the name: dates · days · places (2 or more).
  String get openingLine => [
    dateLabel,
    if (story.counts.days > 0) days(story.counts.days),
    if (story.counts.places >= 2) places(story.counts.places),
  ].where((s) => s.isNotEmpty).join(' · ');

  /// `Storyni · Lena · July 2026`.
  String get signature {
    final name = story.firstName;
    return name == null
        ? _l10n.fieldNotes_signatureNoName(monthLabel)
        : _l10n.fieldNotes_signature(name, monthLabel);
  }

  /// `Jul 20–23, 2026` / `20–23 июля 2026`.
  String get dateLabel {
    final s = story.startDate;
    final e = story.endDate ?? s;
    if (s == null || e == null) return '';
    final ru = _lang == 'ru';
    if (s.year == e.year && s.month == e.month && s.day == e.day) {
      return ru
          ? DateFormat('d MMMM y', 'ru').format(s)
          : DateFormat('MMM d, y', 'en').format(s);
    }
    if (s.year == e.year && s.month == e.month) {
      return ru
          ? '${s.day}–${e.day} ${DateFormat('MMMM y', 'ru').format(s)}'
          : '${DateFormat('MMM', 'en').format(s)} ${s.day}–${e.day}, ${s.year}';
    }
    if (s.year == e.year) {
      return ru
          ? '${DateFormat('d MMMM', 'ru').format(s)} – '
                '${DateFormat('d MMMM y', 'ru').format(e)}'
          : '${DateFormat('MMM d', 'en').format(s)} – '
                '${DateFormat('MMM d, y', 'en').format(e)}';
    }
    final f = DateFormat(ru ? 'd MMMM y' : 'MMM d, y', _lang);
    return '${f.format(s)} – ${f.format(e)}';
  }

  /// `July 2026` / `июль 2026`.
  String get monthLabel {
    final s = story.startDate;
    if (s == null) return '';
    return DateFormat('LLLL y', _lang).format(s);
  }
}
