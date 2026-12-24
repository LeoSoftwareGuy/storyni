-- The director's daily budget and lock (#596) and the refund of a failed
-- run (#622). Run with `supabase test db` (local stack up).

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(16);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-0000000000d1', 'd1@test.local', '{}'),
  ('00000000-0000-0000-0000-0000000000d2', 'd2@test.local', '{}');

insert into public.trips (id, user_id, name, start_date, end_date)
values
  ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', 'One', date '2026-01-01', date '2026-01-03'),
  ('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000d1', 'Two', date '2026-02-01', date '2026-02-03');

-- The lock: a second claim while a run holds it is refused, counted or not,
-- and nothing is counted for it.
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24', 3, 12, true, 300),
  'ok', 'a first claim takes the lock and a refresh');
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24', 3, 12, true, 300),
  'locked', 'a second open while it runs is locked out');
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24', 3, 12, false, 300),
  'locked', 'a dev rerun waits for the lock too');
select is(
  (select count(*)::int from public.director_refreshes where trip_id = '30000000-0000-0000-0000-000000000001'),
  1, 'a locked-out claim counts nothing');

-- A failed run gives its refresh back; the lock is left to release.
select is(
  public.refund_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24'),
  true, 'a failed run gives its refresh back');
select is(
  (select count(*)::int from public.director_refreshes where trip_id = '30000000-0000-0000-0000-000000000001'),
  0, 'the refresh is gone');
select is(
  (select count(*)::int from public.director_locks where trip_id = '30000000-0000-0000-0000-000000000001'),
  1, 'the refund leaves the lock alone');
select is(
  public.refund_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24'),
  false, 'nothing left to give back: no other row is touched');

-- The memory's cap: 3 counted runs a day; refunded ones don't count.
do $$ begin perform public.release_director_lock('30000000-0000-0000-0000-000000000001'); end $$;
do $$
begin
  for i in 1..3 loop
    perform public.claim_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24', 3, 12, true, 300);
    perform public.release_director_lock('30000000-0000-0000-0000-000000000001');
  end loop;
end $$;
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24', 3, 12, true, 300),
  'memory_cap', 'the 4th counted run of the day is past the memory''s cap');
select is(
  (select count(*)::int from public.director_locks where trip_id = '30000000-0000-0000-0000-000000000001'),
  0, 'a capped claim frees the lock it took');

do $$ begin perform public.refund_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24'); end $$;
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24', 3, 12, true, 300),
  'ok', 'after a refund the memory has a refresh again');
do $$ begin perform public.release_director_lock('30000000-0000-0000-0000-000000000001'); end $$;

-- A refund is that memory's and that day's only.
insert into public.director_refreshes (trip_id, user_id, day)
values
  ('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24'),
  ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-23');
do $$ begin perform public.refund_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24'); end $$;
select is(
  (select count(*)::int from public.director_refreshes where trip_id = '30000000-0000-0000-0000-000000000002'),
  1, 'another memory''s refresh stays');
select is(
  (select count(*)::int from public.director_refreshes where day = date '2026-12-23'),
  1, 'another day''s refresh stays');

-- The user's cap: 12 a day across memories (here 2 for a short test).
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000d1', date '2026-12-25', 3, 2, true, 300),
  'ok', 'the user''s first refresh of the day');
do $$ begin perform public.release_director_lock('30000000-0000-0000-0000-000000000002'); end $$;
insert into public.director_refreshes (trip_id, user_id, day)
values ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-25');
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000d1', date '2026-12-25', 3, 2, true, 300),
  'user_cap', 'past the user''s cap, whichever memory');

-- Only the service role may call it.
select ok(
  has_function_privilege('service_role', 'public.refund_director_refresh(uuid, uuid, date)', 'execute')
    and not has_function_privilege('authenticated', 'public.refund_director_refresh(uuid, uuid, date)', 'execute')
    and not has_function_privilege('anon', 'public.refund_director_refresh(uuid, uuid, date)', 'execute'),
  'only the service role can give a refresh back');

select * from finish();
rollback;
