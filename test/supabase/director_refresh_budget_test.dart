import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Static checks on #596's migration (docs/film-refresh-rules.md): the
/// director's daily budget and lock are the service role's alone.
void main() {
  late String sql;

  setUpAll(() {
    final file = Directory('supabase/migrations')
        .listSync()
        .whereType<File>()
        .singleWhere((f) => f.path.endsWith('_director_refresh_budget.sql'));
    sql = file
        .readAsStringSync()
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'--.*'), '');
  });

  test('enables RLS on both tables', () {
    expect(
      sql,
      contains(
        'alter table public.director_refreshes enable row level security',
      ),
    );
    expect(
      sql,
      contains('alter table public.director_locks enable row level security'),
    );
  });

  test('owners only read their own refreshes, never write them', () {
    expect(sql, contains('using (user_id = auth.uid())'));
    expect(
      sql,
      contains('grant select on public.director_refreshes to authenticated'),
    );
    expect(sql, isNot(contains('director_locks to authenticated')));
  });

  test('only the service role may call the budget functions', () {
    for (final fn in ['claim_director_refresh', 'release_director_lock']) {
      expect(sql, contains('revoke all on function public.$fn'));
      expect(sql, contains('grant execute on function public.$fn'));
    }
    expect(sql, contains('from public, anon, authenticated'));
  });

  test('takes the lock before counting, and frees it at a cap', () {
    final lock = sql.indexOf('insert into public.director_locks');
    final memory = sql.indexOf("return 'memory_cap'");
    final user = sql.indexOf("return 'user_cap'");
    final insert = sql.indexOf('insert into public.director_refreshes');
    expect(lock, greaterThanOrEqualTo(0));
    expect(memory, greaterThan(lock));
    expect(user, greaterThan(memory));
    expect(insert, greaterThan(user));
    // A dev rerun (not counted) takes the lock only.
    expect(sql, contains("if not p_counted then\n    return 'ok';"));
    expect(
      RegExp(r'delete from public\.director_locks').allMatches(sql).length,
      3,
    );
  });
}
