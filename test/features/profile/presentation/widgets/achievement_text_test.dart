import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/profile/domain/entities/achievement_entity.dart';
import 'package:traviato/features/profile/presentation/widgets/achievement_text.dart';
import 'package:traviato/l10n/app_localizations.dart';

import '../../fakes/fake_profile_repository.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ru = lookupAppLocalizations(const Locale('ru'));

  String line(
    AppLocalizations l10n,
    AchievementMetric metric,
    int current,
    int target,
  ) => achievementProgress(
    l10n,
    buildAchievement(metric: metric, currentValue: current, target: target),
  );

  group('achievementProgress, English', () {
    test('formats as "N OF TARGET UNIT", capped at target', () {
      expect(line(en, AchievementMetric.daysLogged, 9, 14), '9 OF 14 DAYS');
      expect(line(en, AchievementMetric.stars, 300, 250), '250 OF 250 STARS');
    });

    test('each metric has its own unit; notes count days', () {
      expect(line(en, AchievementMetric.trips, 2, 5), '2 OF 5 MEMORIES');
      expect(
        line(en, AchievementMetric.countries, 6, 10),
        '6 OF 10 COUNTRIES',
      );
      expect(line(en, AchievementMetric.photos, 3, 50), '3 OF 50 PHOTOS');
      expect(line(en, AchievementMetric.notes, 1, 20), '1 OF 20 DAYS');
    });

    test('a target of one is singular', () {
      expect(line(en, AchievementMetric.trips, 1, 1), '1 OF 1 MEMORY');
    });
  });

  group('achievementProgress, Russian (#479)', () {
    test('the unit is genitive plural after most targets', () {
      expect(
        line(ru, AchievementMetric.countries, 0, 10),
        '0 ИЗ 10 СТРАН',
      );
      expect(line(ru, AchievementMetric.daysLogged, 9, 14), '9 ИЗ 14 ДНЕЙ');
      expect(line(ru, AchievementMetric.stars, 106, 250), '106 ИЗ 250 ЗВЁЗД');
      expect(line(ru, AchievementMetric.photos, 47, 50), '47 ИЗ 50 ФОТО');
      expect(line(ru, AchievementMetric.trips, 2, 5), '2 ИЗ 5 СОБЫТИЙ');
    });

    test('and genitive singular after 1, 21… (not 11)', () {
      expect(line(ru, AchievementMetric.trips, 1, 1), '1 ИЗ 1 СОБЫТИЯ');
      expect(
        line(ru, AchievementMetric.countries, 3, 21),
        '3 ИЗ 21 СТРАНЫ',
      );
      expect(line(ru, AchievementMetric.daysLogged, 3, 11), '3 ИЗ 11 ДНЕЙ');
    });
  });
}
