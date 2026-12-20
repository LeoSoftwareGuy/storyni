import 'package:traviato/features/subscription/data/datasources/purchases_remote_data_source.dart';
import 'package:traviato/features/subscription/data/models/active_subscription_model.dart';
import 'package:traviato/features/subscription/data/models/entitlement_model.dart';
import 'package:traviato/features/subscription/data/models/film_option_model.dart';
import 'package:traviato/features/subscription/data/models/film_store_purchase.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';
import 'package:traviato/features/subscription/data/models/subscription_offering_model.dart';
import 'package:traviato/features/subscription/domain/entities/subscription_offering_entity.dart';

class FakePurchasesRemoteDataSource implements PurchasesRemoteDataSource {
  List<SubscriptionOfferingModel> offerings = const [];
  EntitlementModel? purchaseResult;
  Object? purchaseError;
  EntitlementModel restoreResult = EntitlementModel.free();
  Object? restoreError;
  ActiveSubscriptionModel activeSubscriptionResult =
      const ActiveSubscriptionModel(
        period: SubscriptionPeriod.annual,
        managementUrl: 'https://apps.apple.com/account/subscriptions',
      );
  Object? activeSubscriptionError;

  /// Film passes (#600).
  List<FilmOptionModel> filmOptions = const [
    FilmOptionModel(
      kind: FilmOptionKind.filmPass,
      packageIdentifier: 'film_pass_1',
      priceString: '€4.99',
    ),
    FilmOptionModel(
      kind: FilmOptionKind.threePasses,
      packageIdentifier: 'film_pass_3',
      priceString: '€11.99',
    ),
    FilmOptionModel(
      kind: FilmOptionKind.pro,
      packageIdentifier: r'$rc_annual',
      priceString: '€29.99',
    ),
  ];
  FilmStorePurchase filmPurchaseResult = const FilmStorePurchase(
    FilmStoreOutcome.purchased,
  );
  Object? filmPurchaseError;
  final filmPurchases = <String>[];
  var identifyCallCount = 0;
  var resetCallCount = 0;
  var getActiveSubscriptionDetailsCallCount = 0;
  String? lastIdentifiedUserId;

  @override
  Future<void> identify(String userId) async {
    identifyCallCount++;
    lastIdentifiedUserId = userId;
  }

  @override
  Future<void> reset() async {
    resetCallCount++;
  }

  @override
  Future<List<SubscriptionOfferingModel>> getOfferings() async => offerings;

  @override
  Future<EntitlementModel?> purchase(String offeringIdentifier) async {
    if (purchaseError != null) throw purchaseError!;
    return purchaseResult;
  }

  @override
  Future<EntitlementModel> restore() async {
    if (restoreError != null) throw restoreError!;
    return restoreResult;
  }

  @override
  Future<List<FilmOptionModel>> getFilmOptions() async => filmOptions;

  @override
  Future<FilmStorePurchase> purchaseFilmOption(
    String packageIdentifier,
  ) async {
    filmPurchases.add(packageIdentifier);
    if (filmPurchaseError != null) throw filmPurchaseError!;
    return filmPurchaseResult;
  }

  @override
  Future<ActiveSubscriptionModel> getActiveSubscriptionDetails() async {
    getActiveSubscriptionDetailsCallCount++;
    if (activeSubscriptionError != null) throw activeSubscriptionError!;
    return activeSubscriptionResult;
  }
}
