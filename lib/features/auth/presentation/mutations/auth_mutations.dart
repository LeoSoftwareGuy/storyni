import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../settings/presentation/controllers/app_language_controller.dart';
import '../../domain/entities/signup_result.dart';
import '../providers/auth_providers.dart';

final loginMutation = Mutation<void>();
final signupMutation = Mutation<SignupResult>();
final resendConfirmationMutation = Mutation<void>();
final signInWithAppleMutation = Mutation<void>();
final signInWithGoogleMutation = Mutation<void>();
final logoutMutation = Mutation<void>();
final deleteAccountMutation = Mutation<bool>();
final sendPasswordResetMutation = Mutation<void>();
final updatePasswordMutation = Mutation<void>();

Future<void> runLogin({
  required WidgetRef ref,
  required String email,
  required String password,
}) {
  return loginMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    (await repo.login(
      email: email,
      password: password,
    )).fold((failure) => throw PresentationFailureException(failure), (_) {});
  });
}

Future<SignupResult> runSignup({
  required WidgetRef ref,
  required String email,
  required String password,
  required String username,
}) {
  return signupMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    return (await repo.signup(
      email: email,
      password: password,
      username: username,
      language: tsx.get(resolvedAppLanguageProvider).code!,
    )).fold(
      (failure) => throw PresentationFailureException(failure),
      (result) => result,
    );
  });
}

Future<void> runResendConfirmation({
  required WidgetRef ref,
  required String email,
}) {
  return resendConfirmationMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    (await repo.resendSignupConfirmation(
      email: email,
    )).fold((failure) => throw PresentationFailureException(failure), (_) {});
  });
}

Future<void> runSignInWithApple({required WidgetRef ref}) {
  return signInWithAppleMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    (await repo.signInWithApple()).fold(
      (failure) => throw PresentationFailureException(failure),
      (_) {},
    );
  });
}

Future<void> runSignInWithGoogle({required WidgetRef ref}) {
  return signInWithGoogleMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    (await repo.signInWithGoogle()).fold(
      (failure) => throw PresentationFailureException(failure),
      (_) {},
    );
  });
}

Future<void> runLogout({required WidgetRef ref}) {
  return logoutMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    (await repo.logout()).fold(
      (failure) => throw PresentationFailureException(failure),
      (_) {},
    );
  });
}

Future<void> runSendPasswordReset({
  required WidgetRef ref,
  required String email,
}) {
  return sendPasswordResetMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    (await repo.sendPasswordReset(
      email: email,
    )).fold((failure) => throw PresentationFailureException(failure), (_) {});
  });
}

Future<void> runUpdatePassword({
  required WidgetRef ref,
  required String password,
}) {
  return updatePasswordMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    (await repo.updatePassword(
      password: password,
    )).fold((failure) => throw PresentationFailureException(failure), (_) {});
  });
}

/// Delete account (#656): true once deleted (the auth state then signs the
/// app out to the landing screen), false when an Apple user cancelled the
/// Apple sheet.
Future<bool> runDeleteAccount({required WidgetRef ref}) {
  return deleteAccountMutation.run(ref, (tsx) async {
    final repo = tsx.get(authRepositoryProvider);
    // Nothing more is sent to PostHog while its data is deleted (#670).
    final analytics = tsx.get(analyticsConsentControllerProvider.notifier);
    await analytics.pause();
    final result = await repo.deleteAccount();
    if (!result.getOrElse((_) => false)) analytics.resume();
    return result.fold(
      (failure) => throw PresentationFailureException(failure),
      (deleted) => deleted,
    );
  });
}
