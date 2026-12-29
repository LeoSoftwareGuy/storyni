// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_consent_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The one switch for analytics and crash reports (#670): asked once per
/// account on each phone, right after the Storyni Director's screen, and
/// changed in Profile. Nothing is sent unless it says [AnalyticsConsent.allowed].

@ProviderFor(AnalyticsConsentController)
final analyticsConsentControllerProvider =
    AnalyticsConsentControllerProvider._();

/// The one switch for analytics and crash reports (#670): asked once per
/// account on each phone, right after the Storyni Director's screen, and
/// changed in Profile. Nothing is sent unless it says [AnalyticsConsent.allowed].
final class AnalyticsConsentControllerProvider
    extends $NotifierProvider<AnalyticsConsentController, AnalyticsConsent> {
  /// The one switch for analytics and crash reports (#670): asked once per
  /// account on each phone, right after the Storyni Director's screen, and
  /// changed in Profile. Nothing is sent unless it says [AnalyticsConsent.allowed].
  AnalyticsConsentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsConsentControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsConsentControllerHash();

  @$internal
  @override
  AnalyticsConsentController create() => AnalyticsConsentController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsConsent value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsConsent>(value),
    );
  }
}

String _$analyticsConsentControllerHash() =>
    r'40a0af8df6bfe90754c4edc46e51e2eeb6fe1476';

/// The one switch for analytics and crash reports (#670): asked once per
/// account on each phone, right after the Storyni Director's screen, and
/// changed in Profile. Nothing is sent unless it says [AnalyticsConsent.allowed].

abstract class _$AnalyticsConsentController
    extends $Notifier<AnalyticsConsent> {
  AnalyticsConsent build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AnalyticsConsent, AnalyticsConsent>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AnalyticsConsent, AnalyticsConsent>,
              AnalyticsConsent,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
