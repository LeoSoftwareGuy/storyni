import 'package:equatable/equatable.dart';

/// Domain-boundary error currency.
///
/// Repositories catch [AppException]s and return `Either<Failure, T>`. The
/// presentation layer converts a [Failure] into a user-facing string (see
/// `failure_message.dart`).
abstract class Failure extends Equatable {
  const Failure({required this.message});

  final String message;

  @override
  List<Object> get props => [message];

  @override
  String toString() => '$runtimeType: $message';
}

class ServerFailure extends Failure {
  const ServerFailure({required super.message});
}

class NetworkFailure extends Failure {
  const NetworkFailure({super.message = 'Please check your connection.'});
}

class AuthenticationFailure extends Failure {
  const AuthenticationFailure({required super.message});
}

/// Too many auth attempts in a short time (#155). The message says how long
/// to wait when Supabase told us, so the user stops re-tapping — every
/// extra attempt only extends the lockout.
///
/// The email quota ([isEmailQuota]) resets on an hourly window, so it gets
/// its own wording instead of implying a few seconds' wait.
class RateLimitedFailure extends Failure {
  RateLimitedFailure({this.retryAfterSeconds, this.isEmailQuota = false})
    : super(message: _messageFor(retryAfterSeconds, isEmailQuota));

  final int? retryAfterSeconds;
  final bool isEmailQuota;

  static String _messageFor(int? seconds, bool isEmailQuota) {
    if (isEmailQuota) {
      return "We've sent too many emails for now. Please try again in a "
          'little while.';
    }
    if (seconds == null || seconds <= 0) {
      return 'Too many attempts. Please wait a bit and try again.';
    }
    final unit = seconds == 1 ? 'second' : 'seconds';
    return 'Too many attempts. Please wait $seconds $unit and try again.';
  }
}

/// An email confirmation link that couldn't sign the user in (#157). The
/// email may still be confirmed server-side (link opened on another device),
/// so the copy steers to "log in" rather than "sign up again" first.
class AuthLinkFailure extends Failure {
  const AuthLinkFailure({
    super.message =
        "That link has expired or was already used. If you've already "
        'confirmed your email, just log in.',
  });
}

/// A password reset link that failed (#485) — expired, already used, or
/// opened on another phone than the one that asked for it.
class PasswordResetLinkFailure extends AuthLinkFailure {
  const PasswordResetLinkFailure({
    super.message =
        'That reset link has expired or was already used. Send yourself a '
        'new one.',
  });
}

class PermissionFailure extends Failure {
  const PermissionFailure({super.message = 'You do not have permission.'});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({
    super.message = 'The requested data was not found.',
  });
}

class UnknownFailure extends Failure {
  const UnknownFailure({
    super.message = 'An unknown error occurred. Try again later.',
  });
}

/// Server-side counterpart is TRV04 (#164) — quests can't be added to a
/// memory that was logged after its trip had already ended. The UI never
/// offers it, so this only surfaces on a stale screen or a direct call.
class QuestPlanningClosedFailure extends Failure {
  const QuestPlanningClosedFailure({
    super.message =
        "This memory was logged after the trip ended, so there's nothing "
        'to plan.',
  });
}

/// Film passes (#600): no Film pass left to spend, and no Pro (TRV05).
class NoFilmPassFailure extends Failure {
  const NoFilmPassFailure({super.message = 'No Film pass left.'});
}

/// Film passes (#600): the memory has no film yet (TRV06).
class FilmNotReadyFailure extends Failure {
  const FilmNotReadyFailure({
    super.message = "This memory's film isn't ready yet.",
  });
}

/// Film passes (#600): a preview can't be kept forever (TRV07).
class FilmLockedFailure extends Failure {
  const FilmLockedFailure({
    super.message = 'Unlock this film before keeping it.',
  });
}

/// The Storyni Director is off, so the server won't make a memory's first
/// film (#672): the player shows the Turn on sheet.
class StoryniDirectorOffFailure extends Failure {
  const StoryniDirectorOffFailure({
    super.message = 'The Storyni Director is off.',
  });
}
