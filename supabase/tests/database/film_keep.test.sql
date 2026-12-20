-- Film passes (#600): Keep forever applies to unlocked films only (TRV07).
-- Run with `supabase test db` (local stack up).

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(5);

insert into auth.users (id, email, raw_user_meta_data)
values ('00000000-0000-0000-0000-0000000000c1', 'c@test.local', '{}');

insert into public.trips (id, user_id, name, start_date, end_date)
values
  ('20000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000c1', 'Preview', date '2026-01-01', date '2026-01-03'),
  ('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000c1', 'Unlocked', date '2026-02-01', date '2026-02-03');
insert into public.wrap_ups (trip_id, content)
values
  ('20000000-0000-0000-0000-000000000001', '{}'::jsonb),
  ('20000000-0000-0000-0000-000000000002', '{}'::jsonb);
insert into public.film_unlocks (trip_id, user_id, unlocked_by)
values ('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000c1', 'pass');

select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000000c1', 'role', 'authenticated')::text, true);
select set_config('role', 'authenticated', true);

select throws_ok(
  $$ update public.wrap_ups set published_at = now()
     where trip_id = '20000000-0000-0000-0000-000000000001' $$,
  'TRV07',
  'unlock this film before keeping it',
  'a preview cannot be kept'
);

select lives_ok(
  $$ update public.wrap_ups set published_at = now()
     where trip_id = '20000000-0000-0000-0000-000000000002' $$,
  'an unlocked film can be kept'
);

select set_config('role', 'postgres', true);

select is(
  (select published_at is null from public.wrap_ups where trip_id = '20000000-0000-0000-0000-000000000001'),
  true,
  'the preview stays a draft'
);

-- Pro active: every film is full, so it can be kept (start_film records
-- the 'pro' unlock as it plays; the trigger also reads Pro directly).
update public.entitlements
set tier = 'pro', expires_at = now() + interval '1 year'
where user_id = '00000000-0000-0000-0000-0000000000c1';

select set_config('role', 'authenticated', true);
select lives_ok(
  $$ update public.wrap_ups set published_at = now()
     where trip_id = '20000000-0000-0000-0000-000000000001' $$,
  'with Pro active a film can be kept'
);

select set_config('role', 'postgres', true);
select has_trigger('public', 'wrap_ups', 'wrap_ups_keep_needs_unlock', 'the keep gate is in place');

select * from finish();
rollback;
