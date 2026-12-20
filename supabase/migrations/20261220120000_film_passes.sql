-- Film passes (#600, docs/pricing-model.md, docs/design/film-passes/).
--
-- The journal is free and unlimited; the film is what's unlocked. This
-- migration:
--
-- 1. drops the free plan's caps: 3 memories (TRV01) and 40 photos a memory
--    (TRV02). The 2,000-photo technical ceiling (TRV03) stays;
-- 2. film_unlocks: one row per memory whose film is full, and how it got
--    there ('first' free film, a 'pass', 'pro', or 'legacy' for memories
--    that existed before this migration). An unlock is permanent: Pro
--    ending never removes one;
-- 3. film_pass_ledger: the pass balance as an append-only ledger
--    (purchases +n, spends -1, refunds -n). The balance is sum(delta).
--    Rows are never updated or deleted (except by account deletion's
--    cascade). source_key makes every credit and spend idempotent:
--    'purchase:<store>:<transaction>', 'refund:…', 'refund_reversed:…',
--    'spend:<trip_id>' (one spend per memory, ever);
-- 4. entitlements gains the first free film (granted once per account,
--    never re-granted, even if that memory is deleted), when Pro ended,
--    and the newest RevenueCat event applied (so an old event arriving
--    late never overwrites a newer state);
-- 5. revenuecat_events: webhook event ids already handled, so the same
--    delivery twice changes nothing;
-- 6. RPCs: unlock_film (atomic: Pro or one pass, and the unlock, in one
--    transaction), start_film (the player calls it when a film starts
--    playing: grants the first free film or records Pro), film_access and
--    film_plan (read), credit_film_passes / refund_film_passes (service
--    role: the webhook and sync_entitlement).
--
-- Everything is store-agnostic: the store is a column, products map to a
-- pass count in credit_film_passes' caller (iOS only for now; Play later
-- through RevenueCat, Leo #600).
--
-- Custom SQLSTATEs (the client branches on the code, never the message):
--   TRV05 — no Film pass left and no Pro (unlock_film)
--   TRV06 — the memory has no film yet (unlock_film, start_film)
--
-- Down/revert notes: drop the functions below, `drop trigger
-- trips_record_pro_unlock on public.trips; drop table
-- public.revenuecat_events, public.film_pass_ledger, public.film_unlocks;
-- alter table public.entitlements drop column first_film_trip_id, drop
-- column first_film_at, drop column pro_ended_at, drop column
-- last_event_at;` and re-create the TRV01/TRV02 triggers from
-- 20260922145629 (not recommended: there must never be a state with
-- neither model).

-- 1. The free plan's caps -------------------------------------------------

drop trigger if exists trips_enforce_free_tier_limit on public.trips;
drop function if exists public.enforce_trip_free_tier_limit();

-- Same trigger, only the technical ceiling left.
create or replace function public.enforce_photo_limits()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  existing_count integer;
begin
  select count(*) into existing_count
  from public.photos
  where trip_id = new.trip_id;

  if existing_count >= 2000 then
    raise exception using
      errcode = 'TRV03',
      message = 'This memory has reached its photo limit. Start a new memory to keep going.';
  end if;

  return new;
end;
$$;

-- 2. film_unlocks -----------------------------------------------------------

create table public.film_unlocks (
  trip_id uuid primary key references public.trips (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  unlocked_by text not null
    check (unlocked_by in ('first', 'pass', 'pro', 'legacy')),
  created_at timestamptz not null default now()
);

create index film_unlocks_user_idx on public.film_unlocks (user_id);

alter table public.film_unlocks enable row level security;

-- The owner reads their own unlocks. No write policy: rows come only from
-- the security-definer functions below.
create policy "film_unlocks_select_own" on public.film_unlocks
for select to authenticated
using (user_id = auth.uid());

grant select on public.film_unlocks to authenticated;
grant select, insert on public.film_unlocks to service_role;

-- 3. film_pass_ledger -------------------------------------------------------

create table public.film_pass_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  delta integer not null check (delta <> 0),
  reason text not null
    check (reason in ('purchase', 'spend', 'refund', 'refund_reversed', 'grant')),
  -- The store product (purchases and refunds), e.g. storyni_film_pass_3.
  product_id text,
  -- APP_STORE, PLAY_STORE… as RevenueCat names it (purchases and refunds).
  store text,
  -- The memory a spend unlocked. No foreign key: the ledger keeps its
  -- history when the memory is deleted.
  trip_id uuid,
  source_key text not null unique,
  created_at timestamptz not null default now(),
  constraint film_pass_ledger_spend_shape check (
    (reason = 'spend') = (delta = -1 and trip_id is not null)
  )
);

create index film_pass_ledger_user_idx on public.film_pass_ledger (user_id);

alter table public.film_pass_ledger enable row level security;

create policy "film_pass_ledger_select_own" on public.film_pass_ledger
for select to authenticated
using (user_id = auth.uid());

-- Append-only: nobody gets update or delete. Account deletion's cascade
-- still removes a user's rows (referential actions don't need grants).
grant select on public.film_pass_ledger to authenticated;
grant select, insert on public.film_pass_ledger to service_role;

