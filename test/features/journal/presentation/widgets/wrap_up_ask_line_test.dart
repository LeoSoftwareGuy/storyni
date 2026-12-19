import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/l10n/app_localizations.dart';

void main() {
  final ru = lookupAppLocalizations(const Locale('ru'));

  test('Russian ask lines', () {
    expect(
      ru.journal_wrapUpAskPhotosAndNote(2),
      'Добавьте ещё 2 фото и одну заметку, чтобы открыть фильм.',
    );
    expect(
      ru.journal_wrapUpAskPhotos(1),
      'Добавьте ещё 1 фото, чтобы открыть фильм.',
    );
  });

  test('Russian ask lines with photos set to Don\'t show (#596)', () {
    expect(
      ru.journal_wrapUpAskPhotosHidden(3, 5),
      'Добавьте ещё 3 фото для фильма (5 с отметкой «Не показывать»).',
    );
    expect(
      ru.journal_wrapUpAskPhotosAndNoteHidden(1, 2),
      'Добавьте ещё 1 фото и одну заметку для фильма '
      '(2 с отметкой «Не показывать»).',
    );
  });

  test('the cap hint from docs/film-refresh-rules.md (#596)', () {
    expect(
      ru.wrapUp_refreshCappedHint,
      'Новые фото и заметки полностью появятся в фильме завтра.',
    );
    expect(
      lookupAppLocalizations(const Locale('en')).wrapUp_refreshCappedHint,
      'Your newest photos and notes will be fully worked into your film tomorrow.',
    );
  });

  test('batch photo toast keeps the spec format', () {
    expect(ru.toast_photosLogged(6, 3), '+6 ✦ · 3 фото добавлено');
  });
}
