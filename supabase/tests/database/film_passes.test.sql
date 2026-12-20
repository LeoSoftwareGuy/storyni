-- Film passes (#600): ledger, unlocks, the first free film, Pro, caps.
-- Run with `supabase test db` (local stack up).

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(38);

-- Fixtures: two users (auth.users → profiles → entitlements by trigger).
insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-00000000000a', 'a@test.local', '{}'),
  ('00000000-0000-0000-0000-00000000000b', 'b@test.local', '{}');

create function pg_temp.act_as(uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  select set_config('role', 'authenticated', true);
$$;
create function pg_temp.as_admin() returns void language sql as $$
  select set_config('role', 'postgres', true);
$$;
create function pg_temp.trip(id uuid, owner uuid, with_film boolean) returns void language plpgsql as $$
begin
  insert into public.trips (id, user_id, name, start_date, end_date)
  values (id, owner, 'Memory', date '2026-01-01', date '2026-01-03');
  if with_film then
    insert into public.wrap_ups (trip_id, content) values (id, '{}'::jsonb);
  end if;
end;
$$;

-- Memories made before the switch-over are 'legacy' (the migration's
-- backfill ran on an empty table here, so check the rule on new data).
select is(
  (select count(*)::int from public.film_unlocks),
  0,
  'no unlocks before any memory'
);

-- Caps are gone: a 4th memory and a 41st photo insert fine.
select pg_temp.trip(('10000000-0000-0000-0000-00000000000' || n)::uuid,
  '00000000-0000-0000-0000-00000000000a', true)
from generate_series(1, 4) n;
select is(
  (select count(*)::int from public.trips where user_id = '00000000-0000-0000-0000-00000000000a'),
  4,
  'no 3-memory cap'
);
select has_trigger('public', 'photos', 'photos_enforce_limits', 'photo ceiling trigger stays');
select hasnt_trigger('public', 'trips', 'trips_enforce_free_tier_limit', 'memory cap trigger gone');
select doesnt_match(
  pg_get_functiondef('public.enforce_photo_limits()'::regprocedure),
  'TRV02',
  'no 40-photo cap'
);

-- A memory without a film can't be started or unlocked (a dimmed Film
-- button never claims anything).
select pg_temp.trip('10000000-0000-0000-0000-000000000009', '00000000-0000-0000-0000-00000000000a', false);
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select throws_ok(
  $$ select public.start_film('10000000-0000-0000-0000-000000000009') $$,
  'TRV06', null, 'start_film refuses a memory with no film'
);
select throws_ok(
  $$ select public.unlock_film('10000000-0000-0000-0000-000000000009') $$,
  'TRV06', null, 'unlock_film refuses a memory with no film'
);

-- Someone else's memory: 42501.
select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
select throws_ok(
  $$ select public.start_film('10000000-0000-0000-0000-000000000001') $$,
  '42501', null, 'start_film refuses another user''s memory'
);
select throws_ok(
  $$ select public.film_access('10000000-0000-0000-0000-000000000001') $$,
  '42501', null, 'film_access refuses another user''s memory'
);

-- First free film: the first memory whose film plays.
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select is(
  public.film_access('10000000-0000-0000-0000-000000000002') ->> 'access',
  'preview',
  'before any play, a film is a preview'
);
select is(
  (public.film_plan() ->> 'first_film_used')::boolean,
  false,
  'first film unused'
);
select is(
  public.start_film('10000000-0000-0000-0000-000000000002') ->> 'unlocked_by',
  'first',
  'the first film played is the free one'
);
select is(
  (public.film_plan() ->> 'first_film_used')::boolean,
  true,
  'first film now used'
);
select is(
  public.start_film('10000000-0000-0000-0000-000000000003') ->> 'access',
  'preview',
  'the second film played is a preview'
);
select is(
  public.start_film('10000000-0000-0000-0000-000000000002') ->> 'unlocked_by',
  'first',
  'playing the free film again changes nothing'
);

-- Deleting the free film's memory never re-grants it.
select pg_temp.as_admin();
delete from public.trips where id = '10000000-0000-0000-0000-000000000002';
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select is(
  public.start_film('10000000-0000-0000-0000-000000000003') ->> 'access',
  'preview',
  'no second free film after deleting the first'
);

-- Unlock without passes: TRV05, nothing changes.
select throws_ok(
  $$ select public.unlock_film('10000000-0000-0000-0000-000000000003') $$,
  'TRV05', null, 'no pass, no Pro → TRV05'
);
select is((public.film_plan() ->> 'passes')::int, 0, 'still 0 passes');

-- Clients can't write the ledger, unlocks or credits.
select throws_ok(
  $$ insert into public.film_pass_ledger (user_id, delta, reason, source_key)
     values ('00000000-0000-0000-0000-00000000000a', 5, 'grant', 'x') $$,
  '42501', null, 'a client can''t credit itself'
);
select throws_ok(
  $$ insert into public.film_unlocks (trip_id, user_id, unlocked_by)
     values ('10000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-00000000000a', 'pass') $$,
  '42501', null, 'a client can''t unlock directly'
);
select throws_ok(
  $$ select public.credit_film_passes('00000000-0000-0000-0000-00000000000a', 3, 'p', 'APP_STORE', 't') $$,
  '42501', null, 'a client can''t call credit_film_passes'
);

-- Purchases (service role): idempotent per (store, transaction).
select pg_temp.as_admin();
select is(
  public.credit_film_passes('00000000-0000-0000-0000-00000000000a', 3, 'storyni_film_pass_3', 'APP_STORE', 'txn-1'),
  true, 'a 3-pack credits'
);
select is(
  public.credit_film_passes('00000000-0000-0000-0000-00000000000a', 3, 'storyni_film_pass_3', 'APP_STORE', 'txn-1'),
  false, 'the same transaction twice credits once'
);
select is(public.film_pass_balance('00000000-0000-0000-0000-00000000000a'), 3, 'balance 3');

-- Spend: one pass, one unlock, atomically; a second tap spends nothing.
select pg_temp.act_as('00000000-0000-0000-0000-00000000000a');
select is(
  public.unlock_film('10000000-0000-0000-0000-000000000003') ->> 'unlocked_by',
  'pass', 'unlock with a pass'
);
select is(
  (public.unlock_film('10000000-0000-0000-0000-000000000003') ->> 'passes')::int,
  2, 'a second tap on the same film spends nothing'
);
select is(
  public.film_access('10000000-0000-0000-0000-000000000003') ->> 'access',
  'full', 'the unlocked film is full'
);

-- Ledger arithmetic with a refund and its reversal.
select pg_temp.as_admin();
select is(
  public.refund_film_passes('00000000-0000-0000-0000-00000000000a', 3, 'storyni_film_pass_3', 'APP_STORE', 'txn-1', false),
  true, 'a refund debits'
);
select is(
  public.refund_film_passes('00000000-0000-0000-0000-00000000000a', 3, 'storyni_film_pass_3', 'APP_STORE', 'txn-1', false),
  false, 'the same refund twice debits once'
);
select is(public.film_pass_balance('00000000-0000-0000-0000-00000000000a'), -1, 'balance 3 − 1 − 3 = −1');
select is(
  (select unlocked_by from public.film_unlocks where trip_id = '10000000-0000-0000-0000-000000000003'),
  'pass', 'a refund never takes an unlock back'
);
select is(
  public.refund_film_passes('00000000-0000-0000-0000-00000000000a', 3, 'storyni_film_pass_3', 'APP_STORE', 'txn-1', true),
  true, 'a reversed refund credits back'
);
select is(public.film_pass_balance('00000000-0000-0000-0000-00000000000a'), 2, 'balance back to 2');
select is(
  public.refund_film_passes('00000000-0000-0000-0000-00000000000a', 1, 'storyni_film_pass_1', 'APP_STORE', 'unknown', false),
  false, 'a refund of an unknown purchase does nothing'
);

-- The ledger is append-only.
select throws_ok(
  $$ update public.film_pass_ledger set delta = 99 $$,
  null, null, 'ledger rows are never updated'
);

-- Pro: memories opened or created during Pro stay full after it ends.
update public.entitlements set tier = 'pro', expires_at = now() + interval '1 day'
where user_id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.trip('20000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000b', true);
select pg_temp.trip('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-00000000000b', true);
-- Created before Pro, opened during it:
update public.entitlements set tier = 'free' where user_id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.trip('20000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-00000000000b', true);
update public.entitlements set tier = 'pro' where user_id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
select is(
  public.unlock_film('20000000-0000-0000-0000-000000000003') ->> 'unlocked_by',
  'pro', 'Pro unlocks without a pass'
);
select pg_temp.as_admin();
update public.entitlements set tier = 'free', expires_at = now() - interval '1 minute', pro_ended_at = now()
where user_id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.act_as('00000000-0000-0000-0000-00000000000b');
select is(
  public.film_access('20000000-0000-0000-0000-000000000001') ->> 'access',
  'full', 'a memory created during Pro stays full after it ends'
);
select is(
  public.film_access('20000000-0000-0000-0000-000000000003') ->> 'access',
  'full', 'a film unlocked during Pro stays full after it ends'
);

select * from finish();
rollback;
