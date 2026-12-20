/// RevenueCat dashboard identifiers this app is configured with — the client
/// analog of `core/constants/supabase_constants.dart` for the one third-party
/// SDK this feature wraps. Never hard-code these strings elsewhere.
abstract class RevenueCatIdentifiers {
  /// The single entitlement every product in both stores unlocks (#137/#138).
  static const proEntitlement = 'pro';

  /// Film passes (#600, docs/film-passes-setup.md): the offering the
  /// options sheet sells from, its packages and their products.
  static const filmPassesOffering = 'film_passes';
  static const filmPass1Package = 'film_pass_1';
  static const filmPass3Package = 'film_pass_3';
  static const proYearlyPackage = r'$rc_annual';
  static const filmPass1Product = 'storyni_film_pass_1';
  static const filmPass3Product = 'storyni_film_pass_3';
  static const proYearlyProduct = 'storyni_pro_yearly';
}
