import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/widgets/sky_time_picker/hold_repeat.dart';

void main() {
  test('one step on press, repeats after 380 ms every 70 ms, ±5 after 15', () {
    fakeAsync((async) {
      final steps = <(int, bool)>[];
      final hold = HoldRepeat(
        direction: 1,
        onStep: (d, {required repeat}) => steps.add((d, repeat)),
      )..start();

      expect(steps, [(1, false)]);
      async.elapse(const Duration(milliseconds: 379));
      expect(steps.length, 1);

      async.elapse(const Duration(milliseconds: 1 + 70));
      expect(steps.length, 2); // first repeat
      async.elapse(const Duration(milliseconds: 70 * 14));
      expect(steps.length, 16); // 15 repeats, all single minutes
      expect(steps.skip(1).every((s) => s == (1, true)), isTrue);

      async.elapse(const Duration(milliseconds: 70));
      expect(steps.last, (5, true)); // the 16th repeat jumps by 5
      hold.stop();
    });
  });

  test('releasing stops the repeats; − goes the other way', () {
    fakeAsync((async) {
      final steps = <int>[];
      final hold = HoldRepeat(
        direction: -1,
        onStep: (d, {required repeat}) => steps.add(d),
      )..start();
      async.elapse(const Duration(milliseconds: 520));
      hold.stop();
      final count = steps.length;
      async.elapse(const Duration(seconds: 2));

      expect(steps.length, count);
      expect(steps.every((d) => d == -1), isTrue);
      expect(hold.isHolding, isFalse);
    });
  });

  test('a quick tap is one step', () {
    fakeAsync((async) {
      final steps = <int>[];
      final hold = HoldRepeat(
        direction: 1,
        onStep: (d, {required repeat}) => steps.add(d),
      )..start();
      async.elapse(const Duration(milliseconds: 100));
      hold.stop();
      async.elapse(const Duration(seconds: 1));

      expect(steps, [1]);
    });
  });
}
