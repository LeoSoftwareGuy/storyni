// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'film_build_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(FilmBuildController)
final filmBuildControllerProvider = FilmBuildControllerFamily._();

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
final class FilmBuildControllerProvider
    extends $NotifierProvider<FilmBuildController, FilmBuildState> {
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
  FilmBuildControllerProvider._({
    required FilmBuildControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'filmBuildControllerProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$filmBuildControllerHash();

  @override
  String toString() {
    return r'filmBuildControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  FilmBuildController create() => FilmBuildController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilmBuildState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilmBuildState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FilmBuildControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$filmBuildControllerHash() =>
    r'84f1c23b577131459c734ca34effc952c702845f';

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

final class FilmBuildControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          FilmBuildController,
          FilmBuildState,
          FilmBuildState,
          FilmBuildState,
          String
        > {
  FilmBuildControllerFamily._()
    : super(
        retry: null,
        name: r'filmBuildControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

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

  FilmBuildControllerProvider call(String tripId) =>
      FilmBuildControllerProvider._(argument: tripId, from: this);

  @override
  String toString() => r'filmBuildControllerProvider';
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

abstract class _$FilmBuildController extends $Notifier<FilmBuildState> {
  late final _$args = ref.$arg as String;
  String get tripId => _$args;

  FilmBuildState build(String tripId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FilmBuildState, FilmBuildState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FilmBuildState, FilmBuildState>,
              FilmBuildState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
