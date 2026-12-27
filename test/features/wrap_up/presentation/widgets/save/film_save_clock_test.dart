import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/widgets/save/film_save_clock.dart';

void main() {
  testWidgets('30 ticks a second while saving, every frame otherwise (#633)', (
    tester,
  ) async {
    final ticks = <double>[];
    final clock = FilmSaveClock(tester, ticks.add)..start();

    // Full rate: a tick per frame pumped.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(ticks.length, greaterThanOrEqualTo(9));
    final before = clock.seconds;

    // Saving: 30 a second, whatever the frame rate.
    clock.slow = true;
    ticks.clear();
    for (var i = 0; i < 125; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(ticks.length, 30);
    expect(clock.seconds, closeTo(before + 1, 1e-9));

    // Back to full rate, the time carries on from there.
    clock.slow = false;
    ticks.clear();
    await tester.pump(const Duration(milliseconds: 8));
    await tester.pump(const Duration(milliseconds: 8));
    expect(ticks, isNotEmpty);
    expect(ticks.first, greaterThanOrEqualTo(before + 1));
    expect(ticks.last, lessThan(before + 1.05));
    clock.dispose();
  });
}
