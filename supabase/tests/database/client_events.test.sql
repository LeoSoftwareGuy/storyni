-- Client events (#632): signed-in users insert their own rows only, and
-- nobody reads them through the API. Run with `supabase test db`.

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(8);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-0000000000e1', 'e1@test.local', '{}'),
  ('00000000-0000-0000-0000-0000000000e2', 'e2@test.local', '{}');
insert into public.trips (id, user_id, name, start_date, end_date)
values ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000e1', 'Oman', date '2026-01-01', date '2026-01-03');

select has_table('public', 'client_events', 'the table exists');

select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000000e1', 'role', 'authenticated')::text, true);
select set_config('role', 'authenticated', true);

select lives_ok(
  $$ insert into public.client_events
       (kind, trip_id, from_template, to_template, error, stack, app_version, device_model)
     values ('film_fallback', '30000000-0000-0000-0000-000000000001', 'sky_story', 'classic',
             'StateError: boom', '#0 main', '1.0.0+1', 'iPhone18,2') $$,
  'a signed-in user logs their own event (user_id defaults to theirs)'
);

select throws_ok(
  $$ insert into public.client_events (user_id, kind)
     values ('00000000-0000-0000-0000-0000000000e2', 'film_fallback') $$,
  '42501',
  null,
  'nobody logs an event as someone else'
);

select throws_ok(
  $$ select count(*) from public.client_events $$,
  '42501',
  null,
  'a signed-in user can read no events, not even their own'
);

select throws_ok(
  $$ update public.client_events set error = 'x' $$,
  '42501',
  null,
  'nor change them'
);

select throws_ok(
  $$ insert into public.client_events (kind) values ('something_else') $$,
  '23514',
  null,
  'only known kinds'
);

select set_config('role', 'anon', true);
select set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
select throws_ok(
  $$ insert into public.client_events (kind) values ('film_fallback') $$,
  '42501',
  null,
  'a signed-out caller logs nothing'
);

select set_config('role', 'postgres', true);
select is(
  (select count(*)::int from public.client_events
   where user_id = '00000000-0000-0000-0000-0000000000e1'
     and from_template = 'sky_story' and to_template = 'classic'),
  1,
  'the event is stored with its user'
);

select * from finish();
rollback;
