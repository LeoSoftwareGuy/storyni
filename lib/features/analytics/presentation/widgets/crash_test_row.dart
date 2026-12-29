import 'dart:ffi';

import 'package:flutter/material.dart';

/// Two ways to crash on purpose, to check on a phone that crash reports
/// arrive and are readable (#670). Only in `ANALYTICS_DEV` builds, which can't
/// be archived, so its text isn't localised.
class CrashTestRow extends StatelessWidget {
  const CrashTestRow({super.key});

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      TextButton(
        key: Key('crash-test-dart'),
        onPressed: _failInDart,
        child: Text('Test: Dart error'),
      ),
      TextButton(
        key: Key('crash-test-native'),
        onPressed: _crashNatively,
        child: Text('Test: native crash'),
      ),
    ],
  );

  /// The message must not show up in PostHog.
  static void _failInDart() =>
      throw StateError('crash test, this message must stay on the phone');

  /// Ends the app at once. The report is sent at the next start.
  static void _crashNatively() => DynamicLibrary.process()
      .lookupFunction<Void Function(), void Function()>('abort')();
}
