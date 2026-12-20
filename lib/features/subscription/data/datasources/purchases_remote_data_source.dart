import '../models/active_subscription_model.dart';
import '../models/entitlement_model.dart';
import '../models/film_option_model.dart';
import '../models/film_store_purchase.dart';
import '../models/subscription_offering_model.dart';

/// Wraps `purchases_flutter` (RevenueCat) only — the one place that SDK is
/// imported (guidelines doc 04's "only place the SDK is imported" rule,
/// generalized to the second SDK this feature wraps).
abstract interface class PurchasesRemoteDataSource {
  /// Maps the RevenueCat app-user-id to the Supabase user id, so purchases
  /// follow the account across devices. Call on sign-in.
  Future<void> identify(String userId);

  /// Reverts RevenueCat to an anonymous id. Call on sign-out.
  Future<void> reset();

  Future<List<SubscriptionOfferingModel>> getOfferings();

  /// `null` return means the user dismissed the store sheet.
  Future<EntitlementModel?> purchase(String offeringIdentifier);

  Future<EntitlementModel> restore();

  /// The `film_passes` offering's options (#600), in the order they're
  /// sold: Film pass, 3 Film passes, Pro.
  Future<List<FilmOptionModel>> getFilmOptions();

  /// Buys [packageIdentifier] from the `film_passes` offering. Cancelled
  /// and Ask to Buy are outcomes, not errors.
  Future<FilmStorePurchase> purchaseFilmOption(String packageIdentifier);

  /// A live read of the caller's active subscription (period + the
  /// store's management URL) — only meaningful when Pro (#142). Unlike
  /// [restore]/[purchase], this never falls back to a cached/optimistic
  /// value: Profile needs the real current plan, not the last purchase.
  Future<ActiveSubscriptionModel> getActiveSubscriptionDetails();
}
