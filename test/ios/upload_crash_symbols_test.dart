import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Runs the Runner target's `Upload Crash Symbols` build phase as Xcode does,
/// with a fake in place of PostHog's upload script. Xcode and Flutter fail a
/// build on any `error:` line, whatever the exit status (#706).
void main() {
  late Directory project;

  setUp(() {
    project = Directory.systemTemp.createTempSync('upload_crash_symbols');
    Directory('${project.path}/ios').createSync();
  });
  tearDown(() => project.deleteSync(recursive: true));

  ProcessResult upload({
    String? posthogScript,
    String action = 'install',
    String configuration = 'Release',
    String uploadSymbols = '',
  }) {
    if (posthogScript != null) {
      File(
          '${project.path}/build/ios/SourcePackages/checkouts/posthog-ios/'
          'build-tools/upload-symbols.sh',
        )
        ..createSync(recursive: true)
        ..writeAsStringSync(posthogScript);
    }
    return Process.runSync(
      '/bin/sh',
      ['ios/scripts/upload_crash_symbols.sh'],
      environment: {
        'SRCROOT': '${project.path}/ios',
        'BUILD_DIR': '${project.path}/derived/Build/Products',
        'ACTION': action,
        'CONFIGURATION': configuration,
        'POSTHOG_UPLOAD_SYMBOLS': uploadSymbols,
      },
    );
  }

  final anyError = RegExp('error:', caseSensitive: false);

  test('a failed upload warns and never fails the build', () {
    final result = upload(
      posthogScript:
          'echo "error: hog not found."\n'
          'echo "Error: not logged in" >&2\n'
          'echo "Runner.dSYM: error: unreadable"\n'
          'exit 1\n',
    );
    expect(result.exitCode, 0);
    expect(result.stderr, isEmpty);
    expect(result.stdout, isNot(contains(anyError)));
    expect(result.stdout, contains('warning: hog not found.'));
    expect(result.stdout, contains('warning: not logged in'));
    expect(result.stdout, contains('Runner.dSYM: warning: unreadable'));
    expect(result.stdout, contains('symbols were not uploaded'));
  });

  test('a successful upload shows its output and no warning', () {
    final result = upload(posthogScript: 'echo "Uploaded 4 symbol sets"\n');
    expect(result.exitCode, 0);
    expect(result.stdout, 'Uploaded 4 symbol sets\n');
  });

  test('a missing PostHog script warns', () {
    final result = upload();
    expect(result.exitCode, 0);
    expect(result.stdout, startsWith('warning: '));
    expect(result.stdout, contains('was not found'));
  });

  test('only an archive, or a Release build that asks, uploads', () {
    const script = 'echo ran\n';
    String run({
      String action = 'build',
      String configuration = 'Release',
      String uploadSymbols = '',
    }) =>
        upload(
              posthogScript: script,
              action: action,
              configuration: configuration,
              uploadSymbols: uploadSymbols,
            ).stdout
            as String;
    expect(run(), isEmpty);
    expect(run(uploadSymbols: '1'), 'ran\n');
    expect(run(action: 'install'), 'ran\n');
    expect(run(action: 'install', configuration: 'Debug'), isEmpty);
  });
}
