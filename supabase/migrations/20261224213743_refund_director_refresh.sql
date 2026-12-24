-- A failed director (AI) run gives its refresh back (#622; Leo, #618).
--
-- claim_director_refresh (20261219120000) records a counted refresh before
-- the AI runs, in the same transaction as the lock, so two opens can never
-- both take the last one. When that run then fails (it throws, or no AI
-- call gave the film any picks), generate_wrap_up calls
-- refund_director_refresh: it deletes one of that memory's refreshes for
-- that user and day, the newest. The lock is untouched (released by
-- release_director_lock as before), and a failed limits check still fails
-- closed in the function. Returns whether a refresh was given back.
--
-- Service role only, like the claim.
--
-- Down/revert notes: `drop function public.refund_director_refresh(uuid,
-- uuid, date);`

create function public.refund_director_refresh(
  p_trip_id uuid,
  p_user_id uuid,
  p_day date
) returns boolean
language plpgsql
set search_path = ''
as $$
declare
  v_refunded uuid;
begin
  -- The same per-user order as the claim, so a refund and a claim of the
  -- same user never interleave.
  perform pg_advisory_xact_lock(hashtext('director_refresh:' || p_user_id::text));

  delete from public.director_refreshes
  where id = (
    select id from public.director_refreshes
    where trip_id = p_trip_id and user_id = p_user_id and day = p_day
    order by created_at desc, id desc
    limit 1
  )
  returning id into v_refunded;
  return v_refunded is not null;
end;
$$;

revoke all on function public.refund_director_refresh(uuid, uuid, date)
  from public, anon, authenticated;
grant execute on function public.refund_director_refresh(uuid, uuid, date)
  to service_role;
