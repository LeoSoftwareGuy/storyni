import 'dart:async';
import 'dart:developer' as developer;

import '../../domain/entities/film_fallback_event.dart';
import '../../domain/repositories/client_event_repository.dart';
import 'export/film_video_encoder.dart';

/// Logs a film that crashed while playing and handed over to the next one
/// (#632): to the app's log, and as a row in `client_events` with the
/// memory, both films, the error, the top of the stack, the app version
/// and the phone's model. Never throws, never blocks the hand-over: a log
/// that can't be written (offline, signed out) is only noted in the log.
class FilmFallbackLog {
  FilmFallbackLog({
    required ClientEventRepository repository,
    Future<FilmDeviceState> Function()? deviceState,
  }) : _repository = repository,
       _deviceState = deviceState ?? const FilmVideoEncoder().deviceState;

  final ClientEventRepository _repository;
  final Future<FilmDeviceState> Function() _deviceState;

  Future<void> report({
    required String tripId,
    required String fromTemplate,
    required String toTemplate,
    required Object error,
    required StackTrace stack,
  }) async {
    developer.log(
      '$fromTemplate failed, handed over to $toTemplate (memory $tripId)',
      name: 'FilmFallback',
      error: error,
      stackTrace: stack,
    );
    try {
      FilmDeviceState? device;
      try {
        device = await _deviceState().timeout(const Duration(seconds: 2));
      } catch (_) {
        // Not iOS, or the channel isn't there: log without it.
      }
      final result = await _repository.logFilmFallback(
        FilmFallbackEvent(
          tripId: tripId,
          fromTemplate: fromTemplate,
          toTemplate: toTemplate,
          error: FilmFallbackEvent.shortError(error),
          stack: FilmFallbackEvent.shortStack(stack),
          appVersion: device?.appVersion,
          deviceModel: device?.model,
        ),
      );
      result.match(
        (failure) => developer.log(
          'not logged: ${failure.message}',
          name: 'FilmFallback',
        ),
        (_) {},
      );
    } catch (e) {
      developer.log('not logged: $e', name: 'FilmFallback');
    }
  }
}
