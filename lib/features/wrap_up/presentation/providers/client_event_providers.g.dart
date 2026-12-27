// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'client_event_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(clientEventRemoteDataSource)
final clientEventRemoteDataSourceProvider =
    ClientEventRemoteDataSourceProvider._();

final class ClientEventRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          ClientEventRemoteDataSource,
          ClientEventRemoteDataSource,
          ClientEventRemoteDataSource
        >
    with $Provider<ClientEventRemoteDataSource> {
  ClientEventRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clientEventRemoteDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clientEventRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<ClientEventRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ClientEventRemoteDataSource create(Ref ref) {
    return clientEventRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ClientEventRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ClientEventRemoteDataSource>(value),
    );
  }
}

String _$clientEventRemoteDataSourceHash() =>
    r'37b47f8e0d859a8e6296e0e6ba200f733cb69770';

@ProviderFor(clientEventRepository)
final clientEventRepositoryProvider = ClientEventRepositoryProvider._();

final class ClientEventRepositoryProvider
    extends
        $FunctionalProvider<
          ClientEventRepository,
          ClientEventRepository,
          ClientEventRepository
        >
    with $Provider<ClientEventRepository> {
  ClientEventRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'clientEventRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$clientEventRepositoryHash();

  @$internal
  @override
  $ProviderElement<ClientEventRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ClientEventRepository create(Ref ref) {
    return clientEventRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ClientEventRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ClientEventRepository>(value),
    );
  }
}

String _$clientEventRepositoryHash() =>
    r'e42c7fd67b2692ead46f50e8ae89d35420967d00';

/// Logs a film's playback hand-over (#632).

@ProviderFor(filmFallbackLog)
final filmFallbackLogProvider = FilmFallbackLogProvider._();

/// Logs a film's playback hand-over (#632).

final class FilmFallbackLogProvider
    extends
        $FunctionalProvider<FilmFallbackLog, FilmFallbackLog, FilmFallbackLog>
    with $Provider<FilmFallbackLog> {
  /// Logs a film's playback hand-over (#632).
  FilmFallbackLogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmFallbackLogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmFallbackLogHash();

  @$internal
  @override
  $ProviderElement<FilmFallbackLog> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FilmFallbackLog create(Ref ref) {
    return filmFallbackLog(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilmFallbackLog value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilmFallbackLog>(value),
    );
  }
}

String _$filmFallbackLogHash() => r'de2fd38d10f0733e535546b586ec640a1b6730e5';
