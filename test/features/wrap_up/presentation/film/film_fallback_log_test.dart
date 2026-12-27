import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/wrap_up/domain/entities/film_fallback_event.dart';
import 'package:traviato/features/wrap_up/presentation/film/export/film_video_encoder.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_fallback_log.dart';

import '../../fakes/fake_client_event_repository.dart';

void main() {
  group('FilmFallbackLog (#632)', () {
    Future<void> report(FilmFallbackLog log, {StackTrace? stack}) => log.report(
      tripId: 't1',
      fromTemplate: 'sunkissed',
      toTemplate: 'sky_story',
      error: StateError('broken'),
      stack: stack ?? StackTrace.fromString('#0 a\n#1 b'),
    );

    test('logs the memory, both films, error, stack, version, model', () async {
      final events = FakeClientEventRepository();
      await report(
        FilmFallbackLog(
          repository: events,
          deviceState: () async => const FilmDeviceState(
            thermal: 0,
            lowPower: false,
            memoryMb: 0,
            model: 'iPhone15,4',
            appVersion: '1.2.0 (40)',
          ),
        ),
      );
      expect(events.fallbacks, [
        const FilmFallbackEvent(
          tripId: 't1',
          fromTemplate: 'sunkissed',
          toTemplate: 'sky_story',
          error: 'Bad state: broken',
          stack: '#0 a\n#1 b',
          appVersion: '1.2.0 (40)',
          deviceModel: 'iPhone15,4',
        ),
      ]);
    });

    test('logs without the device when it can\'t be read', () async {
      final events = FakeClientEventRepository();
      await report(
        FilmFallbackLog(
          repository: events,
          deviceState: () async =>
              throw MissingPluginException('not on this platform'),
        ),
      );
      expect(events.fallbacks.single.appVersion, isNull);
      expect(events.fallbacks.single.deviceModel, isNull);
    });

    test('a log that can\'t be written never throws', () async {
      final events = FakeClientEventRepository()
        ..result = const Left(NetworkFailure());
      await expectLater(
        report(
          FilmFallbackLog(
            repository: events,
            deviceState: () async => throw StateError('x'),
          ),
        ),
        completes,
      );
      expect(events.fallbacks, hasLength(1));
    });

    test('keeps the stack short', () {
      final long = StackTrace.fromString(
        List.generate(100, (i) => '#$i frame$i').join('\n'),
      );
      final short = FilmFallbackEvent.shortStack(long);
      expect(short.split('\n'), hasLength(FilmFallbackEvent.maxStackLines));
      expect(short, startsWith('#0 frame0'));
      expect(FilmFallbackEvent.shortError('x' * 5000), hasLength(1000));
    });
  });
}
