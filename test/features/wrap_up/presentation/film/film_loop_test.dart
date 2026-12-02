import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_loop.dart';

void main() {
  late AnimationController controller;
  late int loops;
  late FilmLoopWatcher watcher;

  setUp(() {
    controller = AnimationController(vsync: const TestVSync());
    loops = 0;
    watcher = FilmLoopWatcher(controller, () => loops++);
  });

  tearDown(() {
    watcher.dispose();
    controller.dispose();
  });

  test('a wrap from the end back to the start is a finished pass', () {
    controller
      ..value = .5
      ..value = .97
      ..value = .02;
    expect(loops, 1);
    controller
      ..value = .9
      ..value = .1;
    expect(loops, 2);
  });

  test('a restart from the middle is not a finished pass', () {
    controller
      ..value = .5
      ..value = 0;
    expect(loops, 0);
  });

  test('stops listening once disposed', () {
    watcher.dispose();
    controller
      ..value = .95
      ..value = .05;
    expect(loops, 0);
    // tearDown disposes again: removing a gone listener is harmless.
  });
}
