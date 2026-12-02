import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/profile/domain/entities/achievement_entity.dart';

import '../../fakes/fake_profile_repository.dart';

void main() {
  group('isEarned', () {
    test('true when earnedAt is set', () {
      final achievement = buildAchievement(earnedAt: DateTime(2026, 1, 1));
      expect(achievement.isEarned, isTrue);
    });

    test('false when earnedAt is null', () {
      final achievement = buildAchievement();
      expect(achievement.isEarned, isFalse);
    });
  });

  group('progress', () {
    test('is currentValue / target', () {
      final achievement = buildAchievement(currentValue: 9, target: 14);
      expect(achievement.progress, closeTo(9 / 14, 0.0001));
    });

    test('clamps at 1 when currentValue exceeds target', () {
      final achievement = buildAchievement(currentValue: 20, target: 10);
      expect(achievement.progress, 1.0);
    });

    test('is 0 when currentValue is 0', () {
      final achievement = buildAchievement(currentValue: 0, target: 10);
      expect(achievement.progress, 0.0);
    });
  });

  group('shownValue', () {
    test('is the current value below target', () {
      expect(buildAchievement(currentValue: 9, target: 14).shownValue, 9);
    });

    test('never shows past target', () {
      expect(buildAchievement(currentValue: 300, target: 250).shownValue, 250);
    });
  });

  group('AchievementMetric.fromDb', () {
    test('maps every db metric string', () {
      expect(AchievementMetric.fromDb('trips'), AchievementMetric.trips);
      expect(
        AchievementMetric.fromDb('countries'),
        AchievementMetric.countries,
      );
      expect(
        AchievementMetric.fromDb('days_logged'),
        AchievementMetric.daysLogged,
      );
      expect(AchievementMetric.fromDb('stars'), AchievementMetric.stars);
      expect(AchievementMetric.fromDb('photos'), AchievementMetric.photos);
      expect(AchievementMetric.fromDb('notes'), AchievementMetric.notes);
    });

    test('throws on an unknown metric string', () {
      expect(() => AchievementMetric.fromDb('bogus'), throwsArgumentError);
    });
  });
}
