import '../../../../core/constants/app_constants.dart';

/// Decides which incoming deep links supabase_flutter turns into a session,
/// and remembers whether the last one was a password reset link (#485).
///
/// supabase_flutter reports a failed link (expired, already used) on the
/// auth-state stream without the link itself, so the only place to learn
/// which kind of link failed is here, just before it is handled. Passed as
/// `FlutterAuthClientOptions.detectSessionInUriPredicate` in `main.dart`.
abstract final class AuthDeepLinks {
  static final _passwordResetHost = Uri.parse(
    AppConstants.passwordResetRedirectUrl,
  ).host;

  static var _lastWasPasswordReset = false;

  /// Whether the last auth link the app received was a password reset link.
  static bool get lastWasPasswordReset => _lastWasPasswordReset;

  /// supabase_flutter's own heuristic — a link carrying any auth parameter
  /// in its query or fragment — plus a note of which kind it was.
  static bool isAuthCallback(Uri uri) {
    final fragment = Uri.splitQueryString(uri.fragment);
    bool has(String key) =>
        uri.queryParameters.containsKey(key) || fragment.containsKey(key);
    final isCallback =
        has('access_token') ||
        has('code') ||
        has('error') ||
        has('error_code') ||
        has('error_description');
    if (isCallback) _lastWasPasswordReset = uri.host == _passwordResetHost;
    return isCallback;
  }
}
