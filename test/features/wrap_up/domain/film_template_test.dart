import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/film_template.dart';

void main() {
  test('knows every film the edge function routes to (#628)', () {
    final json =
        jsonDecode(
              File(
                'supabase/functions/generate_wrap_up/film_templates.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final codes = <String>{
      for (final rule in json['priority'] as List<dynamic>)
        (rule as Map<String, dynamic>)['template'] as String,
      json['default'] as String,
      (json['winter'] as Map<String, dynamic>)['template'] as String,
      (json['warm'] as Map<String, dynamic>)['template'] as String,
    };
    for (final code in codes) {
      expect(FilmTemplate.byCode(code), isNotNull, reason: code);
    }
  });

  test('byCode', () {
    expect(FilmTemplate.byCode('neon_night'), FilmTemplate.neonNight);
    expect(FilmTemplate.byCode('last_round'), isNull);
  });
}