create function public.film_pass_ledger_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'film_pass_ledger rows are never updated';
end;
$$;

create trigger film_pass_ledger_no_update
before update on public.film_pass_ledger
for each row execute function public.film_pass_ledger_immutable();

-- 4. entitlements -----------------------------------------------------------

alter table public.entitlements
  -- The memory that got the first free film. No foreign key: it stays
  -- set (and the grant used) when that memory is deleted.
  add column first_film_trip_id uuid,
  -- When the first free film was granted; not null = used.
  add column first_film_at timestamptz,
  -- When Pro last ended (the Profile's "Pro ended {date}").
  add column pro_ended_at timestamptz,
  -- The newest RevenueCat event applied to tier / expires_at.
  add column last_event_at timestamptz;

-- 5. revenuecat_events ------------------------------------------------------

create table public.revenuecat_events (
  id text primary key,
  type text not null,
  app_user_id text,
  received_at timestamptz not null default now()
);

alter table public.revenuecat_events enable row level security;

-- No policy: only the webhook (service role) reads and writes it.
grant select, insert on public.revenuecat_events to service_role;

-- 6. Functions --------------------------------------------------------------

-- The pass balance: credits minus spends and refunds. May be negative after
-- a refund of passes already spent (unlocks are never taken back).
create function public.film_pass_balance(check_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(delta), 0)::integer
  from public.film_pass_ledger
  where user_id = check_user_id;
$$;

-- What the app needs about one memory's film.
create function public.film_access_for(p_user_id uuid, p_trip_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'access',
      case when u.trip_id is not null or public.is_pro(p_user_id)
        then 'full' else 'preview' end,
    'unlocked_by', u.unlocked_by,
    'passes', public.film_pass_balance(p_user_id),
    'pro_active', public.is_pro(p_user_id)
  )
  from (select 1) one
  left join public.film_unlocks u on u.trip_id = p_trip_id;
$$;

-- The caller's own memory, else 42501 (also for a memory that doesn't
-- exist: no difference is shown).
create function public.assert_own_trip(p_trip_id uuid)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null or not exists (
    select 1 from public.trips where id = p_trip_id and user_id = v_user
  ) then
    raise exception using errcode = '42501', message = 'not your memory';
  end if;
  return v_user;
end;
$$;

create function public.trip_has_film(p_trip_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.wrap_ups
    where trip_id = p_trip_id and content is not null
  );
$$;

