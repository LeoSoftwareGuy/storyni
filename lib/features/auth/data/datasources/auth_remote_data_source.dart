import '../../domain/entities/signup_result.dart';
import '../models/user_model.dart';

abstract interface class AuthRemoteDataSource {
  Stream<UserModel?> get onAuthStateChanged;

  /// `true` while the session came from a password reset link and still
  /// waits for a new password (#485); `false` once it is set, or after any
  /// other sign-in or sign-out. Never errors.
  Stream<bool> get onPasswordRecovery;

  UserModel? get currentUser;

  Future<UserModel> login({required String email, required String password});

  /// [language] (`en` / `ru`) is the language of the account's emails.
  Future<SignupResult> signup({
    required String email,
    required String password,
    required String username,
    required String language,
  });

  /// Re-sends the signup confirmation email to [email] (#162).
  Future<void> resendSignupConfirmation({required String email});

  /// Emails a password reset link to [email] (#485). Supabase answers the
  /// same whether or not an account exists, so this never reveals one.
  Future<void> sendPasswordReset({required String email});

  /// Sets the signed-in user's password — after a reset link (#485).
  Future<void> updatePassword({required String password});

  /// Throws [SignInCancelledException] (from `core/errors/exceptions.dart`)
  /// if the user dismisses the system sheet without completing sign-in.
  Future<void> signInWithApple();

  /// Same cancellation contract as [signInWithApple].
  Future<void> signInWithGoogle();

  Future<void> logout();

  /// Deletes the signed-in account and everything of it (#656, the
  /// `delete_account` function). An Apple user confirms with the Apple sheet
  /// first, for a code the server revokes their Apple token with; cancelling
  /// it throws [SignInCancelledException] and nothing is deleted. Afterwards
  /// the session and the account's data on this phone are gone.
  Future<void> deleteAccount();
}
