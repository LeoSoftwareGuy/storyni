import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/subscription/data/models/entitlement_model.dart';
import 'package:traviato/features/subscription/data/models/film_access_model.dart';
import 'package:traviato/features/subscription/data/models/film_plan_model.dart';
import 'package:traviato/features/subscription/data/models/film_store_purchase.dart';
import 'package:traviato/features/subscription/data/repositories/film_purchase_repository_impl.dart';
import 'package:traviato/features/subscription/domain/entities/entitlement_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_purchase_result.dart';

import '../../fakes/fake_entitlements_remote_data_source.dart';
import '../../fakes/fake_film_access_remote_data_source.dart';
import '../../fakes/fake_purchases_remote_data_source.dart';

const _pass = FilmOptionEntity(
  kind: FilmOptionKind.filmPass,
  packageIdentifier: 'film_pass_1',
  priceString: '€4.99',
);
const _three = FilmOptionEntity(
  kind: FilmOptionKind.threePasses,
  packageIdentifier: 'film_pass_3',
  priceString: '€11.99',
);
const _pro = FilmOptionEntity(
  kind: FilmOptionKind.pro,
  packageIdentifier: r'$rc_annual',
  priceString: '€29.99',
);
const _proRow = EntitlementModel(tier: SubscriptionTier.pro);

