import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/widgets/bottom_sheet_chrome.dart';
import 'package:traviato/features/analytics/presentation/controllers/analytics_consent_controller.dart';
import 'package:traviato/features/subscription/data/film_pass_links.dart';
import 'package:traviato/features/subscription/domain/entities/film_option_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_purchase_result.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/subscription/presentation/widgets/film_option_card.dart';
import 'package:traviato/features/subscription/presentation/widgets/film_options_sheet.dart';

import '../../../../helpers/localized_app.dart';
import '../../../analytics/fakes/fake_analytics_client.dart';
import '../../fakes/fake_film_purchase_repository.dart';

void main() {
  late FakeFilmPurchaseRepository repo;
  late List<FilmOptionsOutcome?> outcomes;
  late RecordingAnalytics analytics;

  setUp(() {
    repo = FakeFilmPurchaseRepository();
    outcomes = [];
    analytics = RecordingAnalytics();
  });

  Future<void> open(
    WidgetTester tester, {
    bool fromProfile = false,
    Locale locale = const Locale('en'),
    FilmPassLinks? links,
  }) async {
    setScreenSize(tester, width: 393, height: 852);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          filmPurchaseRepositoryProvider.overrideWithValue(repo),
          analyticsConsentControllerProvider.overrideWith(() => analytics),
          filmPassLinksProvider.overrideWithValue(
            links ?? FilmPassLinks(terms: Uri.parse('https://example.com')),
          ),
        ],
        child: localizedApp(
          locale: locale,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => outcomes.add(
                  await FilmOptionsSheet.show(
                    context,
                    tripId: fromProfile ? null : 't1',
                    fromProfile: fromProfile,
                    filmLine: fromProfile
                        ? null
                        : const FilmOptionsFilmLine(
                            name: 'Lapland trip',
                            chapters: 5,
                            seconds: 79,
                          ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  bool selected(WidgetTester tester, FilmOptionKind kind) => tester
      .widget<FilmOptionCard>(find.byKey(Key('film-option-${kind.name}')))
      .selected;

  testWidgets('from a preview: the film line, Film pass preselected', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Unlock your film'), findsOneWidget);
    expect(find.text('LAPLAND TRIP · 5 CHAPTERS · 1:19'), findsOneWidget);
    expect(selected(tester, FilmOptionKind.filmPass), isTrue);
    expect(selected(tester, FilmOptionKind.pro), isFalse);
    expect(find.text('Unlock for €4.99'), findsOneWidget);
    // Privacy hides until its URL is set.
    expect(find.text('Terms'), findsOneWidget);
    expect(find.text('Privacy'), findsNothing);
  });

  testWidgets('from Profile: 3 Film passes preselected, no film line', (
    tester,
  ) async {
    await open(tester, fromProfile: true);
    expect(find.text('Unlock your films'), findsOneWidget);
    expect(find.byKey(const Key('film-options-film-line')), findsNothing);
    expect(selected(tester, FilmOptionKind.threePasses), isTrue);
    expect(find.text('Get 3 passes · €11.99'), findsOneWidget);
    // "1 used now" is about a film; Profile has none.
    expect(find.text('1 USED NOW · 2 SAVED'), findsNothing);
  });

  testWidgets('the button and the note follow the selection', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('film-option-threePasses')));
    await tester.pump();
    expect(find.text('Get 3 passes · €11.99'), findsOneWidget);
    expect(find.text('1 USED NOW · 2 SAVED'), findsOneWidget);
    await tester.tap(find.byKey(const Key('film-option-pro')));
    await tester.pump();
    expect(find.text('Go Pro · €29.99/yr'), findsOneWidget);
    expect(find.text('Renews yearly. Cancel anytime.'), findsOneWidget);
  });

  testWidgets('buying: the store opens, others dim, then success and close', (
    tester,
  ) async {
    repo.hold = Completer<void>();
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-buy')));
    await tester.pump();
    expect(find.text('Opening the App Store…'), findsOneWidget);
    expect(
      tester
          .widget<FilmOptionCard>(find.byKey(const Key('film-option-pro')))
          .dimmed,
      isTrue,
    );
    repo.hold!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Your full film is unlocked'), findsOneWidget);
    expect(find.text('Picking up at chapter 2…'), findsOneWidget);
    // Full width, the close button in its corner, though the frame is a
    // few centred lines (#610).
    expect(tester.getSize(find.byType(BottomSheetChrome)).width, 393);
    expect(
      tester.getTopRight(find.byKey(const Key('film-options-close'))).dx,
      closeTo(393 - 16, 1),
    );
    expect(repo.bought, [(FilmOptionKind.filmPass, 't1')]);
    await tester.pump(FilmOptionsSheet.successHold);
    await tester.pumpAndSettle();
    expect(find.byType(FilmOptionsSheet), findsNothing);
    expect(outcomes, [
      const FilmOptionsOutcome(filmUnlocked: true, isPro: false, passes: 0),
    ]);
  });

  testWidgets('Pro: "You\'re Pro"', (tester) async {
    repo.buyResult = const Right(
      FilmPurchaseDone(isPro: true, passes: 0, filmUnlocked: true),
    );
    await open(tester);
    await tester.tap(find.byKey(const Key('film-option-pro')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('film-options-buy')));
    await tester.pump();
    await tester.pump();
    expect(find.text("You're Pro"), findsOneWidget);
    await tester.pump(FilmOptionsSheet.successHold);
    await tester.pumpAndSettle();
  });

  testWidgets('from Profile: "Passes added"', (tester) async {
    repo.buyResult = const Right(FilmPurchaseDone(isPro: false, passes: 3));
    await open(tester, fromProfile: true);
    await tester.tap(find.byKey(const Key('film-options-buy')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Passes added'), findsOneWidget);
    expect(repo.bought, [(FilmOptionKind.threePasses, null)]);
    await tester.pump(FilmOptionsSheet.successHold);
    await tester.pumpAndSettle();
  });

  testWidgets('cancelled: back to the options, no message', (tester) async {
    repo.buyResult = const Right(FilmPurchaseCancelled());
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-buy')));
    await tester.pumpAndSettle();
    expect(find.text('Unlock for €4.99'), findsOneWidget);
    expect(find.byKey(const Key('film-options-failed')), findsNothing);
  });

  testWidgets('failed: nothing charged, Try again buys again', (tester) async {
    repo.buyResult = const Left(NetworkFailure());
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-buy')));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't reach the App Store"), findsOneWidget);
    expect(find.text('Nothing was charged.'), findsOneWidget);
    repo.buyResult = const Right(
      FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
    );
    await tester.tap(find.byKey(const Key('film-options-try-again')));
    await tester.pump();
    await tester.pump();
    expect(repo.bought.length, 2);
    expect(find.text('Your full film is unlocked'), findsOneWidget);
    await tester.pump(FilmOptionsSheet.successHold);
    await tester.pumpAndSettle();
  });

  testWidgets('no options from the store: the failed frame', (tester) async {
    repo.optionsResult = const Left(NetworkFailure());
    await open(tester);
    expect(find.byKey(const Key('film-options-failed')), findsOneWidget);
  });

  testWidgets('Ask to Buy: waiting for approval', (tester) async {
    repo.buyResult = const Right(FilmPurchasePending());
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-buy')));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for approval'), findsOneWidget);
    expect(find.text("Your film unlocks once it's approved."), findsOneWidget);
  });

  testWidgets('charged, not credited yet: "Almost there"', (tester) async {
    repo.buyResult = const Right(
      FilmPurchaseDone(isPro: false, passes: 0, confirmed: false),
    );
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-buy')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('film-options-confirming')), findsOneWidget);
  });

  group('analytics (#670)', () {
    const shown = 'unlock_sheet_shown source=preview';

    testWidgets('closed without buying: the option that was selected', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('film-option-pro')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('film-options-close')));
      await tester.pumpAndSettle();
      expect(analytics.tracked, [
        shown,
        'unlock_sheet_closed_without_purchase source=preview '
            'product=pro_yearly',
      ]);
    });

    testWidgets('a purchase counts once, though credited later', (
      tester,
    ) async {
      repo
        ..buyResult = const Right(
          FilmPurchaseDone(
            isPro: false,
            passes: 0,
            confirmed: false,
            wait: FilmCreditWait(kind: FilmOptionKind.filmPass, tripId: 't1'),
          ),
        )
        ..creditLooks = [
          const FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
        ];
      await open(tester);
      await tester.tap(find.byKey(const Key('film-options-buy')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(FilmOptionsSheet.successHold);
      await tester.pumpAndSettle();
      expect(analytics.tracked, [
        shown,
        'purchase_completed source=preview product=film_pass_1',
      ]);
    });

    testWidgets('Ask to Buy counts only once approved', (tester) async {
      repo
        ..buyResult = const Right(
          FilmPurchasePending(
            wait: FilmCreditWait(kind: FilmOptionKind.filmPass, tripId: 't1'),
          ),
        )
        ..creditLooks = [
          const FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
        ];
      await open(tester);
      await tester.tap(find.byKey(const Key('film-options-buy')));
      await tester.pump();
      await tester.pump();
      expect(analytics.tracked, [shown]);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(FilmOptionsSheet.successHold);
      await tester.pumpAndSettle();
      expect(analytics.tracked, [
        shown,
        'purchase_completed source=preview product=film_pass_1',
      ]);
    });
  });

  group('the credit lands later (#603)', () {
    const wait = FilmCreditWait(kind: FilmOptionKind.filmPass, tripId: 't1');

    testWidgets('"Almost there", then the delayed credit unlocks with no tap', (
      tester,
    ) async {
      repo
        ..buyResult = const Right(
          FilmPurchaseDone(
            isPro: false,
            passes: 0,
            confirmed: false,
            wait: wait,
          ),
        )
        // Not yet at 3 s, credited at 8 s.
        ..creditLooks = [
          null,
          const FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
        ];
      await open(tester);
      await tester.tap(find.byKey(const Key('film-options-buy')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('film-options-confirming')), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(repo.checks, [wait]);
      expect(find.byKey(const Key('film-options-confirming')), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(repo.checks.length, 2);
      expect(find.text('Your full film is unlocked'), findsOneWidget);
      await tester.pump(FilmOptionsSheet.successHold);
      await tester.pumpAndSettle();
      expect(outcomes, [
        const FilmOptionsOutcome(filmUnlocked: true, isPro: false, passes: 0),
      ]);
    });

    testWidgets('Ask to Buy: approval unlocks with no tap', (tester) async {
      repo
        ..buyResult = const Right(FilmPurchasePending(wait: wait))
        ..creditLooks = [
          const FilmPurchaseDone(isPro: false, passes: 0, filmUnlocked: true),
        ];
      await open(tester);
      await tester.tap(find.byKey(const Key('film-options-buy')));
      await tester.pump();
      await tester.pump();
      expect(find.text('Waiting for approval'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.text('Your full film is unlocked'), findsOneWidget);
      await tester.pump(FilmOptionsSheet.successHold);
      await tester.pumpAndSettle();
    });

    testWidgets('closing stops the sheet looking', (tester) async {
      repo.buyResult = const Right(FilmPurchasePending(wait: wait));
      await open(tester);
      await tester.tap(find.byKey(const Key('film-options-buy')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('film-options-close')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 30));
      expect(repo.checks, isEmpty);
    });
  });

  testWidgets('restore, nothing found: the inline line', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-restore')));
    await tester.pumpAndSettle();
    expect(find.text('No purchases found for this Apple ID.'), findsOneWidget);
    expect(repo.restores, ['t1']);
  });

  testWidgets('restore, found: the success frame', (tester) async {
    repo.restoreResult = const Right(
      FilmRestoreResult(
        found: true,
        isPro: true,
        passes: 0,
        filmUnlocked: true,
      ),
    );
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-restore')));
    await tester.pump();
    await tester.pump();
    expect(find.text("You're Pro"), findsOneWidget);
    await tester.pump(FilmOptionsSheet.successHold);
    await tester.pumpAndSettle();
    expect(outcomes.single?.isPro, isTrue);
  });

  testWidgets('close: nothing bought', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('film-options-close')));
    await tester.pumpAndSettle();
    expect(outcomes, [null]);
  });

  testWidgets('Russian: «пропуск», the privacy link once set', (tester) async {
    await open(
      tester,
      locale: const Locale('ru'),
      links: FilmPassLinks(
        terms: Uri.parse('https://example.com/terms'),
        privacy: Uri.parse('https://example.com/privacy'),
      ),
    );
    expect(find.text('Откройте свой фильм'), findsOneWidget);
    expect(find.text('Пропуск на фильм'), findsOneWidget);
    expect(find.text('3 пропуска'), findsOneWidget);
    expect(find.text('LAPLAND TRIP · 5 ГЛАВ · 1:19'), findsOneWidget);
    expect(find.text('Открыть за €4.99'), findsOneWidget);
    expect(find.text('Конфиденциальность'), findsOneWidget);
  });
}
