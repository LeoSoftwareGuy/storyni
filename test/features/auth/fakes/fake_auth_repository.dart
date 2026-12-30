import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/auth/domain/entities/signup_result.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/domain/repositories/auth_repository.dart';

/// Test double for [AuthRepository]. The auth-state stream is driven
/// manually via [emit], failed confirmation links via [emitLinkFailure]; `login`/`signup`/`logout` return whatever result is
/// configured (defaulting to success) and record their calls.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository();

  final _controller = StreamController<UserEntity?>.broadcast();
  final _linkFailures = StreamController<AuthLinkFailure>.broadcast();
  final _recovery = StreamController<bool>.broadcast();
  final sendPasswordResetCalls = <String>[];
  final updatePasswordCalls = <String>[];
  Either<Failure, void>? sendPasswordResetResult;
  Either<Failure, void>? updatePasswordResult;
  final loginCalls = <String>[];
  final signupCalls = <String>[];
  final signupLanguages = <String>[];
  final resendCalls = <String>[];
  var signInWithAppleCallCount = 0;
  var signInWithGoogleCallCount = 0;
  var logoutCalled = false;
  var deleteAccountCallCount = 0;

  Either<Failure, UserEntity>? loginResult;

  /// Defaults to a signup that returned a session (confirmation off).
  Either<Failure, SignupResult>? signupResult;
  Either<Failure, void>? resendResult;
  Either<Failure, void>? signInWithAppleResult;
  Either<Failure, void>? signInWithGoogleResult;
  Either<Failure, void>? logoutResult;

  /// Defaults to deleted. `Right(false)`: an Apple user cancelled.
  Either<Failure, bool>? deleteAccountResult;

  /// When set, deleteAccount waits for it (to see the busy state).
  Completer<void>? deleteAccountGate;
  Duration delay = Duration.zero;

  void emit(UserEntity? user) => _controller.add(user);

  void emitLinkFailure([AuthLinkFailure failure = const AuthLinkFailure()]) =>
      _linkFailures.add(failure);

  /// Drives [onPasswordRecovery] — `true` as a reset link signs in (#485).
  void emitPasswordRecovery(bool isRecovering) => _recovery.add(isRecovering);

  Future<void> dispose() async {
    await _controller.close();
    await _linkFailures.close();
    await _recovery.close();
  }

  @override
  Stream<UserEntity?> get onAuthStateChanged => _controller.stream;

  @override
  Stream<AuthLinkFailure> get onAuthLinkFailure => _linkFailures.stream;

  @override
  Stream<bool> get onPasswordRecovery => _recovery.stream;

  @override
  UserEntity? get currentUser => null;

  @override
  Future<Either<Failure, void>> sendPasswordReset({
    required String email,
  }) async {
    sendPasswordResetCalls.add(email);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return sendPasswordResetResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, void>> updatePassword({
    required String password,
  }) async {
    updatePasswordCalls.add(password);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return updatePasswordResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    loginCalls.add(email);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return loginResult ?? Right(UserEntity(id: 'u1', email: email));
  }

  @override
  Future<Either<Failure, SignupResult>> signup({
    required String email,
    required String password,
    required String username,
    required String language,
  }) async {
    signupCalls.add(email);
    signupLanguages.add(language);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return signupResult ??
        Right(
          SignupResult(
            user: UserEntity(id: 'u1', email: email, username: username),
            needsEmailConfirmation: false,
          ),
        );
  }

  @override
  Future<Either<Failure, void>> resendSignupConfirmation({
    required String email,
  }) async {
    resendCalls.add(email);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return resendResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, void>> signInWithApple() async {
    signInWithAppleCallCount++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return signInWithAppleResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, void>> signInWithGoogle() async {
    signInWithGoogleCallCount++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return signInWithGoogleResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, void>> logout() async {
    logoutCalled = true;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return logoutResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, bool>> deleteAccount() async {
    deleteAccountCallCount++;
    await deleteAccountGate?.future;
    final result = deleteAccountResult ?? const Right(true);
    // Like the real one: a deleted account is signed out, then the phone's
    // copy is cleaned up ([delay]) before it returns.
    if (result.getRight().toNullable() ?? false) {
      emit(null);
      if (delay > Duration.zero) await Future<void>.delayed(delay);
    }
    return result;
  }
}
