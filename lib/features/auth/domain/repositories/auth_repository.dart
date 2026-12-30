import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/signup_result.dart';
import '../entities/user_entity.dart';

abstract interface class AuthRepository {
  Stream<UserEntity?> get onAuthStateChanged;

  /// Emits an [AuthLinkFailure] each time an incoming email confirmation
  /// link fails — a [PasswordResetLinkFailure] for a reset link (#485) — to produce a session (#157) — expired, already used, or
  /// opened on another device. Such failures never touch
  /// [onAuthStateChanged]: a stale link doesn't sign anyone out.
  Stream<AuthLinkFailure> get onAuthLinkFailure;

  /// `true` while the user arrived through a password reset link and still
  /// has to choose a new password (#485); the router holds them on the Set
  /// new password screen until then.
  Stream<bool> get onPasswordRecovery;

  UserEntity? get currentUser;

  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  });

  /// [language] (`en` / `ru`) is the language of the account's emails
  /// (#612).
  Future<Either<Failure, SignupResult>> signup({
    required String email,
    required String password,
    required String username,
    required String language,
  });

  /// Re-sends the signup confirmation email (#162). Rate limits surface as
  /// [RateLimitedFailure], the hourly email quota included.
  Future<Either<Failure, void>> resendSignupConfirmation({
    required String email,
  });

  /// Emails a password reset link (#485). Succeeds whether or not an
  /// account exists for [email], so the screen can't reveal accounts.
  Future<Either<Failure, void>> sendPasswordReset({required String email});

  /// Saves a new password for the signed-in user (#485).
  Future<Either<Failure, void>> updatePassword({required String password});

  /// Native Sign in with Apple. Resolves to `Right(null)` both on success
  /// and when the user cancels the system sheet — the router already reacts
  /// to [onAuthStateChanged], so the caller has nothing else to do either
  /// way; only a real failure surfaces as [Left].
  Future<Either<Failure, void>> signInWithApple();

  /// Native Google sign-in. Same `Right(null)`-on-cancel contract as
  /// [signInWithApple].
  Future<Either<Failure, void>> signInWithGoogle();

  Future<Either<Failure, void>> logout();

  /// Deletes the account and everything of it (#656), then signs out.
  /// `Right(true)` once deleted; `Right(false)` when an Apple user cancels
  /// the Apple sheet (nothing is deleted).
  Future<Either<Failure, bool>> deleteAccount();
}
