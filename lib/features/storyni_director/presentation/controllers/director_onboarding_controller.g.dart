// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'director_onboarding_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Asks each account once (#672, STORYNI-DIRECTOR.md §1). The server's
/// answer says whether it was asked; the phone remembers that, so later
/// starts don't wait. When it can't be read (offline) the app goes on, and
/// the next start checks again.

@ProviderFor(DirectorOnboardingController)
final directorOnboardingControllerProvider =
    DirectorOnboardingControllerProvider._();

/// Asks each account once (#672, STORYNI-DIRECTOR.md §1). The server's
/// answer says whether it was asked; the phone remembers that, so later
/// starts don't wait. When it can't be read (offline) the app goes on, and
/// the next start checks again.
final class DirectorOnboardingControllerProvider
    extends
        $NotifierProvider<DirectorOnboardingController, DirectorOnboarding> {
  /// Asks each account once (#672, STORYNI-DIRECTOR.md §1). The server's
  /// answer says whether it was asked; the phone remembers that, so later
  /// starts don't wait. When it can't be read (offline) the app goes on, and
  /// the next start checks again.
  DirectorOnboardingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'directorOnboardingControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$directorOnboardingControllerHash();

  @$internal
  @override
  DirectorOnboardingController create() => DirectorOnboardingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DirectorOnboarding value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DirectorOnboarding>(value),
    );
  }
}

String _$directorOnboardingControllerHash() =>
    r'c82fea2116e390bbf4ce90b260c11d04ed20a6a8';

/// Asks each account once (#672, STORYNI-DIRECTOR.md §1). The server's
/// answer says whether it was asked; the phone remembers that, so later
/// starts don't wait. When it can't be read (offline) the app goes on, and
/// the next start checks again.

abstract class _$DirectorOnboardingController
    extends $Notifier<DirectorOnboarding> {
  DirectorOnboarding build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DirectorOnboarding, DirectorOnboarding>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DirectorOnboarding, DirectorOnboarding>,
              DirectorOnboarding,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
