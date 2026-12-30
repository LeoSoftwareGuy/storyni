import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../analytics/data/analytics_prefs.dart';
import '../../domain/entities/signup_result.dart';
import '../models/user_model.dart';
import 'auth_deep_links.dart';
import 'auth_exception_mapper.dart';
import 'auth_remote_data_source.dart';

class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  SupabaseAuthRemoteDataSource({
    required SupabaseClient client,
    Future<void> Function()? emptyPhotoCache,
  }) : _client = client,
       _emptyPhotoCache =
           emptyPhotoCache ?? (() => DefaultCacheManager().emptyCache());

  final SupabaseClient _client;
  final Future<void> Function() _emptyPhotoCache;
  final _googleSignIn = GoogleSignIn.instance;
  bool _googleSignInInitialized = false;

  // A failed email confirmation link (#157) arrives as a stream error; it is
  // re-typed as [AuthLinkException] so the repository can tell it apart from
  // an unexpected stream failure.
  @override
  Stream<UserModel?> get onAuthStateChanged => _client.auth.onAuthStateChange
      .map((data) => data.session?.user)
      .map((user) => user == null ? null : UserModel.fromSupabaseUser(user))
      .handleError((Object error, StackTrace st) {
        Error.throwWithStackTrace(
          AuthLinkException(
            message: (error as AuthException).message,
            isPasswordReset: AuthDeepLinks.lastWasPasswordReset,
          ),
          st,
        );
      }, test: (Object? error) => error != null && isAuthLinkError(error));

  // The client's auth stream replays every event to a new listener, so this
  // folds them: the last decisive event wins. Token refreshes and MFA steps
  // say nothing about recovery and are skipped.
  @override
  Stream<bool> get onPasswordRecovery => _client.auth.onAuthStateChange
      .map(
        (data) => switch (data.event) {
          AuthChangeEvent.passwordRecovery => true,
          AuthChangeEvent.initialSession ||
          AuthChangeEvent.signedIn ||
          AuthChangeEvent.signedOut ||
          AuthChangeEvent.userUpdated => false,
          _ => null,
        },
      )
      .where((isRecovering) => isRecovering != null)
      .cast<bool>()
      .handleError((Object _) {});

  @override
  UserModel? get currentUser {
    final user = _client.auth.currentUser;
    return user == null ? null : UserModel.fromSupabaseUser(user);
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        throw const AuthenticationException(
          message: 'Login succeeded but no user returned.',
        );
      }
      return UserModel.fromSupabaseUser(user);
    } on AuthenticationException {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on PostgrestException catch (e) {
      if (e.code == PostgresErrors.insufficientPrivilege) {
        throw PermissionException(message: e.message);
      }
      if (e.code == PostgresErrors.moreThanOneOrNoItemsReturned) {
        throw NotFoundException(message: e.message);
      }
      throw DatabaseException(message: e.message);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<SignupResult> signup({
    required String email,
    required String password,
    required String username,
    required String language,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        // `language` picks the emails' language (supabase/templates, #612).
        data: {'username': username, 'language': language},
        // The confirmation email's page hands a phone back to the app
        // (#157, #612); supabase_flutter exchanges the PKCE code on arrival.
        emailRedirectTo: AppConstants.authRedirectUrl,
      );
      final user = res.user;
      if (user == null) {
        throw const AuthenticationException(
          message: 'Signup succeeded but no user returned.',
        );
      }
      // No session = the account waits on the confirmation email (#162).
      // Also the case for an already-registered email, where Supabase
      // returns an obfuscated user so signup doesn't leak which emails exist.
      return SignupResult(
        user: UserModel.fromSupabaseUser(user),
        needsEmailConfirmation: res.session == null,
      );
    } on AuthenticationException {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on PostgrestException catch (e) {
      if (e.code == PostgresErrors.insufficientPrivilege) {
        throw PermissionException(message: e.message);
      }
      if (e.code == PostgresErrors.moreThanOneOrNoItemsReturned) {
        throw NotFoundException(message: e.message);
      }
      throw DatabaseException(message: e.message);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<void> resendSignupConfirmation({required String email}) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: AppConstants.authRedirectUrl,
      );
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email,
        redirectTo: AppConstants.passwordResetRedirectUrl,
      );
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<void> updatePassword({required String password}) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<void> signInWithApple() async {
    try {
      final rawNonce = _client.auth.generateRawNonce();
      final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );
      final idToken = credential.identityToken;
      if (idToken == null) {
        throw const AuthenticationException(
          message: 'Apple sign-in did not return an identity token.',
        );
      }
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const SignInCancelledException();
      }
      throw AuthenticationException(message: e.message);
    } on AuthenticationException {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    final webClientId = dotenv.env['GOOGLE_WEB_CLIENT_ID'];
    if (webClientId == null || webClientId.isEmpty) {
      throw const UnknownException(
        message:
            'Google sign-in is not configured (GOOGLE_WEB_CLIENT_ID missing '
            'from .env).',
      );
    }
    await _googleSignIn.initialize(
      serverClientId: webClientId,
      clientId: Platform.isIOS ? dotenv.env['GOOGLE_IOS_CLIENT_ID'] : null,
    );
    _googleSignInInitialized = true;
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _ensureGoogleSignInInitialized();
      final googleUser = await _googleSignIn.authenticate();
      final authorization =
          await googleUser.authorizationClient.authorizationForScopes([
            'email',
          ]) ??
          await googleUser.authorizationClient.authorizeScopes(['email']);
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        throw const AuthenticationException(
          message: 'Google sign-in did not return an identity token.',
        );
      }
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: authorization.accessToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const SignInCancelledException();
      }
      throw AuthenticationException(message: e.description ?? e.code.name);
    } on AuthenticationException {
      rethrow;
    } on UnknownException {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  @override
  Future<void> logout() async {
    if (_client.auth.currentUser == null) {
      throw const AuthenticationException(message: 'User is not authenticated');
    }
    try {
      await _client.auth.signOut();
    } on AuthenticationException {
      rethrow;
    } on AuthException catch (e) {
      throw mapAuthException(e);
    } on SocketException {
      throw const NetworkException();
    } catch (e) {
      throw UnknownException(message: e.toString());
    } finally {
      // Offline, signOut throws though the session is already gone here.
      if (_client.auth.currentUser == null) await _clearPhotoCache();
    }
  }

  @override
  Future<void> deleteAccount() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthenticationException(message: 'User is not authenticated');
    }
    try {
      // Apple needs its token revoked (App Store 5.1.1(v)): a fresh code
      // from the Apple sheet, which the server exchanges and revokes.
      final appleCode = isAppleUser(user)
          ? await _appleAuthorizationCode()
          : null;
      await _client.functions.invoke(
        EdgeFunctions.deleteAccount,
        body: {
          'apple_authorization_code': ?appleCode,
          // PostHog's random ids, which only this phone knows (#670).
          'analytics_ids': await const AnalyticsPrefs().ids(user.id),
        },
      );
    } on SignInCancelledException {
      rethrow;
    } on FunctionException catch (e) {
      throw ServerException(
        message: 'Account deletion failed (${e.status}): ${e.details}',
      );
    } on SocketException {
      throw const NetworkException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
    await _forgetAccountOnDevice(user.id);
  }

  /// A fresh Sign in with Apple authorization code (valid 5 minutes).
  Future<String> _appleAuthorizationCode() async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [],
      );
      return credential.authorizationCode;
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const SignInCancelledException();
      }
      throw AuthenticationException(message: e.message);
    }
  }

  /// The account is gone on the server: sign out here (the session can't
  /// be revoked any more, so only locally), drop the preferences kept per
  /// account and the cached photos. Each step on its own: a failure here
  /// never undoes the deletion.
  Future<void> _forgetAccountOnDevice(String userId) async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Already signed out.
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().where((k) => k.endsWith('_$userId'))) {
        await prefs.remove(key);
      }
    } catch (_) {
      // Only per-account flags; harmless if left.
    }
    await _clearPhotoCache();
  }

  Future<void> _clearPhotoCache() async {
    try {
      await _emptyPhotoCache();
    } catch (_) {
      // The cache manager clears old files itself.
    }
  }
}

/// Whether [user] signs in with Apple (alone or with other providers).
bool isAppleUser(User user) {
  final providers = user.appMetadata['providers'];
  if (providers is List && providers.contains('apple')) return true;
  return user.identities?.any((i) => i.provider == 'apple') ?? false;
}
