/// Data-layer error currency.
///
/// Data sources catch SDK/network errors and translate them into these typed
/// exceptions (see the canonical Supabase `catch` ladder in guidelines doc 04).
/// They must never escape the data layer — repositories map them to [Failure]s.
library;

class AppException implements Exception {
  const AppException({required this.message});

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class AuthenticationException extends AppException {
  const AuthenticationException({required super.message});
}

/// Supabase Auth refused the request because of its rate limiter (HTTP 429,
/// e.g. "For security purposes, you can only request this after 43
/// seconds") — #155. A sibling of [AuthenticationException] rather than a
/// subtype, so an existing `on AuthenticationException` clause can't
/// swallow it into a generic auth error. [retryAfterSeconds] is `null` when
/// Supabase didn't say how long to wait. [isEmailQuota] marks the project's
/// hourly auth-email quota (`over_email_send_rate_limit`) — a much longer
/// wait than the per-request limiter, so the UI words it differently.
class RateLimitedException extends AppException {
  const RateLimitedException({
    this.retryAfterSeconds,
    this.isEmailQuota = false,
    super.message = 'Too many requests.',
  });

  final int? retryAfterSeconds;
  final bool isEmailQuota;
}

/// The user dismissed a native social sign-in sheet (Apple/Google) without
/// completing it — not an error, so the repository maps this to a silent
/// no-op instead of a [Failure] (issue #84).
class SignInCancelledException extends AppException {
  const SignInCancelledException({
    super.message = 'Sign-in was cancelled.',
  });
}

/// An email confirmation deep link (#157) couldn't be turned into a
/// session — expired, already used, or opened on a different device/install
/// than the one that signed up (PKCE keeps the code verifier locally).
/// Carried on the auth-state stream as an error, not thrown from a call.
class AuthLinkException extends AppException {
  const AuthLinkException({
    required super.message,
    this.isPasswordReset = false,
  });

  /// The failed link was a password reset link (#485), not a confirmation.
  final bool isPasswordReset;
}

/// The user dismissed the native store purchase/restore sheet without
/// completing it — not an error, mirrors [SignInCancelledException] (#138).
class PurchaseCancelledException extends AppException {
  const PurchaseCancelledException({
    super.message = 'Purchase was cancelled.',
  });
}

class DatabaseException extends AppException {
  const DatabaseException({required super.message});
}

class PermissionException extends DatabaseException {
  const PermissionException({required super.message});
}

class NotFoundException extends DatabaseException {
  const NotFoundException({required super.message});
}

/// A quest insert was rejected server-side (TRV04, #164) because the memory
/// was created after its trip had already ended — there's no planning
/// phase to add quests to. Maps to [QuestPlanningClosedFailure].
class QuestPlanningClosedException extends DatabaseException {
  const QuestPlanningClosedException({required super.message});
}

/// Film passes (#600): unlock_film found no pass left and no Pro (TRV05).
class NoFilmPassException extends DatabaseException {
  const NoFilmPassException({required super.message});
}

/// Film passes (#600): the memory has no film yet (TRV06).
class FilmNotReadyException extends DatabaseException {
  const FilmNotReadyException({required super.message});
}

/// Film passes (#600): Keep forever on a preview, refused (TRV07).
class FilmLockedException extends DatabaseException {
  const FilmLockedException({required super.message});
}

/// The Storyni Director is off, so the server won't make a memory's first
/// film (#672, `storyni_director_off`).
class StoryniDirectorOffException extends AppException {
  const StoryniDirectorOffException({required super.message});
}

class StorageServerException extends AppException {
  const StorageServerException({required super.message});
}

/// An edge function ran but the underlying operation it performs failed
/// (e.g. `generate_wrap_up`'s Anthropic call failing after its retry) —
/// distinct from auth/permission/not-found, which map to their own
/// exceptions. Maps to [ServerFailure].
class ServerException extends AppException {
  const ServerException({required super.message});
}

class NetworkException extends AppException {
  const NetworkException({
    super.message = 'Network connection failed. Check your internet.',
  });
}

class UnknownException extends AppException {
  const UnknownException({super.message = 'An unknown error occurred.'});
}
