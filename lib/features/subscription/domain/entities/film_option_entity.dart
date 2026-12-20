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
  });

  final FilmOptionKind kind;

  /// Opaque to the domain; handed back to buy it.
  final String packageIdentifier;

  /// e.g. "€4.99", formatted by the store.
  final String priceString;

  @override
  List<Object?> get props => [kind, packageIdentifier, priceString];
}