-- film_access(trip): read only.
create function public.film_access(p_trip_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := public.assert_own_trip(p_trip_id);
begin
  return public.film_access_for(v_user, p_trip_id);
end;
$$;

-- start_film(trip): the player calls it when a film starts playing (the
-- Film button was active, so the memory met the film minimum and a film
-- was built). A memory without a film is refused, so a dimmed Film button
-- can never claim anything.
--   already unlocked → nothing;
--   Pro active → records 'pro' (stays full after Pro ends);
--   first free film unused → grants it to this memory, once per account;
--   else → nothing: the film plays as a preview.
create function public.start_film(p_trip_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := public.assert_own_trip(p_trip_id);
  v_first timestamptz;
begin
  if not public.trip_has_film(p_trip_id) then
    raise exception using errcode = 'TRV06', message = 'this memory has no film yet';
  end if;

  -- One user's grants and spends in turn.
  perform pg_advisory_xact_lock(hashtext('film_unlock:' || v_user::text));

  if exists (select 1 from public.film_unlocks where trip_id = p_trip_id) then
    return public.film_access_for(v_user, p_trip_id);
  end if;

  if public.is_pro(v_user) then
    insert into public.film_unlocks (trip_id, user_id, unlocked_by)
    values (p_trip_id, v_user, 'pro');
    return public.film_access_for(v_user, p_trip_id);
  end if;

  select first_film_at into v_first
  from public.entitlements where user_id = v_user
  for update;

  if found and v_first is null then
    update public.entitlements
      set first_film_trip_id = p_trip_id, first_film_at = now()
      where user_id = v_user;
    insert into public.film_unlocks (trip_id, user_id, unlocked_by)
    values (p_trip_id, v_user, 'first');
  end if;

  return public.film_access_for(v_user, p_trip_id);
end;
$$;

-- unlock_film(trip): the user tapped "Use 1 Film pass" (or bought one from
-- the preview). Atomic: with Pro it records 'pro'; else it spends one pass
-- and records 'pass' in the same transaction, or raises TRV05 and changes
-- nothing. A memory already unlocked returns as it is, so a double tap or
-- a retried call never spends twice (also guarded by the unique
-- 'spend:<trip>' source_key).
create function public.unlock_film(p_trip_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := public.assert_own_trip(p_trip_id);
begin
  if not public.trip_has_film(p_trip_id) then
    raise exception using errcode = 'TRV06', message = 'this memory has no film yet';
  end if;

  perform pg_advisory_xact_lock(hashtext('film_unlock:' || v_user::text));

  if exists (select 1 from public.film_unlocks where trip_id = p_trip_id) then
    return public.film_access_for(v_user, p_trip_id);
  end if;

  if public.is_pro(v_user) then
    insert into public.film_unlocks (trip_id, user_id, unlocked_by)
    values (p_trip_id, v_user, 'pro');
    return public.film_access_for(v_user, p_trip_id);
  end if;

  if public.film_pass_balance(v_user) < 1 then
    raise exception using errcode = 'TRV05', message = 'no Film pass left';
  end if;

  insert into public.film_pass_ledger (user_id, delta, reason, trip_id, source_key)
  values (v_user, -1, 'spend', p_trip_id, 'spend:' || p_trip_id::text);
  insert into public.film_unlocks (trip_id, user_id, unlocked_by)
  values (p_trip_id, v_user, 'pass');

  return public.film_access_for(v_user, p_trip_id);
end;
$$;

-- film_plan(): the Profile's "Your plan" card.
create function public.film_plan()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_ent public.entitlements;
begin
  if v_user is null then
    raise exception using errcode = '42501', message = 'not signed in';
  end if;
  select * into v_ent from public.entitlements where user_id = v_user;
  return jsonb_build_object(
    'passes', public.film_pass_balance(v_user),
    'pro_active', public.is_pro(v_user),
    'pro_expires_at', case when public.is_pro(v_user) then v_ent.expires_at end,
    'pro_ended_at', v_ent.pro_ended_at,
    'first_film_used', v_ent.first_film_at is not null
  );
end;
$$;

-- credit_film_passes: a store purchase of passes (service role only). The
-- same (store, transaction) twice credits once; returns whether it
-- credited. The user must exist (a stray RevenueCat id is refused).
create function public.credit_film_passes(
  p_user_id uuid,
  p_passes integer,
  p_product_id text,
  p_store text,
  p_transaction_id text
) returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if p_passes < 1 then
    raise exception 'p_passes must be positive';
  end if;
  insert into public.film_pass_ledger
    (user_id, delta, reason, product_id, store, source_key)
  values (
    p_user_id, p_passes, 'purchase', p_product_id, p_store,
    'purchase:' || coalesce(p_store, '') || ':' || p_transaction_id
  )
  on conflict (source_key) do nothing
  returning id into v_id;
  return v_id is not null;
end;
$$;

-- refund_film_passes: a store refund of passes (-n), or a reversed refund
-- (+n, p_reversed). Each once per transaction. A refund only follows a
-- credited purchase; unlocks made with the passes stay.
create function public.refund_film_passes(
  p_user_id uuid,
  p_passes integer,
  p_product_id text,
  p_store text,
  p_transaction_id text,
  p_reversed boolean
) returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text := coalesce(p_store, '') || ':' || p_transaction_id;
  v_id uuid;
begin
  if p_passes < 1 then
    raise exception 'p_passes must be positive';
  end if;
  if not exists (
    select 1 from public.film_pass_ledger where source_key = 'purchase:' || v_key
  ) then
    return false;
  end if;
  if p_reversed and not exists (
    select 1 from public.film_pass_ledger where source_key = 'refund:' || v_key
  ) then
    return false;
  end if;
  insert into public.film_pass_ledger
    (user_id, delta, reason, product_id, store, source_key)
  values (
    p_user_id,
    case when p_reversed then p_passes else -p_passes end,
    case when p_reversed then 'refund_reversed' else 'refund' end,
    p_product_id, p_store,
    case when p_reversed then 'refund_reversed:' else 'refund:' end || v_key
  )
  on conflict (source_key) do nothing
  returning id into v_id;
  return v_id is not null;
end;
$$;

-- apply_pro_event: a RevenueCat Pro event (service role only), applied
-- only when it's newer than the last one applied, so a late, older
-- delivery never overwrites a newer state.
--   'access'  → tier pro until p_expires_at;
--   'expired' → tier free, pro_ended_at = when it ended;
--   'info'    → expires_at only (a cancellation: access runs to expiry).
-- Returns whether it was applied (false: older event, or no such user).
create function public.apply_pro_event(
  p_user_id uuid,
  p_kind text,
  p_expires_at timestamptz,
  p_event_at timestamptz
) returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if p_kind not in ('access', 'expired', 'info') then
    raise exception 'unknown pro event kind: %', p_kind;
  end if;
  update public.entitlements e set
    tier = case p_kind
      when 'access' then 'pro'
      when 'expired' then 'free'
      else e.tier end,
    expires_at = p_expires_at,
    pro_ended_at = case when p_kind = 'expired'
      then coalesce(p_expires_at, p_event_at) else e.pro_ended_at end,
    revenuecat_customer_id = p_user_id::text,
    last_event_at = p_event_at
  where e.user_id = p_user_id
    and (e.last_event_at is null or e.last_event_at <= p_event_at)
  returning e.user_id into v_id;
  return v_id is not null;
end;
$$;

revoke all on function public.apply_pro_event(uuid, text, timestamptz, timestamptz)
  from public, anon, authenticated;
grant execute on function public.apply_pro_event(uuid, text, timestamptz, timestamptz)
  to service_role;

-- A memory created while Pro is active is unlocked for good (spec §2).
create function public.record_pro_unlock()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.is_pro(new.user_id) then
    insert into public.film_unlocks (trip_id, user_id, unlocked_by)
    values (new.id, new.user_id, 'pro')
    on conflict (trip_id) do nothing;
  end if;
  return new;
end;
$$;

create trigger trips_record_pro_unlock
after insert on public.trips
for each row execute function public.record_pro_unlock();

-- Grants: the app calls the user-facing four; helpers and credits are not
-- reachable by clients.
revoke all on function public.film_pass_balance(uuid) from public, anon, authenticated;
revoke all on function public.film_access_for(uuid, uuid) from public, anon, authenticated;
revoke all on function public.assert_own_trip(uuid) from public, anon, authenticated;
revoke all on function public.trip_has_film(uuid) from public, anon, authenticated;
revoke all on function public.film_access(uuid) from public, anon;
revoke all on function public.start_film(uuid) from public, anon;
revoke all on function public.unlock_film(uuid) from public, anon;
revoke all on function public.film_plan() from public, anon;
revoke all on function public.credit_film_passes(uuid, integer, text, text, text)
  from public, anon, authenticated;
revoke all on function public.refund_film_passes(uuid, integer, text, text, text, boolean)
  from public, anon, authenticated;
revoke all on function public.film_pass_ledger_immutable() from public, anon, authenticated;
revoke all on function public.record_pro_unlock() from public, anon, authenticated;

grant execute on function public.film_access(uuid) to authenticated;
grant execute on function public.start_film(uuid) to authenticated;
grant execute on function public.unlock_film(uuid) to authenticated;
grant execute on function public.film_plan() to authenticated;
grant execute on function public.film_pass_balance(uuid) to service_role;
grant execute on function public.film_access_for(uuid, uuid) to service_role;
grant execute on function public.credit_film_passes(uuid, integer, text, text, text)
  to service_role;
grant execute on function public.refund_film_passes(uuid, integer, text, text, text, boolean)
  to service_role;

-- 7. Existing data ----------------------------------------------------------

-- Every memory that exists now is unlocked (only Leo and testers so far).
insert into public.film_unlocks (trip_id, user_id, unlocked_by)
select id, user_id, 'legacy' from public.trips
on conflict (trip_id) do nothing;

-- And an account that has a memory has used its first free film.
update public.entitlements e
  set first_film_at = now()
  where e.first_film_at is null
    and exists (select 1 from public.trips t where t.user_id = e.user_id);
