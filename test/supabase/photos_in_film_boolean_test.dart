import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Static checks on #577's migration: `use_in_wrap_up` becomes one boolean
/// (default true), and the backfill must not stamp the pick's time.
void main() {
  late String sql;

  setUpAll(() {
    final file = Directory('supabase/migrations')
        .listSync()
        .whereType<File>()
        .singleWhere((f) => f.path.endsWith('_photos_in_film_boolean.sql'));
    sql = file.readAsStringSync().replaceAll(RegExp(r'--.*'), '');
  });

  test('maps Auto and Always to true and keeps Leave out as false', () {
    expect(
      sql,
      contains('set use_in_wrap_up = true where use_in_wrap_up is null'),
    );
    // No statement may turn a false into true.
    expect(sql, isNot(contains('use_in_wrap_up = false')));
  });

  test('makes the column not null, default true', () {
    expect(sql, contains('alter column use_in_wrap_up set default true'));
    expect(sql, contains('alter column use_in_wrap_up set not null'));
  });

  test('does not stamp the backfill as a user change', () {
    final off = sql.indexOf('disable trigger photos_stamp_use_in_wrap_up');
    final update = sql.indexOf('update public.photos');
    final on = sql.indexOf('enable trigger photos_stamp_use_in_wrap_up');
    expect(off, greaterThanOrEqualTo(0));
    expect(update, greaterThan(off));
    expect(on, greaterThan(update));
  });
}
