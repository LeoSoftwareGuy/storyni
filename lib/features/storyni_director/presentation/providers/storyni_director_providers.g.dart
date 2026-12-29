// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'storyni_director_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Kept alive: it holds an unsent answer in memory too.

@ProviderFor(storyniDirectorRepository)
final storyniDirectorRepositoryProvider = StoryniDirectorRepositoryProvider._();

/// Kept alive: it holds an unsent answer in memory too.

final class StoryniDirectorRepositoryProvider
    extends
        $FunctionalProvider<
          StoryniDirectorRepository,
          StoryniDirectorRepository,
          StoryniDirectorRepository
        >
    with $Provider<StoryniDirectorRepository> {
  /// Kept alive: it holds an unsent answer in memory too.
  StoryniDirectorRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storyniDirectorRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storyniDirectorRepositoryHash();

  @$internal
  @override
  $ProviderElement<StoryniDirectorRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StoryniDirectorRepository create(Ref ref) {
    return storyniDirectorRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoryniDirectorRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoryniDirectorRepository>(value),
    );
  }
}

String _$storyniDirectorRepositoryHash() =>
    r'09478bedaa79f8db4429e7febeff67e960d0fa81';
