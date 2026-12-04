// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'country_backfill_lifecycle_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Runs the country backfill (#487) once per account after sign-in, and
/// again when the bundled place list's version changes. `keepAlive`,
/// instantiated by `TraviatoApp.build()` like the other lifecycle
/// controllers. A failure is logged and retried on the next sign-in or
/// launch — it never surfaces to the user.

@ProviderFor(CountryBackfillLifecycleController)
final countryBackfillLifecycleControllerProvider =
    CountryBackfillLifecycleControllerProvider._();

/// Runs the country backfill (#487) once per account after sign-in, and
/// again when the bundled place list's version changes. `keepAlive`,
/// instantiated by `TraviatoApp.build()` like the other lifecycle
/// controllers. A failure is logged and retried on the next sign-in or
/// launch — it never surfaces to the user.
final class CountryBackfillLifecycleControllerProvider
    extends $NotifierProvider<CountryBackfillLifecycleController, void> {
  /// Runs the country backfill (#487) once per account after sign-in, and
  /// again when the bundled place list's version changes. `keepAlive`,
  /// instantiated by `TraviatoApp.build()` like the other lifecycle
  /// controllers. A failure is logged and retried on the next sign-in or
  /// launch — it never surfaces to the user.
  CountryBackfillLifecycleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'countryBackfillLifecycleControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$countryBackfillLifecycleControllerHash();

  @$internal
  @override
  CountryBackfillLifecycleController create() =>
      CountryBackfillLifecycleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$countryBackfillLifecycleControllerHash() =>
    r'77f62c8857893d09eb56599d056e09740a44f552';

/// Runs the country backfill (#487) once per account after sign-in, and
/// again when the bundled place list's version changes. `keepAlive`,
/// instantiated by `TraviatoApp.build()` like the other lifecycle
/// controllers. A failure is logged and retried on the next sign-in or
/// launch — it never surfaces to the user.

abstract class _$CountryBackfillLifecycleController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
