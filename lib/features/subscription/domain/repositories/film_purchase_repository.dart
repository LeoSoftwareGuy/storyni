import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/film_option_entity.dart';
import '../entities/film_purchase_result.dart';

/// Buying Film passes and Pro (#600, FILM_PASSES.md §5–§6). The store
/// charges; our server credits (the webhook or sync_entitlement, once per
/// store transaction) and spends. Nothing is unlocked on the phone's word.
abstract interface class FilmPurchaseRepository {
  /// Film pass, 3 Film passes, Pro: as the store sells them, in that order.
  Future<Either<Failure, List<FilmOptionEntity>>> getOptions();

  /// Buys [option]. With [tripId] (bought from a preview) the film is then
  /// unlocked: a pass spent on it, or Pro recorded.
  Future<Either<Failure, FilmPurchaseResult>> buy(
    FilmOptionEntity option, {
    String? tripId,
  });

  /// One look for [wait]'s credit: sync, then from a preview unlock the
  /// film (spend the pass or apply Pro). Right(null): not credited yet.
  Future<Either<Failure, FilmPurchaseDone?>> checkCredit(FilmCreditWait wait);

  /// Restores the Apple ID's purchases: Pro, and any pass purchase the
  /// server hadn't credited. With [tripId], a found pass or Pro unlocks it.
  Future<Either<Failure, FilmRestoreResult>> restore({String? tripId});
}
