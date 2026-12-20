import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/entitlement_entity.dart';

abstract interface class SubscriptionRepository {
  /// Identifies (or signs out) the RevenueCat user so purchases map to the
  /// right Supabase account across devices. Call with the Supabase user id
  /// on sign-in, `null` on sign-out.
  Future<void> syncIdentity(String? userId);

  /// The caller's own `entitlements` row — the durable source of truth.
  Future<Either<Failure, EntitlementEntity>> getEntitlement();
}
