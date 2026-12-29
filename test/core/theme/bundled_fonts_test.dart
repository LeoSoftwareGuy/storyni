import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fonts come from the app's own files: asking Google for one gives it the
/// user's IP address (#682).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  // Every weight and style the app asks for.
  const upright = FontStyle.normal;
  const italic = FontStyle.italic;
  for (final (name, font, weight, style) in [
    ('Roboto', GoogleFonts.roboto, FontWeight.w400, upright),
    ('Roboto', GoogleFonts.roboto, FontWeight.w500, upright),
    ('Roboto', GoogleFonts.roboto, FontWeight.w600, upright),
    ('Roboto', GoogleFonts.roboto, FontWeight.w700, upright),
    ('JetBrains Mono', GoogleFonts.jetBrainsMono, FontWeight.w400, upright),
    ('JetBrains Mono', GoogleFonts.jetBrainsMono, FontWeight.w500, upright),
    ('JetBrains Mono', GoogleFonts.jetBrainsMono, FontWeight.w600, upright),
    ('Fraunces', GoogleFonts.fraunces, FontWeight.w300, upright),
    ('Fraunces', GoogleFonts.fraunces, FontWeight.w300, italic),
    ('Fraunces', GoogleFonts.fraunces, FontWeight.w400, upright),
    ('Fraunces', GoogleFonts.fraunces, FontWeight.w400, italic),
    ('Fraunces', GoogleFonts.fraunces, FontWeight.w500, upright),
  ]) {
    test('$name ${weight.value} ${style.name} is bundled', () async {
      font(fontWeight: weight, fontStyle: style);
      await GoogleFonts.pendingFonts();
    });
  }

  test('main() turns downloading off', () {
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('GoogleFonts.config.allowRuntimeFetching = false;'),
    );
  });

  test('fonts are only asked for where the weights are listed', () {
    final users = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where(
          (f) => RegExp(r'GoogleFonts\.(?!config)').hasMatch(
            f.readAsStringSync(),
          ),
        )
        .map((f) => f.path.replaceAll('\\', '/'));
    expect(users.toSet(), {
      'lib/core/theme/app_typography.dart',
      'lib/features/wrap_up/presentation/film/wrap_up_film_tokens.dart',
    });
  });
}
