// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether `Purchases.configure` ran this session. `main.dart` overrides this
/// with the real result; the default is the safe answer — never call into an
/// unconfigured RevenueCat SDK (#156).

@ProviderFor(revenueCatConfigured)
final revenueCatConfiguredProvider = RevenueCatConfiguredProvider._();

/// Whether `Purchases.configure` ran this session. `main.dart` overrides this
/// with the real result; the default is the safe answer — never call into an
/// unconfigured RevenueCat SDK (#156).

final class RevenueCatConfiguredProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether `Purchases.configure` ran this session. `main.dart` overrides this
  /// with the real result; the default is the safe answer — never call into an
  /// unconfigured RevenueCat SDK (#156).
  RevenueCatConfiguredProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'revenueCatConfiguredProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$revenueCatConfiguredHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return revenueCatConfigured(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$revenueCatConfiguredHash() =>
    r'47a932af743a25394be19f04dbaf16e2e3a10c5a';

@ProviderFor(purchasesRemoteDataSource)
final purchasesRemoteDataSourceProvider = PurchasesRemoteDataSourceProvider._();

final class PurchasesRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          PurchasesRemoteDataSource,
          PurchasesRemoteDataSource,
          PurchasesRemoteDataSource
        >
    with $Provider<PurchasesRemoteDataSource> {
  PurchasesRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'purchasesRemoteDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$purchasesRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<PurchasesRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PurchasesRemoteDataSource create(Ref ref) {
    return purchasesRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PurchasesRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PurchasesRemoteDataSource>(value),
    );
  }
}

String _$purchasesRemoteDataSourceHash() =>
    r'62ea8e371d9c66e2254c7a5b2ab85c294e055594';

@ProviderFor(entitlementsRemoteDataSource)
final entitlementsRemoteDataSourceProvider =
    EntitlementsRemoteDataSourceProvider._();

final class EntitlementsRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          EntitlementsRemoteDataSource,
          EntitlementsRemoteDataSource,
          EntitlementsRemoteDataSource
        >
    with $Provider<EntitlementsRemoteDataSource> {
  EntitlementsRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entitlementsRemoteDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entitlementsRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<EntitlementsRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  EntitlementsRemoteDataSource create(Ref ref) {
    return entitlementsRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EntitlementsRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EntitlementsRemoteDataSource>(value),
    );
  }
}

String _$entitlementsRemoteDataSourceHash() =>
    r'e5233d1a1016aa285524d5757480bf8b2fafd5db';

@ProviderFor(subscriptionRepository)
final subscriptionRepositoryProvider = SubscriptionRepositoryProvider._();

final class SubscriptionRepositoryProvider
    extends
        $FunctionalProvider<
          SubscriptionRepository,
          SubscriptionRepository,
          SubscriptionRepository
        >
    with $Provider<SubscriptionRepository> {
  SubscriptionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionRepositoryHash();

  @$internal
  @override
  $ProviderElement<SubscriptionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionRepository create(Ref ref) {
    return subscriptionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionRepository>(value),
    );
  }
}

String _$subscriptionRepositoryHash() =>
    r'05f0287cea14118363b25ef034a508191d750511';

@ProviderFor(filmAccessRemoteDataSource)
final filmAccessRemoteDataSourceProvider =
    FilmAccessRemoteDataSourceProvider._();

final class FilmAccessRemoteDataSourceProvider
    extends
        $FunctionalProvider<
          FilmAccessRemoteDataSource,
          FilmAccessRemoteDataSource,
          FilmAccessRemoteDataSource
        >
    with $Provider<FilmAccessRemoteDataSource> {
  FilmAccessRemoteDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmAccessRemoteDataSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmAccessRemoteDataSourceHash();

  @$internal
  @override
  $ProviderElement<FilmAccessRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FilmAccessRemoteDataSource create(Ref ref) {
    return filmAccessRemoteDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilmAccessRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilmAccessRemoteDataSource>(value),
    );
  }
}

String _$filmAccessRemoteDataSourceHash() =>
    r'5804e8f5d18703a72fa833a9965900d26cc64534';

@ProviderFor(filmAccessRepository)
final filmAccessRepositoryProvider = FilmAccessRepositoryProvider._();

final class FilmAccessRepositoryProvider
    extends
        $FunctionalProvider<
          FilmAccessRepository,
          FilmAccessRepository,
          FilmAccessRepository
        >
    with $Provider<FilmAccessRepository> {
  FilmAccessRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmAccessRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmAccessRepositoryHash();

  @$internal
  @override
  $ProviderElement<FilmAccessRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FilmAccessRepository create(Ref ref) {
    return filmAccessRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilmAccessRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilmAccessRepository>(value),
    );
  }
}

String _$filmAccessRepositoryHash() =>
    r'd30fc2ae220f3e6d647ff31217adb6e52c8cc898';

@ProviderFor(filmPurchaseRepository)
final filmPurchaseRepositoryProvider = FilmPurchaseRepositoryProvider._();

