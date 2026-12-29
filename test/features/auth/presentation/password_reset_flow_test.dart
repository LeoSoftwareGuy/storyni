import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:traviato/features/auth/presentation/providers/auth_providers.dart';
import 'package:traviato/features/profile/presentation/providers/profile_providers.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';
import 'package:traviato/main.dart';

import '../../profile/fakes/fake_profile_repository.dart';
import '../../storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../trip/fakes/fake_trip_repository.dart';
import '../fakes/fake_auth_repository.dart';

// Forgot password (#485), end to end through the app's router. The reset
// link itself is handled by supabase_flutter, so it is driven through the
// fake repository: a working link is a signed-in user plus
// onPasswordRecovery(true); a failed one a PasswordResetLinkFailure.

const _user = UserEntity(id: 'u1', email: 'ada@example.com', username: 'ada');

Future<FakeAuthRepository> _pumpApp(WidgetTester tester) async {
  final repo = FakeAuthRepository();
  addTearDown(repo.dispose);
  final tripRepo = FakeTripRepository()..tripsResult = const Right([]);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        tripRepositoryProvider.overrideWithValue(tripRepo),
        storyniDirectorControllerProvider.overrideWith(
          FakeStoryniDirectorController.new,
        ),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
      child: const TraviatoApp(),
    ),
  );
  await tester.pump();
  return repo;
}

// Not pumpAndSettle on guest screens: their looping animations never settle.
Future<void> _pumpRouteChange(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

// Log in stays beneath the pushed Forgot password page.
Finder _onForgot(Finder finder) =>
    find.descendant(of: find.byType(ForgotPasswordPage), matching: finder);

Future<void> _openLogin(WidgetTester tester, FakeAuthRepository repo) async {
  repo.emit(null);
  await _pumpRouteChange(tester);
  await tester.tap(find.text('Log in').first);
  await _pumpRouteChange(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Forgot password? sends a link to the typed email and shows '
      'Check your email', (tester) async {
    final repo = await _pumpApp(tester);
    await _openLogin(tester, repo);

    await tester.enterText(find.byType(TextFormField).first, 'ada@example.com');
    await tester.tap(find.text('Forgot password?'));
    await _pumpRouteChange(tester);

    // The email carries over from Log in.
    expect(_onForgot(find.text('ada@example.com')), findsWidgets);
    await tester.tap(find.text('Send reset link'));
    await _pumpRouteChange(tester);

    expect(repo.sendPasswordResetCalls, ['ada@example.com']);
    expect(find.text('Check your email'), findsOneWidget);
    expect(
      find.textContaining("If there's a Storyni account for"),
      findsOneWidget,
    );

    await tester.tap(find.text('Back to log in'));
    await _pumpRouteChange(tester);
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('an unknown email gets the same Check your email screen, so '
      'accounts are never revealed', (tester) async {
    final repo = await _pumpApp(tester);
    await _openLogin(tester, repo);
    await tester.tap(find.text('Forgot password?'));
    await _pumpRouteChange(tester);

    await tester.enterText(
      _onForgot(find.byType(TextFormField)),
      'nobody@example.com',
    );
    await tester.tap(find.text('Send reset link'));
    await _pumpRouteChange(tester);

    expect(find.text('Check your email'), findsOneWidget);
  });

  testWidgets('a rate limit shows its message and keeps the form', (
    tester,
  ) async {
    final repo = await _pumpApp(tester);
    repo.sendPasswordResetResult = Left(RateLimitedFailure(isEmailQuota: true));
    await _openLogin(tester, repo);
    await tester.tap(find.text('Forgot password?'));
    await _pumpRouteChange(tester);

    await tester.enterText(
      _onForgot(find.byType(TextFormField)),
      'ada@example.com',
    );
    await tester.tap(find.text('Send reset link'));
    await _pumpRouteChange(tester);

    expect(
      find.text(RateLimitedFailure(isEmailQuota: true).message),
      findsOneWidget,
    );
    expect(find.text('Check your email'), findsNothing);
  });

  testWidgets('the reset link holds the user on Set new password, and '
      'saving takes them Home signed in', (tester) async {
    final repo = await _pumpApp(tester);
    repo
      ..emit(_user)
      ..emitPasswordRecovery(true);
    await _pumpRouteChange(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hello, ada'), findsNothing);
    expect(find.text('NEW PASSWORD'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'new-secret-1');
    await tester.enterText(fields.at(1), 'new-secret-1');
    await tester.tap(find.text('Save password'));
    await tester.pump();
    expect(repo.updatePasswordCalls, ['new-secret-1']);

    // Supabase reports userUpdated, which ends the recovery.
    repo.emitPasswordRecovery(false);
    await tester.pumpAndSettle();

    expect(find.text('Hello, ada'), findsOneWidget);
    expect(find.text('Password updated.'), findsOneWidget);
  });

  testWidgets('Set new password checks the two passwords match', (
    tester,
  ) async {
    final repo = await _pumpApp(tester);
    repo
      ..emit(_user)
      ..emitPasswordRecovery(true);
    await _pumpRouteChange(tester);
    await tester.pump(const Duration(milliseconds: 300));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'new-secret-1');
    await tester.enterText(fields.at(1), 'new-secret-2');
    await tester.tap(find.text('Save password'));
    await tester.pump();

    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(repo.updatePasswordCalls, isEmpty);
  });

  testWidgets('an expired reset link explains itself and offers Send a new '
      'link', (tester) async {
    final repo = await _pumpApp(tester);
    repo.emit(null);
    await _pumpRouteChange(tester);

    repo.emitLinkFailure(const PasswordResetLinkFailure());
    await _pumpRouteChange(tester);

    expect(find.text(const PasswordResetLinkFailure().message), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Send a new link'));
    await _pumpRouteChange(tester);

    expect(find.text('Send reset link'), findsOneWidget);
  });
}
