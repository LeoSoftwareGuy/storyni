-- Film passes (#600, docs/design/film-passes/FILM_PASSES.md §7): "Keep
-- forever" applies to unlocked films only. A preview (a locked memory's
-- film, stopped at the end of chapter 1) can't be kept: keeping it would
-- freeze the full film without a pass.
--
-- The client keeps a film by setting wrap_ups.published_at (the only
-- column it may update, policy wrap_ups_update_own). This trigger refuses
-- that change unless film_access_for says the film is full: unlocked
-- (first free film, a pass, Pro, legacy) or Pro active now. Films kept
-- before this migration are untouched (every existing memory was unlocked
-- as 'legacy' by 20261220120000 anyway).
--
-- Custom SQLSTATE (the client branches on the code, never the message):
--   TRV07 — the film is a preview: unlock it before keeping it
--
-- Down/revert notes: `drop trigger wrap_ups_keep_needs_unlock on
-- public.wrap_ups; drop function public.wrap_ups_keep_needs_unlock();`

create function public.wrap_ups_keep_needs_unlock()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
begin
  if old.published_at is null and new.published_at is not null then
    select t.user_id into v_user from public.trips t where t.id = new.trip_id;
    if v_user is null
      or public.film_access_for(v_user, new.trip_id)->>'access' <> 'full'
    then
      raise exception using
        errcode = 'TRV07',
        message = 'unlock this film before keeping it';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function public.wrap_ups_keep_needs_unlock()
  from public, anon, authenticated;

create trigger wrap_ups_keep_needs_unlock
before update of published_at on public.wrap_ups
for each row execute function public.wrap_ups_keep_needs_unlock();