final class FilmPurchaseRepositoryProvider
    extends
        $FunctionalProvider<
          FilmPurchaseRepository,
          FilmPurchaseRepository,
          FilmPurchaseRepository
        >
    with $Provider<FilmPurchaseRepository> {
  FilmPurchaseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmPurchaseRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmPurchaseRepositoryHash();

  @$internal
  @override
  $ProviderElement<FilmPurchaseRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FilmPurchaseRepository create(Ref ref) {
    return filmPurchaseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilmPurchaseRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilmPurchaseRepository>(value),
    );
  }
}

String _$filmPurchaseRepositoryHash() =>
    r'2100cc22c3adb52012010a64adfb2e1431d56de6';

/// The options sheet's Terms and Privacy links, from `.env` (#600).

@ProviderFor(filmPassLinks)
final filmPassLinksProvider = FilmPassLinksProvider._();

/// The options sheet's Terms and Privacy links, from `.env` (#600).

final class FilmPassLinksProvider
    extends $FunctionalProvider<FilmPassLinks, FilmPassLinks, FilmPassLinks>
    with $Provider<FilmPassLinks> {
  /// The options sheet's Terms and Privacy links, from `.env` (#600).
  FilmPassLinksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmPassLinksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmPassLinksHash();

  @$internal
  @override
  $ProviderElement<FilmPassLinks> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FilmPassLinks create(Ref ref) {
    return filmPassLinks(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilmPassLinks value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilmPassLinks>(value),
    );
  }
}

String _$filmPassLinksHash() => r'ab38ee06753c19d7c0e1bbcbcce3bda7247e6cda';

/// The account's Film passes, Pro and first free film (`film_plan()`,
/// #600): the Profile plan card and the Film button read it. Invalidate it
/// after a purchase, a pass spent or a film started.

@ProviderFor(filmPlan)
final filmPlanProvider = FilmPlanProvider._();

/// The account's Film passes, Pro and first free film (`film_plan()`,
/// #600): the Profile plan card and the Film button read it. Invalidate it
/// after a purchase, a pass spent or a film started.

final class FilmPlanProvider
    extends
        $FunctionalProvider<
          AsyncValue<FilmPlanEntity>,
          FilmPlanEntity,
          FutureOr<FilmPlanEntity>
        >
    with $FutureModifier<FilmPlanEntity>, $FutureProvider<FilmPlanEntity> {
  /// The account's Film passes, Pro and first free film (`film_plan()`,
  /// #600): the Profile plan card and the Film button read it. Invalidate it
  /// after a purchase, a pass spent or a film started.
  FilmPlanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmPlanProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmPlanHash();

  @$internal
  @override
  $FutureProviderElement<FilmPlanEntity> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FilmPlanEntity> create(Ref ref) {
    return filmPlan(ref);
  }
}

String _$filmPlanHash() => r'b1a3fdd6d2d24c980a7d9b6441af3403d6237bbb';

/// Whether [tripId]'s film plays as a preview (#600, FILM_PASSES.md §8):
/// the server says preview **and** the first free film is used. Before that
/// the next film played is the free one, so its button still reads "Film".
/// A failed read says no: the label is a hint, the server decides on play.

@ProviderFor(filmIsPreview)
final filmIsPreviewProvider = FilmIsPreviewFamily._();

/// Whether [tripId]'s film plays as a preview (#600, FILM_PASSES.md §8):
/// the server says preview **and** the first free film is used. Before that
/// the next film played is the free one, so its button still reads "Film".
/// A failed read says no: the label is a hint, the server decides on play.

final class FilmIsPreviewProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether [tripId]'s film plays as a preview (#600, FILM_PASSES.md §8):
  /// the server says preview **and** the first free film is used. Before that
  /// the next film played is the free one, so its button still reads "Film".
  /// A failed read says no: the label is a hint, the server decides on play.
  FilmIsPreviewProvider._({
    required FilmIsPreviewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'filmIsPreviewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$filmIsPreviewHash();

  @override
  String toString() {
    return r'filmIsPreviewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as String;
    return filmIsPreview(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FilmIsPreviewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$filmIsPreviewHash() => r'57a0e3ff6c029fa37b3222f9953b0e0bbd943ed2';

/// Whether [tripId]'s film plays as a preview (#600, FILM_PASSES.md §8):
/// the server says preview **and** the first free film is used. Before that
/// the next film played is the free one, so its button still reads "Film".
/// A failed read says no: the label is a hint, the server decides on play.

final class FilmIsPreviewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, String> {
  FilmIsPreviewFamily._()
    : super(
        retry: null,
        name: r'filmIsPreviewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether [tripId]'s film plays as a preview (#600, FILM_PASSES.md §8):
  /// the server says preview **and** the first free film is used. Before that
  /// the next film played is the free one, so its button still reads "Film".
  /// A failed read says no: the label is a hint, the server decides on play.

  FilmIsPreviewProvider call(String tripId) =>
      FilmIsPreviewProvider._(argument: tripId, from: this);

  @override
  String toString() => r'filmIsPreviewProvider';
}
