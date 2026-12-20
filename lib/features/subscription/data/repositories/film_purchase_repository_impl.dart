import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/entitlement_entity.dart';
import '../../domain/entities/film_option_entity.dart';
import '../../domain/entities/film_purchase_result.dart';
import '../../domain/repositories/film_purchase_repository.dart';
import '../datasources/entitlements_remote_data_source.dart';
import '../datasources/film_access_remote_data_source.dart';
import '../datasources/purchases_remote_data_source.dart';
import '../models/film_store_purchase.dart';

/// How often, and how far apart, to ask the server whether a purchase is
/// credited: the webhook usually lands within a second or two, and
/// sync_entitlement credits it itself from RevenueCat's API.
const _defaultAttempts = 4;
const _defaultDelay = Duration(seconds: 2);

class FilmPurchaseRepositoryImpl implements FilmPurchaseRepository {
  FilmPurchaseRepositoryImpl({
    required PurchasesRemoteDataSource purchases,
    required EntitlementsRemoteDataSource entitlements,
    required FilmAccessRemoteDataSource filmAccess,
    int attempts = _defaultAttempts,
    Duration delay = _defaultDelay,
  }) : _purchases = purchases,
       _entitlements = entitlements,
       _filmAccess = filmAccess,
       _attempts = attempts,
       _delay = delay;

  final PurchasesRemoteDataSource _purchases;
  final EntitlementsRemoteDataSource _entitlements;
  final FilmAccessRemoteDataSource _filmAccess;
  final int _attempts;
  final Duration _delay;

  @override
  Future<Either<Failure, List<FilmOptionEntity>>> getOptions() async {
    try {
      return Right(await _purchases.getFilmOptions());
    } on AppException catch (e) {
      return Left(_map(e));
    }
  }

  @override
  Future<Either<Failure, FilmPurchaseResult>> buy(
    FilmOptionEntity option, {
    String? tripId,
  }) async {
    try {
      // The balance before, so a purchase from Profile knows its passes
      // arrived (the user may have had some already).
      final before = await _passesNow();
      final store = await _purchases.purchaseFilmOption(
        option.packageIdentifier,
      );
      switch (store.outcome) {
        case FilmStoreOutcome.cancelled:
          return const Right(FilmPurchaseCancelled());
        case FilmStoreOutcome.pending:
          return const Right(FilmPurchasePending());
        case FilmStoreOutcome.purchased:
          break;
      }
      var passes = before ?? 0;
      var isPro = false;
      for (var attempt = 0; attempt < _attempts; attempt++) {
        if (attempt > 0) await Future<void>.delayed(_delay);
        final synced = await _syncOrNull();
        if (synced != null) {
          passes = synced.passes ?? passes;
          isPro = synced.entitlement.tier == SubscriptionTier.pro;
        }
        if (tripId != null) {
          final unlocked = await _unlockOrNull(tripId);
          if (unlocked != null) {
            return Right(
              FilmPurchaseDone(
                isPro: unlocked.isPro,
                passes: unlocked.passes,
                filmUnlocked: true,
              ),
            );
          }
          continue;
        }
        final arrived = option.kind == FilmOptionKind.pro
            ? isPro
            : synced?.passes != null &&
                  passes >= (before ?? 0) + option.kind.passes;
        if (arrived) {
          return Right(FilmPurchaseDone(isPro: isPro, passes: passes));
        }
      }
      // Charged, not credited yet: the webhook will credit it.
      return Right(
        FilmPurchaseDone(
          isPro: isPro || store.isPro,
          passes: passes,
          confirmed: false,
        ),
      );
    } on AppException catch (e) {
      return Left(_map(e));
    }
  }

  @override
  Future<Either<Failure, FilmRestoreResult>> restore({String? tripId}) async {
    try {
      final before = await _passesNow();
      await _purchases.restore();
      final synced = await _entitlements.syncWithPasses();
      final isPro = synced.entitlement.tier == SubscriptionTier.pro;
      final passes = synced.passes ?? before ?? 0;
      final found = isPro || (before != null && passes > before);
      final unlocked = found && tripId != null
          ? await _unlockOrNull(tripId)
          : null;
      return Right(
        FilmRestoreResult(
          found: found,
          isPro: isPro,
          passes: unlocked?.passes ?? passes,
          filmUnlocked: unlocked != null,
        ),
      );
    } on AppException catch (e) {
      return Left(_map(e));
    }
  }

  Future<int?> _passesNow() async {
    try {
      return (await _filmAccess.filmPlan()).passes;
    } on AppException {
      return null;
    }
  }

  Future<({EntitlementEntity entitlement, int? passes})?> _syncOrNull() async {
    try {
      return await _entitlements.syncWithPasses();
    } on AppException {
      return null;
    }
  }

  /// The film unlocked (a pass spent, or Pro), else null: no pass yet.
  Future<({bool isPro, int passes})?> _unlockOrNull(String tripId) async {
    try {
      final access = await _filmAccess.unlockFilm(tripId);
      if (!access.isFull) return null;
      return (isPro: access.isProActive, passes: access.passes);
    } on NoFilmPassException {
      return null;
    }
  }

  Failure _map(AppException e) => switch (e) {
    AuthenticationException() => AuthenticationFailure(message: e.message),
    PermissionException() => PermissionFailure(message: e.message),
    NetworkException() => const NetworkFailure(),
    FilmNotReadyException() => const FilmNotReadyFailure(),
    ServerException() => ServerFailure(message: e.message),
    _ => UnknownFailure(message: e.message),
  };
}
