import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_purchase_result.dart';
import 'package:traviato/features/subscription/domain/repositories/film_purchase_repository.dart';

class FakeFilmPurchaseRepository implements FilmPurchaseRepository {
  Either<Failure, List<FilmOptionEntity>> optionsResult = const Right([
    FilmOptionEntity(
      kind: FilmOptionKind.filmPass,
      packageIdentifier: 'film_pass_1',
      priceString: '€4.99',
    ),
    FilmOptionEntity(
      kind: FilmOptionKind.threePasses,
      packageIdentifier: 'film_pass_3',
      priceString: '€11.99',
    ),
    FilmOptionEntity(
      kind: FilmOptionKind.pro,
      packageIdentifier: r'$rc_annual',
      priceString: '€29.99',
    ),
  ]);
  Either<Failure, FilmPurchaseResult> buyResult = const Right(
    FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
  );
  Either<Failure, FilmRestoreResult> restoreResult = const Right(
    FilmRestoreResult(found: false, isPro: false, passes: 0),
  );

  /// Successive answers of [checkCredit], one per look: null until the
  /// credit lands (a delayed webhook). Repeats the last once exhausted.
  List<FilmPurchaseDone?> creditLooks = [null];
  final checks = <FilmCreditWait>[];

  /// Set to hold a purchase open (the store sheet is up).
  Completer<void>? hold;
  final bought = <(FilmOptionKind, String?)>[];
  final restores = <String?>[];

  @override
  Future<Either<Failure, List<FilmOptionEntity>>> getOptions() async =>
      optionsResult;

  @override
  Future<Either<Failure, FilmPurchaseResult>> buy(
    FilmOptionEntity option, {
    String? tripId,
  }) async {
    bought.add((option.kind, tripId));
    await hold?.future;
    return buyResult;
  }

  @override
  Future<Either<Failure, FilmPurchaseDone?>> checkCredit(
    FilmCreditWait wait,
  ) async {
    final i = checks.length < creditLooks.length
        ? checks.length
        : creditLooks.length - 1;
    checks.add(wait);
    return Right(creditLooks[i]);
  }

  @override
  Future<Either<Failure, FilmRestoreResult>> restore({String? tripId}) async {
    restores.add(tripId);
    return restoreResult;
  }
}
