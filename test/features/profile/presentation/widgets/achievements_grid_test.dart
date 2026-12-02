import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/profile/presentation/widgets/achievement_badge_card.dart';
import 'package:traviato/features/profile/presentation/widgets/achievements_grid.dart';

import '../../../../helpers/localized_app.dart';
import '../../fakes/fake_profile_repository.dart';

void main() {
  testWidgets(
    'a row is as tall as its taller card: a long title never overflows '
    '(#479)',
    (tester) async {
      setScreenSize(tester, width: 320, height: 2000);
      await tester.pumpWidget(
        localizedApp(
          locale: const Locale('en'),
          home: Scaffold(
            body: SingleChildScrollView(
              child: AchievementsGrid(
                achievements: [
                  // An unknown code shows its DB title.
                  buildAchievement(
                    id: 1,
                    code: 'x_long',
                    title: 'A very long achievement title that wraps a lot',
                  ),
                  buildAchievement(id: 2, code: 'x_short', title: 'Short'),
                  buildAchievement(id: 3, code: 'x_odd', title: 'Odd one'),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final cards = find.byType(AchievementBadgeCard);
      expect(cards, findsNWidgets(3));
      final long = tester.getSize(cards.at(0)).height;
      expect(tester.getSize(cards.at(1)).height, long);
      // The odd one out sits alone, sized to its own content.
      expect(tester.getSize(cards.at(2)).height, lessThan(long));
    },
  );
}
