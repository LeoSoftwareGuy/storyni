-- Film refresh rules (#596, docs/film-refresh-rules.md): the director's
-- (AI's) daily budget and its lock.
--
-- director_refreshes: one row per counted AI refresh of a draft film, on
-- the user's local day. At most 3 a memory and 12 a user a day (the caps
-- come from generate_wrap_up's film_refresh_limits.json, passed in). Dev
-- Plan inspector re-runs are not counted.
--
-- director_locks: one row while a director run is under way for a memory,
-- so two opens at the same moment don't both call the AI. A lock past its
-- locked_until (a crashed run) is taken over.
--
-- claim_director_refresh takes the lock and, for a counted refresh, checks
-- and records the budget in one transaction: 'ok', 'locked', 'memory_cap'
-- or 'user_cap'. release_director_lock frees the lock after the run.
--
-- Written and called only by generate_wrap_up's service-role client. The
-- owner can read their own refreshes, never write them; nobody else sees
-- the locks.
--
-- Down/revert notes: `drop function public.release_director_lock(uuid);
-- drop function public.claim_director_refresh(uuid, uuid, date, int, int,
-- boolean, int); drop table public.director_locks; drop table
-- public.director_refreshes;`

create table public.director_refreshes (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  created_at timestamptz not null default now()
);

create index director_refreshes_trip_day_idx
  on public.director_refreshes (trip_id, day);
create index director_refreshes_user_day_idx
  on public.director_refreshes (user_id, day);

alter table public.director_refreshes enable row level security;

create policy "director_refreshes_select_own" on public.director_refreshes
for select to authenticated
using (user_id = auth.uid());

-- No insert/update/delete policy or grant for authenticated: rows come only
-- from generate_wrap_up. Auto-expose is disabled, so grants are explicit.
grant select on public.director_refreshes to authenticated;
grant select, insert, delete on public.director_refreshes to service_role;

create table public.director_locks (
  trip_id uuid primary key references public.trips (id) on delete cascade,
  locked_until timestamptz not null
);

alter table public.director_locks enable row level security;

-- No policy for authenticated: deny all. Only the service role uses it.
grant select, insert, update, delete on public.director_locks to service_role;

create function public.claim_director_refresh(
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
  where trip_id = p_trip_id and day = p_day;
  if v_memory >= p_memory_cap then
    delete from public.director_locks where trip_id = p_trip_id;
    return 'memory_cap';
  end if;

  select count(*) into v_user from public.director_refreshes
  where user_id = p_user_id and day = p_day;
  if v_user >= p_user_cap then
    delete from public.director_locks where trip_id = p_trip_id;
    return 'user_cap';
  end if;

  insert into public.director_refreshes (trip_id, user_id, day)
  values (p_trip_id, p_user_id, p_day);
  return 'ok';
end;
$$;

create function public.release_director_lock(p_trip_id uuid) returns void
language sql
set search_path = ''
as $$
  delete from public.director_locks where trip_id = p_trip_id;
$$;

revoke all on function public.claim_director_refresh(
  uuid, uuid, date, int, int, boolean, int
) from public, anon, authenticated;
revoke all on function public.release_director_lock(uuid)
  from public, anon, authenticated;
grant execute on function public.claim_director_refresh(
  uuid, uuid, date, int, int, boolean, int
) to service_role;
grant execute on function public.release_director_lock(uuid)
  to service_role;
