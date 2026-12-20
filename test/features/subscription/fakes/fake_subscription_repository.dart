import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/subscription/domain/entities/entitlement_entity.dart';
import 'package:traviato/features/subscription/domain/repositories/subscription_repository.dart';

/// Test double for [SubscriptionRepository]. Returns the configured result
/// (defaulting to free) and records how many times each method was called,
/// mirroring `FakeTripRepository`.
class FakeSubscriptionRepository implements SubscriptionRepository {
  Either<Failure, EntitlementEntity>? entitlementResult;

  var getEntitlementCallCount = 0;
  var syncIdentityCallCount = 0;
  String? lastSyncedUserId;
  var lastSyncCalledWithNull = false;

  @override
  Future<void> syncIdentity(String? userId) async {
    syncIdentityCallCount++;
    lastSyncedUserId = userId;
    lastSyncCalledWithNull = userId == null;
  }

  @override
  Future<Either<Failure, EntitlementEntity>> getEntitlement() async {
    getEntitlementCallCount++;
    return entitlementResult ?? const Right(EntitlementEntity.free);
  }
}

EntitlementEntity buildProEntitlement({
  DateTime? expiresAt,
  String revenuecatCustomerId = 'u1',
}) => EntitlementEntity(
  tier: SubscriptionTier.pro,
  revenuecatCustomerId: revenuecatCustomerId,
  expiresAt: expiresAt ?? DateTime.now().add(const Duration(days: 365)),
);
