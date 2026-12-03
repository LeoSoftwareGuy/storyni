import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/auth/data/datasources/auth_deep_links.dart';

void main() {
  group('AuthDeepLinks.isAuthCallback (#485)', () {
    test('a reset link with a code is handled and noted as a reset', () {
      final handled = AuthDeepLinks.isAuthCallback(
        Uri.parse('com.leo.storyni://reset-callback?code=abc'),
      );

      expect(handled, isTrue);
      expect(AuthDeepLinks.lastWasPasswordReset, isTrue);
    });

    test('an expired reset link (error in the fragment) is still a reset', () {
      final handled = AuthDeepLinks.isAuthCallback(
        Uri.parse(
          'com.leo.storyni://reset-callback#error=access_denied'
          '&error_code=otp_expired',
        ),
      );

      expect(handled, isTrue);
      expect(AuthDeepLinks.lastWasPasswordReset, isTrue);
    });

    test('a confirmation link is not a reset', () {
      AuthDeepLinks.isAuthCallback(
        Uri.parse('com.leo.storyni://reset-callback?code=abc'),
      );
      final handled = AuthDeepLinks.isAuthCallback(
        Uri.parse('com.leo.storyni://login-callback?code=xyz'),
      );

      expect(handled, isTrue);
      expect(AuthDeepLinks.lastWasPasswordReset, isFalse);
    });

    test(
      'a link without auth parameters is left alone and changes nothing',
      () {
        AuthDeepLinks.isAuthCallback(
          Uri.parse('com.leo.storyni://reset-callback?code=abc'),
        );
        final handled = AuthDeepLinks.isAuthCallback(
          Uri.parse('com.leo.storyni://login-callback'),
        );

        expect(handled, isFalse);
        expect(AuthDeepLinks.lastWasPasswordReset, isTrue);
      },
    );
  });
}
