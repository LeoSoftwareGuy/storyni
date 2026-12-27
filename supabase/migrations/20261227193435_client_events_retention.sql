-- client_events retention (#651): rows older than 90 days are deleted
-- every night. Rows also go with their account (user_id → auth.users on
-- delete cascade, #632), so the privacy policy can say error reports are
-- deleted with the account and kept at most 90 days.
--
-- Revert: select cron.unschedule('client-events-retention');
--         drop function public.purge_old_client_events();

create extension if not exists pg_cron with schema pg_catalog;

-- Deletes client_events rows older than 90 days; returns how many.
create or replace function public.purge_old_client_events()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  deleted integer;
begin
  delete from public.client_events
  where created_at < now() - interval '90 days';
  get diagnostics deleted = row_count;
  return deleted;
end;
$$;

revoke all on function public.purge_old_client_events() from public, anon, authenticated;

-- Every night at 03:17 UTC. Scheduling by name replaces a job of the same
-- name, so re-running this is harmless.
select cron.schedule(
  'client-events-retention',
  '17 3 * * *',
  $$select public.purge_old_client_events()$$
);
