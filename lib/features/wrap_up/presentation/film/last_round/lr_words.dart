import 'package:intl/intl.dart' show DateFormat;

import '../../../../../l10n/app_localizations.dart';
import 'last_round_story.dart';

/// The film's fixed words in the UI language (#476), made once per story
/// and locale. The user's own words come from the story as they are.
class LrWords {
  LrWords(LastRoundStory story, AppLocalizations l10n)
    : specialsTitle = l10n.lastRound_specialsTitle.toUpperCase(),
      wallOfShame = l10n.lastRound_wallOfShame.toUpperCase(),
      lastOrders = l10n.lastRound_lastOrders.toUpperCase(),
      headline = (story.headline ?? l10n.lastRound_headline).toUpperCase(),
      receiptPlaces = l10n.lastRound_receiptPlaces.toUpperCase(),
      receiptPhotos = l10n.lastRound_receiptPhotos.toUpperCase(),
      receiptNotes = l10n.lastRound_receiptNotes.toUpperCase(),
      receiptHours = l10n.lastRound_receiptHours.toUpperCase(),
      receiptTotal = l10n.lastRound_receiptTotal.toUpperCase(),
      noteTag = story.note == null
          ? null
          : l10n.lastRound_noteTag(_two(story.note!.number)).toUpperCase(),
      weekday = DateFormat(
        'EEE',
        l10n.localeName,
      ).format(story.date).toUpperCase().replaceAll('.', ''),
      dayMonth = DateFormat(
        'd MMM',
        l10n.localeName,
      ).format(story.date).toUpperCase().replaceAll('.', ''),
      monthYear = DateFormat(
        'LLL y',
        l10n.localeName,
      ).format(story.date).replaceAll('.', ''),
      rounds = [
        for (var i = 1; i <= story.chapters.length; i++)
          l10n.lastRound_round('$i').toUpperCase(),
      ],
      tags = [
        for (var i = 1; i <= story.chapters.length; i++)
          l10n
              .lastRound_chapterTag(_two(i), _two(story.chapters.length))
              .toUpperCase(),
      ],
      _l10n = l10n;

  final String specialsTitle;
  final String wallOfShame;
  final String lastOrders;
  final String headline;
  final String receiptPlaces;
  final String receiptPhotos;
  final String receiptNotes;
  final String receiptHours;
  final String receiptTotal;

  /// "NOTE 04"; null without a note.
  final String? noteTag;

  /// The coaster's "FRI" and "13 NOV".
  final String weekday;
  final String dayMonth;

  /// The signature's "Nov 2026".
  final String monthYear;

  /// Each chapter's chalk title, "ROUND ONE".
  final List<String> rounds;

  /// Each chapter's receipt tab heading, "CH 01/03".
  final List<String> tags;

  final AppLocalizations _l10n;

  /// "+3 MORE" under a long Specials board.
  String specialsMore(int count) =>
      _l10n.lastRound_specialsMore(count).toUpperCase();

  /// "4 PRINTS · 20:41".
  String prints(int count, String time) =>
      '${_l10n.lastRound_prints(count).toUpperCase()} · $time';

  static String _two(int n) => n.toString().padLeft(2, '0');
}
