import 'package:traviato/features/subscription/data/datasources/purchases_remote_data_source.dart';
import 'package:traviato/features/subscription/data/models/entitlement_model.dart';
import 'package:traviato/features/subscription/data/models/film_option_model.dart';
import 'package:traviato/features/subscription/data/models/film_store_purchase.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';

class FakePurchasesRemoteDataSource implements PurchasesRemoteDataSource {
  EntitlementModel restoreResult = EntitlementModel.free();
  Object? restoreError;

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
}
