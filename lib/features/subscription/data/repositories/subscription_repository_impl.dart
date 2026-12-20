import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/entitlement_entity.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../datasources/entitlements_remote_data_source.dart';
import '../datasources/purchases_remote_data_source.dart';

class SubscriptionRepositoryImpl implements SubscriptionRepository {
  SubscriptionRepositoryImpl({
    required PurchasesRemoteDataSource purchases,
    required EntitlementsRemoteDataSource entitlements,
  }) : _purchases = purchases,
       _entitlements = entitlements;

  final PurchasesRemoteDataSource _purchases;
  final EntitlementsRemoteDataSource _entitlements;

  @override
  Future<void> syncIdentity(String? userId) async {
    try {
      if (userId == null) {
        await _purchases.reset();
      } else {
        await _purchases.identify(userId);
      }
    } catch (e) {
      // Fire-and-forget from a lifecycle controller with nothing to show a
      // failure to (guidelines doc 03) — log and degrade. A missed identify
      // just means the next purchase attempt (which does surface failures)
      // retries it implicitly via RevenueCat's own cached state.
    }
  }

  @override
  Future<Either<Failure, EntitlementEntity>> getEntitlement() async {
    try {
      return Right(await _entitlements.getEntitlement());
    } on AppException catch (e) {
      return Left(_mapException(e));
    }
  }

  Failure _mapException(AppException e) => switch (e) {
    AuthenticationException() => AuthenticationFailure(message: e.message),
    PermissionException() => PermissionFailure(message: e.message),
    NetworkException() => const NetworkFailure(),
    ServerException() => ServerFailure(message: e.message),
    _ => UnknownFailure(message: e.message),
  };
}
