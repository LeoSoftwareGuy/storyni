// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'second_memory_note_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Device prefs for the second-memory card.

@ProviderFor(secondMemoryNotePrefs)
final secondMemoryNotePrefsProvider = SecondMemoryNotePrefsProvider._();

/// Device prefs for the second-memory card.

final class SecondMemoryNotePrefsProvider
    extends
        $FunctionalProvider<
          SecondMemoryNotePrefs,
          SecondMemoryNotePrefs,
          SecondMemoryNotePrefs
        >
    with $Provider<SecondMemoryNotePrefs> {
  /// Device prefs for the second-memory card.
  SecondMemoryNotePrefsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secondMemoryNotePrefsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secondMemoryNotePrefsHash();

  @$internal
  @override
  $ProviderElement<SecondMemoryNotePrefs> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SecondMemoryNotePrefs create(Ref ref) {
    return secondMemoryNotePrefs(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SecondMemoryNotePrefs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SecondMemoryNotePrefs>(value),
    );
  }
}

String _$secondMemoryNotePrefsHash() =>
    r'363bbf85b842b307c7dbd8da48372986d614fc5f';

/// Whether the journal shows the once-only card "Your journal is always
/// free. Next films unlock with a Film pass or Pro." (#600, §8): until it's
/// dismissed, on a journal opened once the user has 2+ memories, unless
/// they're Pro. Any failed read hides it.

@ProviderFor(SecondMemoryNoteController)
final secondMemoryNoteControllerProvider =
    SecondMemoryNoteControllerProvider._();

/// Whether the journal shows the once-only card "Your journal is always
/// free. Next films unlock with a Film pass or Pro." (#600, §8): until it's
/// dismissed, on a journal opened once the user has 2+ memories, unless
/// they're Pro. Any failed read hides it.
final class SecondMemoryNoteControllerProvider
    extends $AsyncNotifierProvider<SecondMemoryNoteController, bool> {
  /// Whether the journal shows the once-only card "Your journal is always
  /// free. Next films unlock with a Film pass or Pro." (#600, §8): until it's
  /// dismissed, on a journal opened once the user has 2+ memories, unless
  /// they're Pro. Any failed read hides it.
  SecondMemoryNoteControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secondMemoryNoteControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secondMemoryNoteControllerHash();

  @$internal
  @override
  SecondMemoryNoteController create() => SecondMemoryNoteController();
}

String _$secondMemoryNoteControllerHash() =>
    r'5dcdec8917c63b23dc8157b9991888277bdb5ff2';

/// Whether the journal shows the once-only card "Your journal is always
/// free. Next films unlock with a Film pass or Pro." (#600, §8): until it's
/// dismissed, on a journal opened once the user has 2+ memories, unless
/// they're Pro. Any failed read hides it.

abstract class _$SecondMemoryNoteController extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
