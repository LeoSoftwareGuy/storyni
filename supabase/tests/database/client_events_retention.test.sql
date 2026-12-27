-- client_events retention (#651): rows older than 90 days go nightly, and
-- every row goes with its account. Run with `supabase test db`.

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(6);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-0000000000f1', 'f1@test.local', '{}'),
  ('00000000-0000-0000-0000-0000000000f2', 'f2@test.local', '{}');

insert into public.client_events (user_id, kind, created_at)
values
  ('00000000-0000-0000-0000-0000000000f1', 'film_fallback', now() - interval '91 days'),
  ('00000000-0000-0000-0000-0000000000f1', 'film_fallback', now() - interval '89 days'),
  ('00000000-0000-0000-0000-0000000000f2', 'film_fallback', now());

select is(public.purge_old_client_events(), 1, 'one row is past 90 days');
select is(
  (select count(*)::int from public.client_events
   where user_id = '00000000-0000-0000-0000-0000000000f1'),
  1,
  'the 89-day-old row stays'
);

select is(
  (select count(*)::int from cron.job
   where jobname = 'client-events-retention'
     and schedule = '17 3 * * *'
     and command like '%purge_old_client_events%'),
  1,
  'the purge runs nightly'
);

delete from auth.users where id = '00000000-0000-0000-0000-0000000000f1';
select is(
  (select count(*)::int from public.client_events
   where user_id = '00000000-0000-0000-0000-0000000000f1'),
  0,
  'a deleted account takes its rows with it'
);
select is(
  (select count(*)::int from public.client_events),
  1,
  'other accounts keep theirs'
);

select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000000f2', 'role', 'authenticated')::text, true);
select set_config('role', 'authenticated', true);
select throws_ok(
  $$ select public.purge_old_client_events() $$,
  '42501',
  null,
  'users cannot run the purge'
);

select * from finish();
rollback;
