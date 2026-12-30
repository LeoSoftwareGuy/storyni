import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/constants/app_constants.dart';

/// The sign-in emails (#612). Supabase reads them from two configs: the
/// local one and the hosted project's.
void main() {
  const emails = [
    'confirmation',
    'recovery',
    'email_change',
    'magic_link',
    'reauthentication',
  ];
  final local = File('supabase/config.toml').readAsStringSync();
  final hosted = File('supabase/hosted/config.toml').readAsStringSync();

  String section(String config, String email) {
    final start = config.indexOf('[auth.email.template.$email]');
    expect(start, isNonNegative, reason: 'no $email template');
    return config.substring(start).split('\n').take(3).join('\n');
  }

  for (final email in emails) {
    test('$email: the same email locally and hosted', () {
      expect(section(local, email), section(hosted, email));
      expect(section(local, email), contains('templates/$email.html'));
    });

    test('$email: English and Russian, and something to act on', () {
      final html = File('supabase/templates/$email.html')
          .readAsStringSync()
          .replaceFirst(RegExp('^<!--.*?-->', dotAll: true), '');
      final parts = RegExp(
        r'<tr>\s*\{\{ if eq \.Data\.language "ru" \}\}(.*?)\{\{ else \}\}(.*?)\{\{ end \}\}',
        dotAll: true,
      );
      final body = parts.firstMatch(html.replaceAll('</tr>', '<tr>'))!;
      final cyrillic = RegExp('[а-яА-Я]');
      final action = switch (email) {
        'reauthentication' => '{{ .Token }}',
        'recovery' =>
          'href="${AppConstants.passwordResetRedirectUrl}'
              '#link={{ .ConfirmationURL }}"',
        _ => 'href="{{ .ConfirmationURL }}"',
      };
      expect(body.group(1), allOf(contains(cyrillic), contains(action)));
      expect(body.group(2), allOf(isNot(contains(cyrillic)), contains(action)));
      expect(html.toLowerCase(), isNot(contains('supabase')));
    });
  }

  test('both configs allow the addresses the app asks for', () {
    for (final config in [local, hosted]) {
      final allowed = config
          .split('\n')
          .singleWhere((line) => line.startsWith('additional_redirect_urls'));
      expect(allowed, contains('"${AppConstants.authRedirectUrl}"'));
      expect(allowed, contains('"${AppConstants.passwordResetRedirectUrl}"'));
    }
  });

  test('the pages open the app where the app listens', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    for (final (page, callback) in [
      ('confirmed', AppConstants.authCallbackUrl),
      ('reset', AppConstants.passwordResetCallbackUrl),
    ]) {
      final script = File(
        'website/public/$page/$page.js',
      ).readAsStringSync();
      expect(script, contains('"$callback"'));
      final host = Uri.parse(callback).host;
      expect(manifest, contains('android:host="$host"'));
    }
  });
}
