// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(countryBackfillRemoteDataSource)
final countryBackfillRemoteDataSourceProvider =
    CountryBackfillRemoteDataSourceProvider._();

final class CountryBackfillRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          CountryBackfillRemoteDataSource,
          CountryBackfillRemoteDataSource,
          CountryBackfillRemoteDataSource
        >
    with $Provider<CountryBackfillRemoteDataSource> {
  CountryBackfillRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'countryBackfillRemoteDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$countryBackfillRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<CountryBackfillRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CountryBackfillRemoteDataSource create(Ref ref) {
    return countryBackfillRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CountryBackfillRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CountryBackfillRemoteDataSource>(
        value,
      ),
    );
  }
}

String _$countryBackfillRemoteDataSourceHash() =>
    r'ff8b12db5bbdfc684961df715552b272d91e95d8';

@ProviderFor(countryBackfillRepository)
final countryBackfillRepositoryProvider = CountryBackfillRepositoryProvider._();

final class CountryBackfillRepositoryProvider
    extends
        $FunctionalProvider<
          CountryBackfillRepository,
          CountryBackfillRepository,
          CountryBackfillRepository
        >
    with $Provider<CountryBackfillRepository> {
  CountryBackfillRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'countryBackfillRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$countryBackfillRepositoryHash();

  @$internal
  @override
  $ProviderElement<CountryBackfillRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CountryBackfillRepository create(Ref ref) {
    return countryBackfillRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CountryBackfillRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CountryBackfillRepository>(value),
    );
  }
}

String _$countryBackfillRepositoryHash() =>
    r'00392fc2f517bacdb5ecc4a51c22d76b2461f8e0';

@ProviderFor(countryBackfillPrefs)
final countryBackfillPrefsProvider = CountryBackfillPrefsProvider._();

final class CountryBackfillPrefsProvider
    extends
        $FunctionalProvider<
          CountryBackfillPrefs,
          CountryBackfillPrefs,
          CountryBackfillPrefs
        >
    with $Provider<CountryBackfillPrefs> {
  CountryBackfillPrefsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'countryBackfillPrefsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$countryBackfillPrefsHash();

  @$internal
  @override
  $ProviderElement<CountryBackfillPrefs> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CountryBackfillPrefs create(Ref ref) {
    return countryBackfillPrefs(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CountryBackfillPrefs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CountryBackfillPrefs>(value),
    );
  }
}

String _$countryBackfillPrefsHash() =>
    r'25be5620c8df456011481d217d7c136b0bfae47c';
