import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/trip/presentation/controllers/create_memory_controller.dart';
import 'package:traviato/features/trip/presentation/controllers/create_memory_state.dart';

void main() {
  late ProviderContainer container;
  late CreateMemoryController controller;
  CreateMemoryState read() => container.read(createMemoryControllerProvider);

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    controller = container.read(createMemoryControllerProvider.notifier);
  });

  test('optional steps advance with nothing filled in', () {
    expect(controller.advance(), AdvanceOutcome.advanced);
    expect(read().step, CreateStep.name);
  });

  test('an empty name blocks, flags the error and counts a shake', () {
    controller.advance();

    expect(controller.advance(), AdvanceOutcome.blocked);
    expect(read().step, CreateStep.name);
    expect(read().nameError, isTrue);
    expect(read().shakes, 1);

    controller.setName('Dolomites');
    expect(read().nameError, isFalse);
    expect(controller.advance(), AdvanceOutcome.advanced);
  });

  group('dates', () {
    setUp(() {
      controller
        ..advance()
        ..setName('Trip')
        ..advance()
        ..advance();
    });

    test('none picked is "missing"', () {
      expect(read().step, CreateStep.dates);
      expect(controller.advance(), AdvanceOutcome.blocked);
      expect(read().datesProblem, DatesProblem.missing);
    });

    test('a lone start is "only start"', () {
      controller.setDates(DateTime.utc(2026, 4, 1), null);
      expect(controller.advance(), AdvanceOutcome.blocked);
      expect(read().datesProblem, DatesProblem.onlyStart);
    });

    test('picking a range clears the problem and advances', () {
      controller.advance();
      controller.setDates(DateTime.utc(2026, 4, 1), DateTime.utc(2026, 5, 3));
      expect(read().datesProblem, isNull);
      expect(controller.advance(), AdvanceOutcome.advanced);
      expect(read().step, CreateStep.vibes);
    });
  });

  test('the last step is ready, not advanced', () {
    controller
      ..advance()
      ..setName('Trip')
      ..advance()
      ..advance()
      ..setDates(DateTime.utc(2026, 4, 1), DateTime.utc(2026, 4, 2))
      ..advance();

    expect(controller.advance(), AdvanceOutcome.ready);
  });

  test('back goes one step and is a no-op on the first', () {
    controller.back();
    expect(read().step, CreateStep.cover);

    controller.advance();
    controller.back();
    expect(read().step, CreateStep.cover);
    expect(read().movedForward, isFalse);
  });

  test('at most three vibes', () {
    for (final vibe in ['Romantic', 'Adventure', 'Chill', 'Foodie']) {
      controller.toggleVibe(vibe);
    }
    expect(read().vibes, {'Romantic', 'Adventure', 'Chill'});

    controller.toggleVibe('Chill');
    controller.toggleVibe('Foodie');
    expect(read().vibes, {'Romantic', 'Adventure', 'Foodie'});
  });

  test('Skip shows only on an empty optional step', () {
    expect(read().isSkip, isTrue);
    controller.selectCover('hero');
    expect(read().isSkip, isFalse);
    controller
      ..advance()
      ..setName('Trip');
    expect(read().isSkip, isFalse);
    controller.advance();
    expect(read().isSkip, isTrue);
    controller.setDestination('Tallinn');
    expect(read().isSkip, isFalse);
  });
}
