/// What the store answered to a Film pass or Pro purchase (#600).
enum FilmStoreOutcome { purchased, cancelled, pending }

class FilmStorePurchase {
  const FilmStorePurchase(this.outcome, {this.isPro = false});

  final FilmStoreOutcome outcome;

  /// RevenueCat's own view after the purchase: the `pro` entitlement is
  /// active.
  final bool isPro;
}
