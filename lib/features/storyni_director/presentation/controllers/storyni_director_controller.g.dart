// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'storyni_director_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The signed-in account's Storyni Director answer (#672); null when they
/// were never asked. The server enforces it (`generate_wrap_up`); the app
/// reads it to know when to show the Turn on sheet.

@ProviderFor(StoryniDirectorController)
final storyniDirectorControllerProvider = StoryniDirectorControllerProvider._();

/// The signed-in account's Storyni Director answer (#672); null when they
/// were never asked. The server enforces it (`generate_wrap_up`); the app
/// reads it to know when to show the Turn on sheet.
final class StoryniDirectorControllerProvider
    extends
        $AsyncNotifierProvider<
          StoryniDirectorController,
          StoryniDirectorAnswer?
        > {
  /// The signed-in account's Storyni Director answer (#672); null when they
  /// were never asked. The server enforces it (`generate_wrap_up`); the app
  /// reads it to know when to show the Turn on sheet.
  StoryniDirectorControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storyniDirectorControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storyniDirectorControllerHash();

  @$internal
  @override
  StoryniDirectorController create() => StoryniDirectorController();
}

String _$storyniDirectorControllerHash() =>
    r'40d1148fbe96f551060fd6f3488aea2364198374';

/// The signed-in account's Storyni Director answer (#672); null when they
/// were never asked. The server enforces it (`generate_wrap_up`); the app
/// reads it to know when to show the Turn on sheet.

abstract class _$StoryniDirectorController
    extends $AsyncNotifier<StoryniDirectorAnswer?> {
  FutureOr<StoryniDirectorAnswer?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<StoryniDirectorAnswer?>, StoryniDirectorAnswer?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<StoryniDirectorAnswer?>,
                StoryniDirectorAnswer?
              >,
              AsyncValue<StoryniDirectorAnswer?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
