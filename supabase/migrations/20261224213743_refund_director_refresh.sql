-- A failed director (AI) run gives its refresh back, at most 3 times a
-- memory a day (#622; Leo, #618 / #623).
--
-- claim_director_refresh (20261219120000) records a counted refresh before
-- the AI runs, in the same transaction as the lock, so two opens can never
-- both take the last one. When that run then fails (it threw, no AI call
-- gave the film any picks, or too few photos were analysed to plan),
-- generate_wrap_up calls refund_director_refresh: it marks that memory's
-- newest refresh for that user and day as refunded, and refunded rows no
-- longer count toward the caps. A memory gets at most p_refund_cap
-- refunds a day (3, generate_wrap_up's film_refresh_limits.json); past
-- that a failed run counts like any other, so a memory stuck failing
-- can't spend AI on every edit. The lock is untouched (released by
-- release_director_lock as before), and a failed limits check still fails
-- closed in the function. Returns whether the refresh was given back.
--
-- Rows are marked, not deleted, so the day's refunds can be counted.
-- Service role only, like the claim.
--
-- Down/revert notes: `drop function public.refund_director_refresh(uuid,
-- uuid, date, int);`, restore claim_director_refresh from
-- 20261219120000, `revoke update on public.director_refreshes from
-- service_role; alter table public.director_refreshes drop column
-- refunded_at;`

alter table public.director_refreshes
  add column refunded_at timestamptz;

grant update on public.director_refreshes to service_role;

-- The same claim, counting only refreshes that weren't given back.
create or replace function public.claim_director_refresh(
  p_trip_id uuid,
  p_user_id uuid,
  p_day date,
  p_memory_cap int,
  p_user_cap int,
  p_counted boolean,
  p_lock_seconds int
) returns text
language plpgsql
set search_path = ''
as $$
declare
  v_claimed uuid;
  v_memory int;
  v_user int;
begin
  -- The lock: a new row, or one whose run is long over.
  insert into public.director_locks as l (trip_id, locked_until)
  values (p_trip_id, now() + make_interval(secs => p_lock_seconds))
  on conflict (trip_id) do update
    set locked_until = excluded.locked_until
    where l.locked_until < now()
  returning l.trip_id into v_claimed;
  if v_claimed is null then
    return 'locked';
  end if;

  if not p_counted then
    return 'ok';
  end if;

  -- One user's claims in turn, so two memories can't both take the 12th.
  perform pg_advisory_xact_lock(hashtext('director_refresh:' || p_user_id::text));

  select count(*) into v_memory from public.director_refreshes
  where trip_id = p_trip_id and day = p_day and refunded_at is null;
  if v_memory >= p_memory_cap then
    delete from public.director_locks where trip_id = p_trip_id;
    return 'memory_cap';
  end if;

  select count(*) into v_user from public.director_refreshes
  where user_id = p_user_id and day = p_day and refunded_at is null;
  if v_user >= p_user_cap then
    delete from public.director_locks where trip_id = p_trip_id;
    return 'user_cap';
  end if;

  insert into public.director_refreshes (trip_id, user_id, day)
  values (p_trip_id, p_user_id, p_day);
  return 'ok';
end;
$$;

create function public.refund_director_refresh(
  p_trip_id uuid,
  p_user_id uuid,
  p_day date,
  p_refund_cap int
) returns boolean
language plpgsql
set search_path = ''
as $$
declare
  v_refunds int;
  v_refunded uuid;
begin
  -- The same per-user order as the claim, so a refund and a claim of the
  -- same user never interleave.
  perform pg_advisory_xact_lock(hashtext('director_refresh:' || p_user_id::text));

  select count(*) into v_refunds from public.director_refreshes
  where trip_id = p_trip_id and day = p_day and refunded_at is not null;
  if v_refunds >= p_refund_cap then
    return false;
  end if;

  update public.director_refreshes set refunded_at = now()
  where id = (
    select id from public.director_refreshes
    where trip_id = p_trip_id and user_id = p_user_id and day = p_day
      and refunded_at is null
    order by created_at desc, id desc
    limit 1
  )
  returning id into v_refunded;
  return v_refunded is not null;
end;
$$;

revoke all on function public.refund_director_refresh(uuid, uuid, date, int)
  from public, anon, authenticated;
grant execute on function public.refund_director_refresh(uuid, uuid, date, int)
  to service_role;
