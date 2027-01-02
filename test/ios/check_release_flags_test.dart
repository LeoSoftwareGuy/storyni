import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Runs the Runner target's `Check Release Flags` build phase as Xcode does,
/// against a temporary project folder with its own `.env`.
void main() {
  late Directory project;

  setUp(() {
    project = Directory.systemTemp.createTempSync('check_release_flags');
    Directory('${project.path}/ios').createSync();
  });
  tearDown(() => project.deleteSync(recursive: true));

  ProcessResult check({
    String? env = 'REVENUECAT_IOS_API_KEY=appl_AbC123',
    String action = 'install',
    String configuration = 'Release',
    String target = 'lib/main.dart',
    List<String> defines = const [],
  }) {
    if (env != null) File('${project.path}/.env').writeAsStringSync(env);
    return Process.runSync(
      '/bin/sh',
      ['ios/scripts/check_release_flags.sh'],
      environment: {
        'SRCROOT': '${project.path}/ios',
        'ACTION': action,
        'CONFIGURATION': configuration,
        'FLUTTER_TARGET': target,
        'DART_DEFINES': defines
            .map((define) => base64.encode(utf8.encode(define)))
            .join(','),
      },
    );
  }

  void expectRefused(ProcessResult result, String reason) {
    expect(result.exitCode, 1, reason: '${result.stdout}${result.stderr}');
    expect(result.stdout, startsWith('error: '));
    expect(result.stdout, contains(reason));
  }

  group('RevenueCat key (#695)', () {
    test('an archive with the App Store key passes', () {
      for (final env in [
        'REVENUECAT_IOS_API_KEY=appl_AbC123',
        'A=1\r\nREVENUECAT_IOS_API_KEY=appl_AbC123\r\nB=2\r\n',
        'REVENUECAT_IOS_API_KEY="appl_AbC123" # App Store',
        "export REVENUECAT_IOS_API_KEY = 'appl_AbC123'",
        '# REVENUECAT_IOS_API_KEY=test_old\nREVENUECAT_IOS_API_KEY=appl_AbC123',
      ]) {
        final result = check(env: env);
        expect(result.exitCode, 0, reason: '$env\n${result.stdout}');
        expect(result.stderr, isEmpty);
      }
    });

    test('an archive with the Test Store key is refused, key not printed', () {
      for (final env in [
        'REVENUECAT_IOS_API_KEY=test_Secret123',
        'REVENUECAT_IOS_API_KEY="test_Secret123"',
        // flutter_dotenv keeps the first of two.
        'REVENUECAT_IOS_API_KEY=test_Secret123\n'
            'REVENUECAT_IOS_API_KEY=appl_AbC123',
      ]) {
        final result = check(env: env);
        expectRefused(result, 'Test Store key');
        expect(result.stdout, isNot(contains('Secret123')));
      }
    });

    test('an archive with no key is refused', () {
      for (final env in [
        null,
        '',
        'REVENUECAT_IOS_API_KEY=',
        '# REVENUECAT_IOS_API_KEY=appl_AbC123',
        'REVENUECAT_ANDROID_API_KEY=goog_AbC123',
      ]) {
        expectRefused(check(env: env), 'is missing');
      }
    });

    test('a placeholder or another kind of key is refused', () {
      expectRefused(
        check(env: 'REVENUECAT_IOS_API_KEY=appl_your_ios_key_here'),
        'placeholder',
      );
      expectRefused(
        check(env: 'REVENUECAT_IOS_API_KEY=sk_Secret123'),
        'not an App Store key',
      );
    });

    test('builds that are not Release archives keep the Test Store key', () {
      const env = 'REVENUECAT_IOS_API_KEY=test_Secret123';
      expect(check(env: env, action: 'build').exitCode, 0);
      expect(check(env: env, configuration: 'Debug').exitCode, 0);
    });
  });

  group('debug flags (#647, #670)', () {
    test('dev defines are refused, others pass', () {
      expectRefused(check(defines: ['PLAN_INSPECTOR=true']), 'PLAN_INSPECTOR');
      expectRefused(
        check(defines: ['X=1', 'ANALYTICS_DEV=true']),
        'ANALYTICS_DEV',
      );
      expect(check(defines: ['X=1']).exitCode, 0);
    });

    test('an entry point other than lib/main.dart is refused', () {
      expectRefused(
        check(target: 'tool/film_memory_check/main.dart'),
        'entry point',
      );
    });
  });
}
