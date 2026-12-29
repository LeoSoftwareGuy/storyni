import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/events/global_event.dart';
import '../../../../core/events/global_event_bus.dart';
import '../../../storyni_director/presentation/controllers/storyni_director_controller.dart';
import '../../domain/entities/wrap_up_entity.dart';
import '../providers/wrap_up_providers.dart';

part 'film_build_controller.g.dart';

/// Where a memory's film build is (#618).
enum FilmBuildPhase {
  /// Nothing under way: the next open builds the film.
  idle,

  /// `generate_wrap_up` is running (a first build or a refresh).
  building,

  /// Built while no player was open: the next open plays it at once.
  ready,
}

class FilmBuildState extends Equatable {
  const FilmBuildState.idle() : phase = FilmBuildPhase.idle, startedAt = null;

  const FilmBuildState.building(DateTime this.startedAt)
    : phase = FilmBuildPhase.building;

  const FilmBuildState.ready() : phase = FilmBuildPhase.ready, startedAt = null;

  final FilmBuildPhase phase;

  /// When the build under way started: the building screen, reopened,
  /// picks up at this moment (BALLOON-LOADING.md §2.7).
  final DateTime? startedAt;

  bool get isBuilding => phase == FilmBuildPhase.building;

  @override
  List<Object?> get props => [phase, startedAt];
}

/// One film build per memory that outlives the screen (#618): closing the
/// building screen doesn't cancel it. The player's controller waits on it
/// and then [consume]s the film; a build that finishes with no player open
/// stays [FilmBuildPhase.ready] for the next open, which plays it with no
/// building screen. A failed build goes back to idle (the Film button reads
/// "Film" again) and the next open starts over (Leo, #618).
///
/// Never two requests at once: opening the player again while a build is
/// under way waits on the same one.
///
/// A ready film is dropped (the next open builds again, as every open did
/// before) once it's [readyFor] old, or when the memory or its photos
/// change, so it never plays an out-of-date draft.
@Riverpod(keepAlive: true)
class FilmBuildController extends _$FilmBuildController {
  Future<Either<Failure, WrapUpEntity>>? _inFlight;
  WrapUpEntity? _ready;
  DateTime? _readyAt;

  /// How long a film built in the background waits for its open.
  static const readyFor = Duration(minutes: 15);

  /// Tests replace the clock.
  static DateTime Function() now = DateTime.now;

  @override
  FilmBuildState build(String tripId) {
    final sub = ref.watch(globalEventBusProvider).stream.listen((event) {
      final changed = switch (event) {
        FilmPhotosChangedDispatched(:final tripId) => tripId == this.tripId,
        TripUpdatedDispatched(:final trip) => trip.id == this.tripId,
        TripDeletedDispatched(:final tripId) => tripId == this.tripId,
        _ => false,
      };
      if (changed) consume();
    });
    ref.onDispose(sub.cancel);
    return const FilmBuildState.idle();
  }

  /// A film built in the background and still fresh: the next open plays
  /// it with no building screen.
  bool get hasReadyFilm {
    final at = _readyAt;
    return _ready != null && at != null && now().difference(at) < readyFor;
  }

  /// The film for the player: a ready one at once, else the build under
  /// way, else a new build in [language]. It isn't taken until [consume]:
  /// a player closed while waiting leaves it ready for the next open.
  Future<Either<Failure, WrapUpEntity>> wait({required String language}) {
    final ready = _ready;
    if (ready != null && hasReadyFilm) return Future.value(Right(ready));
    consume();
    return _inFlight ??= _run(language);
  }

  Future<Either<Failure, WrapUpEntity>> _run(String language) async {
    final startedAt = now();
    // The player's controller starts it from its own build, which may not
    // change another provider's state: a microtask later.
    await Future<void>.microtask(() {});
    if (ref.mounted) state = FilmBuildState.building(startedAt);
    final result = await _build(language);
    _inFlight = null;
    if (!ref.mounted) return result;
    result.fold((_) => state = const FilmBuildState.idle(), (wrapUp) {
      _ready = wrapUp;
      _readyAt = now();
      state = const FilmBuildState.ready();
    });
    return result;
  }

  /// The server decides whether the AI may run (#672), so it must have the
  /// newest Storyni Director answer first: a "Turn off" given offline is
  /// sent before any film is asked for.
  Future<Either<Failure, WrapUpEntity>> _build(String language) async {
    final synced = await ref
        .read(storyniDirectorControllerProvider.notifier)
        .sync();
    return synced.fold(
      (failure) async => Left(failure),
      (_) => ref
          .read(wrapUpRepositoryProvider)
          .getOrGenerate(tripId, language: language),
    );
  }

  /// The player has the film: the next open builds again (a draft
  /// rebuilds on every open, #596).
  void consume() {
    if (_ready == null) return;
    _ready = null;
    _readyAt = null;
    state = const FilmBuildState.idle();
  }
}