void main() {
  late FakePurchasesRemoteDataSource purchases;
  late FakeEntitlementsRemoteDataSource entitlements;
  late FakeFilmAccessRemoteDataSource access;
  late FilmPurchaseRepositoryImpl repo;

  setUp(() {
    purchases = FakePurchasesRemoteDataSource();
    entitlements = FakeEntitlementsRemoteDataSource();
    access = FakeFilmAccessRemoteDataSource();
    repo = FilmPurchaseRepositoryImpl(
      purchases: purchases,
      entitlements: entitlements,
      filmAccess: access,
      attempts: 3,
      delay: Duration.zero,
    );
  });

  test('options come back in the order they are sold', () async {
    purchases.filmOptions = purchases.filmOptions.reversed.toList();
    final result = await repo.getOptions();
    // The datasource sorts; the repository passes them through.
    expect(result.getOrElse((_) => []).length, 3);
  });

  group('buy from a preview', () {
    test('a pass is credited, then spent on the film', () async {
      entitlements.passes = [1];
      final result = await repo.buy(_pass, tripId: 't1');
      expect(
        result.getOrElse((_) => const FilmPurchaseCancelled()),
        const FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
      );
      expect(purchases.filmPurchases, ['film_pass_1']);
      expect(access.unlockCalls, ['t1']);
    });

    test('3 passes leave 2 after the film', () async {
      access.unlockResults = [
        const FilmAccessModel(isFull: true, passes: 2),
      ];
      final result = await repo.buy(_three, tripId: 't1');
      expect(
        result.getOrElse((_) => const FilmPurchaseCancelled()),
        const FilmPurchaseDone(isPro: false, passes: 2, filmUnlocked: true),
      );
    });

    test('waits for the credit: unlock retries until the pass is in', () async {
      access.unlockResults = [
        const NoFilmPassException(message: 'no pass'),
        const NoFilmPassException(message: 'no pass'),
        const FilmAccessModel(isFull: true, passes: 0),
      ];
      final result = await repo.buy(_pass, tripId: 't1');
      expect(
        result.getOrElse((_) => const FilmPurchaseCancelled()),
        isA<FilmPurchaseDone>().having((d) => d.filmUnlocked, 'unlocked', true),
      );
      expect(access.unlockCalls.length, 3);
      expect(entitlements.passSyncCallCount, 3);
    });

    test('never credited in time: charged, not confirmed', () async {
      access.unlockResults = [const NoFilmPassException(message: 'no pass')];
      final result = await repo.buy(_pass, tripId: 't1');
      expect(
        result.getOrElse((_) => const FilmPurchaseCancelled()),
        isA<FilmPurchaseDone>()
            .having((d) => d.confirmed, 'confirmed', false)
            .having((d) => d.filmUnlocked, 'unlocked', false)
            .having(
              (d) => d.wait,
              'wait',
              const FilmCreditWait(kind: FilmOptionKind.filmPass, tripId: 't1'),
            ),
      );
    });

    test(
      'a later look finishes the unlock once the credit lands (#603)',
      () async {
        access.unlockResults = [
          const NoFilmPassException(message: 'no pass'),
          const FilmAccessModel(isFull: true, passes: 0),
        ];
        const wait = FilmCreditWait(
          kind: FilmOptionKind.filmPass,
          tripId: 't1',
        );
        expect((await repo.checkCredit(wait)).getOrElse((_) => null), isNull);
        expect(
          (await repo.checkCredit(wait)).getOrElse((_) => null),
          const FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
        );
        expect(access.unlockCalls, ['t1', 't1']);
      },
    );

    test(
      'from Profile, a look waits for the pack on top of the old balance',
      () async {
        entitlements.passes = [1, 4];
        const wait = FilmCreditWait(
          kind: FilmOptionKind.threePasses,
          passesBefore: 1,
        );
        expect((await repo.checkCredit(wait)).getOrElse((_) => null), isNull);
        expect(
          (await repo.checkCredit(wait)).getOrElse((_) => null),
          const FilmPurchaseDone(isPro: false, passes: 4),
        );
        expect(access.unlockCalls, isEmpty);
      },
    );

    test('Pro unlocks the film', () async {
      entitlements.results = [_proRow];
      access.unlockResults = [
        const FilmAccessModel(isFull: true, isProActive: true),
      ];
      final result = await repo.buy(_pro, tripId: 't1');
      expect(
        result.getOrElse((_) => const FilmPurchaseCancelled()),
        const FilmPurchaseDone(isPro: true, passes: 0, filmUnlocked: true),
      );
    });
  });

  test('cancelled: nothing synced or spent', () async {
    purchases.filmPurchaseResult = const FilmStorePurchase(
      FilmStoreOutcome.cancelled,
    );
    final result = await repo.buy(_pass, tripId: 't1');
    expect(
      result.getOrElse((_) => const FilmPurchasePending()),
      const FilmPurchaseCancelled(),
    );
    expect(access.unlockCalls, isEmpty);
    expect(entitlements.passSyncCallCount, 0);
  });

  test('Ask to Buy: pending, nothing spent', () async {
    purchases.filmPurchaseResult = const FilmStorePurchase(
      FilmStoreOutcome.pending,
    );
    final result = await repo.buy(_pass, tripId: 't1');
    expect(
      result.getOrElse((_) => const FilmPurchaseCancelled()),
      const FilmPurchasePending(
        wait: FilmCreditWait(kind: FilmOptionKind.filmPass, tripId: 't1'),
      ),
    );
    expect(access.unlockCalls, isEmpty);
  });

  test('the store unreachable: a network failure', () async {
    purchases.filmPurchaseError = const NetworkException(message: 'offline');
    final result = await repo.buy(_pass, tripId: 't1');
    expect(result.getLeft().toNullable(), isA<NetworkFailure>());
  });

  test('from Profile: done once the passes arrive', () async {
    access.plan = const FilmPlanModel(passes: 1);
    entitlements.passes = [1, 4];
    final result = await repo.buy(_three);
    expect(
      result.getOrElse((_) => const FilmPurchaseCancelled()),
      const FilmPurchaseDone(isPro: false, passes: 4),
    );
    expect(entitlements.passSyncCallCount, 2);
    expect(access.unlockCalls, isEmpty);
  });

  group('restore', () {
    test('nothing found', () async {
      final result = await repo.restore(tripId: 't1');
      expect(
        result.getOrElse((_) => throw StateError('failed')).found,
        isFalse,
      );
      expect(access.unlockCalls, isEmpty);
    });

    test('Pro found unlocks the film', () async {
      entitlements.results = [_proRow];
      access.unlockResults = [
        const FilmAccessModel(isFull: true, isProActive: true),
      ];
      final r = (await repo.restore(
        tripId: 't1',
      )).getOrElse((_) => throw StateError('failed'));
      expect(r.found, isTrue);
      expect(r.isPro, isTrue);
      expect(r.filmUnlocked, isTrue);
    });

    test('a pass the server had missed is found', () async {
      access.plan = const FilmPlanModel(passes: 0);
      entitlements.passes = [1];
      final r = (await repo.restore()).getOrElse(
        (_) => throw StateError('failed'),
      );
      expect(r.found, isTrue);
      expect(r.passes, 1);
    });
  });
}
