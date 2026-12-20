import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/subscription/domain/entities/film_purchase_result.dart';
import 'package:traviato/features/subscription/presentation/controllers/film_credit_watch.dart';

const _done = FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true);

void main() {
  // testWidgets drives timers with a fake clock.
  testWidgets('looks after 3, 5, 8 s, then every 15 s; credited once', (
    tester,
  ) async {
    final looks = <Duration>[];
    final credited = <FilmPurchaseDone>[];
    var elapsed = Duration.zero;
    final watch = FilmCreditWatch(
      check: () async {
        looks.add(elapsed);
        return looks.length == 5 ? _done : null;
      },
      onCredited: credited.add,
    )..start();
    for (var i = 0; i < 60; i++) {
      elapsed += const Duration(seconds: 1);
      await tester.pump(const Duration(seconds: 1));
    }
    expect(looks.map((d) => d.inSeconds), [3, 8, 16, 31, 46]);
    expect(credited, [_done]);
    expect(watch.isWatching, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a failed look is a miss; gives up after its limit', (
    tester,
  ) async {
    var looks = 0;
    final watch = FilmCreditWatch(
      check: () async {
        looks++;
        throw StateError('offline');
      },
      onCredited: (_) => fail('never credited'),
      giveUpAfter: const Duration(seconds: 20),
    )..start();
    await tester.pump(const Duration(seconds: 60));
    await tester.pump(const Duration(seconds: 60));
    // 3, 8, 16 s; the next (31 s) is past the limit.
    expect(looks, 3);
    expect(watch.isWatching, isFalse);
  });

  testWidgets('stop cancels the next look', (tester) async {
    var looks = 0;
    FilmCreditWatch(
        check: () async {
          looks++;
          return null;
        },
        onCredited: (_) {},
      )
      ..start()
      ..stop();
    await tester.pump(const Duration(seconds: 30));
    expect(looks, 0);
  });
}
