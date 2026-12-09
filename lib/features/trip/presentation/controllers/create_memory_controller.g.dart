// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_memory_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The create-memory journey's draft and step (spec § 1, § 8). Name and
/// dates are required; everything else may be skipped. A step's field
/// widgets are unmounted when it changes, so the draft lives here.

@ProviderFor(CreateMemoryController)
final createMemoryControllerProvider = CreateMemoryControllerProvider._();

/// The create-memory journey's draft and step (spec § 1, § 8). Name and
/// dates are required; everything else may be skipped. A step's field
/// widgets are unmounted when it changes, so the draft lives here.
final class CreateMemoryControllerProvider
    extends $NotifierProvider<CreateMemoryController, CreateMemoryState> {
  /// The create-memory journey's draft and step (spec § 1, § 8). Name and
  /// dates are required; everything else may be skipped. A step's field
  /// widgets are unmounted when it changes, so the draft lives here.
  CreateMemoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'createMemoryControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$createMemoryControllerHash();

  @$internal
  @override
  CreateMemoryController create() => CreateMemoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CreateMemoryState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CreateMemoryState>(value),
    );
  }
}

String _$createMemoryControllerHash() =>
    r'9d7b8cc8ab2dddf8940f90b768415cc84a6f3fa5';

/// The create-memory journey's draft and step (spec § 1, § 8). Name and
/// dates are required; everything else may be skipped. A step's field
/// widgets are unmounted when it changes, so the draft lives here.

abstract class _$CreateMemoryController extends $Notifier<CreateMemoryState> {
  CreateMemoryState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CreateMemoryState, CreateMemoryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CreateMemoryState, CreateMemoryState>,
              CreateMemoryState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
