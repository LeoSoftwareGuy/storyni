-- Delete account (#656): deleting the auth user leaves nothing of theirs in
-- any table (delete_account removes their Storage files and clears
-- revenuecat_events first), and every table with a user or memory reference
-- cascades from the user, so a new table can't be missed.
-- Run with `supabase test db`.

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(6);

-- Two users; the first is deleted.
insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-0000000006a1', 'gone@test.local', '{}'),
  ('00000000-0000-0000-0000-0000000006b2', 'stays@test.local', '{}');

insert into public.trips (id, user_id, name, start_date, end_date)
values
  ('60000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000006a1', 'Oman', date '2026-01-01', date '2026-01-03'),
  ('60000000-0000-0000-0000-0000000000b2', '00000000-0000-0000-0000-0000000006b2', 'Rome', date '2026-02-01', date '2026-02-03');

-- Rows under each user's memory and account (the generic sweep below checks
-- every table, seeded or not).
insert into public.photos (id, trip_id, storage_path, day_date)
select gen_random_uuid(), id, user_id || '/' || id || '/p1.jpg', start_date from public.trips
where id in ('60000000-0000-0000-0000-0000000000a1', '60000000-0000-0000-0000-0000000000b2');
insert into public.journal_notes (id, trip_id, day_date, content)
select gen_random_uuid(), id, start_date, 'A day.' from public.trips
where id in ('60000000-0000-0000-0000-0000000000a1', '60000000-0000-0000-0000-0000000000b2');
insert into public.expenses (id, trip_id, title, amount, category, spent_on)
select gen_random_uuid(), id, 'Lunch', 12.5, 'food', start_date from public.trips
where id in ('60000000-0000-0000-0000-0000000000a1', '60000000-0000-0000-0000-0000000000b2');
insert into public.wrap_ups (trip_id, content)
select id, '{}'::jsonb from public.trips
where id in ('60000000-0000-0000-0000-0000000000a1', '60000000-0000-0000-0000-0000000000b2');
insert into public.film_unlocks (trip_id, user_id, unlocked_by)
select id, user_id, 'pass' from public.trips
where id in ('60000000-0000-0000-0000-0000000000a1', '60000000-0000-0000-0000-0000000000b2');
insert into public.director_refreshes (trip_id, user_id, day)
select id, user_id, date '2026-12-28' from public.trips
where id in ('60000000-0000-0000-0000-0000000000a1', '60000000-0000-0000-0000-0000000000b2');
insert into public.film_pass_ledger (user_id, delta, reason, source_key)
values
  ('00000000-0000-0000-0000-0000000006a1', 3, 'grant', 'test:a1'),
  ('00000000-0000-0000-0000-0000000006b2', 3, 'grant', 'test:b2');
insert into public.client_events (user_id, kind, trip_id)
values
  ('00000000-0000-0000-0000-0000000006a1', 'film_fallback', '60000000-0000-0000-0000-0000000000a1'),
  ('00000000-0000-0000-0000-0000000006b2', 'film_fallback', '60000000-0000-0000-0000-0000000000b2');

-- What every user/memory table holds for a user, before and after.
create temp table remains (tbl text, gone int, stays int);
create function pg_temp.count_rows() returns void language plpgsql as $$
declare
  t record;
  g int;
  s int;
begin
  delete from remains;
  for t in
    select c.table_name, bool_or(c.column_name = 'user_id') as has_user,
           bool_or(c.column_name = 'trip_id') as has_trip
    from information_schema.columns c
    join information_schema.tables tb
      on tb.table_schema = c.table_schema and tb.table_name = c.table_name
    where c.table_schema = 'public' and tb.table_type = 'BASE TABLE'
      and c.column_name in ('user_id', 'trip_id')
    group by c.table_name
  loop
    execute format(
      'select count(*) filter (where %s), count(*) filter (where %s) from public.%I',
      case when t.has_user then 'user_id = ''00000000-0000-0000-0000-0000000006a1'''
           else 'trip_id = ''60000000-0000-0000-0000-0000000000a1''' end,
      case when t.has_user then 'user_id = ''00000000-0000-0000-0000-0000000006b2'''
           else 'trip_id = ''60000000-0000-0000-0000-0000000000b2''' end,
      t.table_name
    ) into g, s;
    insert into remains values (t.table_name, g, s);
  end loop;
end;
$$;

select pg_temp.count_rows();
create temp table before_delete as select * from remains;

select ok(
  (select count(*) from before_delete where gone > 0) >= 9,
  'the deleted user had rows in at least 9 tables'
);

delete from auth.users where id = '00000000-0000-0000-0000-0000000006a1';
select pg_temp.count_rows();

select is(
  (select coalesce(string_agg(tbl || ' ' || gone, ', ' order by tbl), '') from remains where gone > 0),
  '',
  'nothing of the deleted user remains in any table'
);

select is(
  (select count(*)::int from public.profiles
   where id in ('00000000-0000-0000-0000-0000000006a1', '00000000-0000-0000-0000-0000000006b2')),
  1,
  'the deleted user''s profile is gone, the other''s stays'
);

select is(
  (select coalesce(string_agg(r.tbl, ', ' order by r.tbl), '')
   from remains r join before_delete b using (tbl)
   where r.stays <> b.stays),
  '',
  'the other user keeps every row'
);

-- The guard: every table with a user_id or trip_id cascades from the user
-- (straight from auth.users, or through profiles or trips).
select is(
  (select coalesce(string_agg(cls.relname, ', ' order by cls.relname), '')
   from pg_class cls
   join pg_namespace n on n.oid = cls.relnamespace and n.nspname = 'public'
   where cls.relkind = 'r'
     and exists (
       select 1 from pg_attribute a
       where a.attrelid = cls.oid and a.attname in ('user_id', 'trip_id')
         and not a.attisdropped)
     and not exists (
       select 1 from pg_constraint fk
       where fk.conrelid = cls.oid and fk.contype = 'f'
         and fk.confdeltype = 'c'
         and fk.confrelid in ('auth.users'::regclass, 'public.profiles'::regclass,
                              'public.trips'::regclass))),
  '',
  'every user or memory table cascades from the user (add the cascade, or handle it in delete_account)'
);

select ok(
  exists (select 1 from pg_constraint
          where conrelid = 'public.profiles'::regclass and contype = 'f'
            and confrelid = 'auth.users'::regclass and confdeltype = 'c')
  and exists (select 1 from pg_constraint
          where conrelid = 'public.trips'::regclass and contype = 'f'
            and confrelid = 'public.profiles'::regclass and confdeltype = 'c'),
  'profiles cascade from auth.users, trips from profiles'
);

select * from finish();
rollback;
