// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analytics_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Null when this build sends no analytics (#670): no `POSTHOG_API_KEY`, or
/// a debug, profile or PLAN_INSPECTOR build without `ANALYTICS_DEV`.

@ProviderFor(analyticsClient)
final analyticsClientProvider = AnalyticsClientProvider._();

/// Null when this build sends no analytics (#670): no `POSTHOG_API_KEY`, or
/// a debug, profile or PLAN_INSPECTOR build without `ANALYTICS_DEV`.

final class AnalyticsClientProvider
    extends
        $FunctionalProvider<
          AnalyticsClient?,
          AnalyticsClient?,
          AnalyticsClient?
        >
    with $Provider<AnalyticsClient?> {
  /// Null when this build sends no analytics (#670): no `POSTHOG_API_KEY`, or
  /// a debug, profile or PLAN_INSPECTOR build without `ANALYTICS_DEV`.
  AnalyticsClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsClientHash();

  @$internal
  @override
  $ProviderElement<AnalyticsClient?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AnalyticsClient? create(Ref ref) {
    return analyticsClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsClient? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsClient?>(value),
    );
  }
}

String _$analyticsClientHash() => r'b4bef0b232e6ff35659b7283fd0b4d3291f58fb0';

@ProviderFor(analyticsPrefs)
final analyticsPrefsProvider = AnalyticsPrefsProvider._();

final class AnalyticsPrefsProvider
    extends $FunctionalProvider<AnalyticsPrefs, AnalyticsPrefs, AnalyticsPrefs>
    with $Provider<AnalyticsPrefs> {
  AnalyticsPrefsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsPrefsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsPrefsHash();

  @$internal
  @override
  $ProviderElement<AnalyticsPrefs> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AnalyticsPrefs create(Ref ref) {
    return analyticsPrefs(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AnalyticsPrefs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AnalyticsPrefs>(value),
    );
  }
}

String _$analyticsPrefsHash() => r'60ff54184576a64ce0a1b40043348ffb80aa624c';
