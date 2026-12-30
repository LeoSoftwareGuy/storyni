/// App-wide product constants.
library;

abstract class AppConstants {
  /// The user-facing product name (#191). `traviato` is only the codename —
  /// it stays in package names, bundle ids and code identifiers.
  static const appName = 'Storyni';

  /// Custom URL scheme the app is registered for on iOS (`CFBundleURLTypes`)
  /// and Android (intent filter) — #157. Reverse-DNS on the product name; it
  /// need not match the bundle id. Keep the platform files in sync.
  static const authRedirectScheme = 'com.leo.storyni';

  /// Where Supabase's confirmation email sends the user (#612): a page that
  /// opens [authCallbackUrl] on a phone and says what to do on a computer
  /// (`website/`). Must be allow-listed in `supabase/hosted/` (hosted) and
  /// `supabase/config.toml` (local).
  static const authRedirectUrl = 'https://storyni.app/confirmed';

  /// The link that page opens the app with. Keep `website/`'s confirmed.js
  /// and the Android intent filter in sync.
  static const authCallbackUrl = '$authRedirectScheme://login-callback';

  /// Where Supabase sends the user from a password reset link (#485, #612):
  /// a page that opens [passwordResetCallbackUrl] on a phone. Allow-listed
  /// like [authRedirectUrl].
  static const passwordResetRedirectUrl = 'https://storyni.app/reset';

  /// The link that page opens the app with. Its own host, so a failed reset
  /// link can offer "Send a new link". Keep `website/`'s reset.js and the
  /// Android intent filter in sync.
  static const passwordResetCallbackUrl =
      '$authRedirectScheme://reset-callback';
}
