import 'package:purchases_flutter/purchases_flutter.dart';

import '../../domain/entities/film_option_entity.dart';
import '../revenuecat_identifiers.dart';

/// Built from a RevenueCat [Package] of the `film_passes` offering (#600,
/// docs/film-passes-setup.md).
class FilmOptionModel extends FilmOptionEntity {
  const FilmOptionModel({
    required super.kind,
    required super.packageIdentifier,
    required super.priceString,
    super.price,
  });

  /// Null for a package this app doesn't sell.
  static FilmOptionModel? fromPackage(Package package) {
    final kind = kindOf(
      packageIdentifier: package.identifier,
      productIdentifier: package.storeProduct.identifier,
    );
    if (kind == null) return null;
    return FilmOptionModel(
      kind: kind,
      packageIdentifier: package.identifier,
      priceString: package.storeProduct.priceString,
      price: package.storeProduct.price,
    );
  }

  /// The option a package sells, by its package id, else its product id.
  static FilmOptionKind? kindOf({
    required String packageIdentifier,
    required String productIdentifier,
  }) => switch ((packageIdentifier, productIdentifier)) {
    (RevenueCatIdentifiers.filmPass1Package, _) ||
    (_, RevenueCatIdentifiers.filmPass1Product) => FilmOptionKind.filmPass,
    (RevenueCatIdentifiers.filmPass3Package, _) ||
    (_, RevenueCatIdentifiers.filmPass3Product) => FilmOptionKind.threePasses,
    (RevenueCatIdentifiers.proYearlyPackage, _) ||
    (_, RevenueCatIdentifiers.proYearlyProduct) => FilmOptionKind.pro,
    _ => null,
  };
}
