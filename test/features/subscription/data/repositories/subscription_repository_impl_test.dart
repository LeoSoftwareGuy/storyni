import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/subscription/data/models/entitlement_model.dart';
import 'package:traviato/features/subscription/data/repositories/subscription_repository_impl.dart';
import 'package:traviato/features/subscription/domain/entities/entitlement_entity.dart';

import '../../fakes/fake_entitlements_remote_data_source.dart';
import '../../fakes/fake_purchases_remote_data_source.dart';

SubscriptionRepositoryImpl _buildRepo({
  required FakePurchasesRemoteDataSource purchases,
  required FakeEntitlementsRemoteDataSource entitlements,
}) => SubscriptionRepositoryImpl(
  purchases: purchases,
  entitlements: entitlements,
);

void main() {
  group('getEntitlement', () {
    test('returns the caller\'s row', () async {
      final entitlements = FakeEntitlementsRemoteDataSource()
        ..results = [const EntitlementModel(tier: SubscriptionTier.pro)];
      final repo = _buildRepo(
        purchases: FakePurchasesRemoteDataSource(),
        entitlements: entitlements,
      );
      final result = await repo.getEntitlement();
      expect(
        result.getOrElse((_) => EntitlementEntity.free).tier,
        SubscriptionTier.pro,
      );
    });

    test('maps a network exception to NetworkFailure', () async {
      final repo = _buildRepo(
        purchases: FakePurchasesRemoteDataSource(),
        entitlements: FakeEntitlementsRemoteDataSource()
          ..error = const NetworkException(),
      );
      final result = await repo.getEntitlement();
      expect(result, const Left<Failure, EntitlementEntity>(NetworkFailure()));
    });
  });

  group('syncIdentity', () {
    test('identifies with the given user id', () async {
      final purchases = FakePurchasesRemoteDataSource();
      final repo = _buildRepo(
        purchases: purchases,
        entitlements: FakeEntitlementsRemoteDataSource(),
      );

      await repo.syncIdentity('u1');

      expect(purchases.identifyCallCount, 1);
      expect(purchases.lastIdentifiedUserId, 'u1');
      expect(purchases.resetCallCount, 0);
    });

    test('resets on null (sign-out)', () async {
      final purchases = FakePurchasesRemoteDataSource();
      final repo = _buildRepo(
        purchases: purchases,
        entitlements: FakeEntitlementsRemoteDataSource(),
      );

      await repo.syncIdentity(null);

      expect(purchases.resetCallCount, 1);
      expect(purchases.identifyCallCount, 0);
    });

    test('swallows a failure rather than throwing (fire-and-forget)', () async {
      // identify() itself doesn't support injected errors in the fake, so
      // exercise the swallow path via a data source that throws.
      final repo = _buildRepo(
        purchases: _ThrowingIdentifyDataSource(),
        entitlements: FakeEntitlementsRemoteDataSource(),
      );

      await expectLater(repo.syncIdentity('u1'), completes);
    });
  });
}

class _ThrowingIdentifyDataSource extends FakePurchasesRemoteDataSource {
  @override
  Future<void> identify(String userId) async {
    throw const UnknownException();
  }
}
