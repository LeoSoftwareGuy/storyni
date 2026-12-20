import 'package:equatable/equatable.dart';

/// What the options sheet sells (#600, FILM_PASSES.md §5).
enum FilmOptionKind {
  /// One Film pass (consumable).
  filmPass,

  /// Three Film passes (consumable).
  threePasses,

  /// Pro, yearly (auto-renewing).
  pro;

  /// Passes a purchase of this option adds; 0 for Pro.
  int get passes => switch (this) {
    filmPass => 1,
    threePasses => 3,
    pro => 0,
  };
}

/// One option as the store sells it: its RevenueCat package and the
/// store's own localized price. Prices always come from StoreKit, never
/// written by hand.
class FilmOptionEntity extends Equatable {
  const FilmOptionEntity({
    required this.kind,
    required this.packageIdentifier,
    required this.priceString,
    this.price,
  });

  final FilmOptionKind kind;

  /// Opaque to the domain; handed back to buy it.
  final String packageIdentifier;

  /// e.g. "€4.99", formatted by the store.
  final String priceString;

  /// The price as a number, for the computed "Save" badge only; never
  /// formatted by the app. Null when the store didn't give one.
  final double? price;

  @override
  List<Object?> get props => [kind, packageIdentifier, priceString, price];
}

/// The "Save N%" badge on 3 Film passes (FILM_PASSES.md §1):
/// `round((3 × pass − three) / (3 × pass) × 100)`, from the store's prices.
/// Null (no badge) when it's 0 or less, or a price is missing.
int? threePassSaving(List<FilmOptionEntity> options) {
  double? priceOf(FilmOptionKind kind) =>
      options.where((o) => o.kind == kind).firstOrNull?.price;
  final one = priceOf(FilmOptionKind.filmPass);
  final three = priceOf(FilmOptionKind.threePasses);
  if (one == null || three == null || one <= 0) return null;
  final percent = ((3 * one - three) / (3 * one) * 100).round();
  return percent > 0 ? percent : null;
}
