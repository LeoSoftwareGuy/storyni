-- The director's daily budget and lock (#596) and the refund of a failed
-- run, at most 3 a memory a day (#622). Run with `supabase test db`
-- (local stack up).

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(19);

insert into auth.users (id, email, raw_user_meta_data)
values ('00000000-0000-0000-0000-0000000000d1', 'd1@test.local', '{}');

insert into public.trips (id, user_id, name, start_date, end_date)
values
  ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', 'One', date '2026-01-01', date '2026-01-03'),
  ('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000d1', 'Two', date '2026-02-01', date '2026-02-03');

-- Helpers for this test: a counted claim (caps 3 / user_cap), a refund
-- (cap 3), and a memory's counted refreshes on a day.
create function pg_temp.claim(t uuid, d date, user_cap int default 12) returns text
language sql as $$
  select public.claim_director_refresh(t, '00000000-0000-0000-0000-0000000000d1', d, 3, user_cap, true, 300)
$$;
create function pg_temp.refund(t uuid, d date) returns boolean
language sql as $$
  select public.refund_director_refresh(t, '00000000-0000-0000-0000-0000000000d1', d, 3)
$$;
create function pg_temp.counted(t uuid, d date) returns int
language sql as $$
  select count(*)::int from public.director_refreshes
  where trip_id = t and day = d and refunded_at is null
$$;

-- The lock: a second claim while a run holds it is refused, counted or
-- not, and nothing is counted for it.
select is(pg_temp.claim('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  'ok', 'a first claim takes the lock and a refresh');
select is(pg_temp.claim('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  'locked', 'a second open while it runs is locked out');
select is(
  public.claim_director_refresh('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24', 3, 12, false, 300),
  'locked', 'a dev rerun waits for the lock too');
select is(pg_temp.counted('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  1, 'a locked-out claim counts nothing');

-- A failed run gives its refresh back; the lock is left to release.
select is(pg_temp.refund('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  true, 'a failed run gives its refresh back (1st refund of the day)');
select is(pg_temp.counted('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  0, 'a refunded refresh no longer counts');
select is(
  (select count(*)::int from public.director_locks where trip_id = '30000000-0000-0000-0000-000000000001'),
  1, 'the refund leaves the lock alone');
select is(pg_temp.refund('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  false, 'nothing counted left to give back');

-- The memory's cap: 3 counted runs a day; refunded ones don't count.
do $$
begin
  perform public.release_director_lock('30000000-0000-0000-0000-000000000001');
  for i in 1..3 loop
    perform pg_temp.claim('30000000-0000-0000-0000-000000000001', date '2026-12-24');
    perform public.release_director_lock('30000000-0000-0000-0000-000000000001');
  end loop;
end $$;
select is(pg_temp.claim('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  'memory_cap', 'the 4th counted run of the day is past the memory''s cap');
select is(
  (select count(*)::int from public.director_locks where trip_id = '30000000-0000-0000-0000-000000000001'),
  0, 'a capped claim frees the lock it took');
select is(pg_temp.refund('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  true, 'the 2nd failed run of the day is refunded');
select is(pg_temp.claim('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  'ok', 'after a refund the memory has a refresh again');

-- At most 3 refunds a memory a day: after that a failed run counts.
do $$ begin perform public.release_director_lock('30000000-0000-0000-0000-000000000001'); end $$;
select is(pg_temp.refund('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  true, 'the 3rd failed run of the day is refunded');
select is(pg_temp.refund('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  false, 'the 4th failed run of the day is not');
select is(pg_temp.counted('30000000-0000-0000-0000-000000000001', date '2026-12-24'),
  2, 'it stays counted toward the caps');

-- The limit is that memory's and that day's only.
insert into public.director_refreshes (trip_id, user_id, day)
values
  ('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000d1', date '2026-12-24'),
  ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-25');
select is(pg_temp.refund('30000000-0000-0000-0000-000000000002', date '2026-12-24'),
  true, 'another memory has its own 3 refunds');
select is(pg_temp.refund('30000000-0000-0000-0000-000000000001', date '2026-12-25'),
  true, 'the next day starts over');

-- The user's cap counts only refreshes that weren't given back.
insert into public.director_refreshes (trip_id, user_id, day)
values ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000d1', date '2026-12-26');
select is(pg_temp.claim('30000000-0000-0000-0000-000000000002', date '2026-12-26', 1),
  'user_cap', 'past the user''s cap, whichever memory');

-- Only the service role may give a refresh back.
select ok(
  has_function_privilege('service_role', 'public.refund_director_refresh(uuid, uuid, date, integer)', 'execute')
    and not has_function_privilege('authenticated', 'public.refund_director_refresh(uuid, uuid, date, integer)', 'execute')
    and not has_function_privilege('anon', 'public.refund_director_refresh(uuid, uuid, date, integer)', 'execute'),
  'only the service role can give a refresh back');

select * from finish();
rollback;
