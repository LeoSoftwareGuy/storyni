-- Delete account (#656): the delete_account function removes a deleted
-- user's id from revenuecat_events (the event ids stay, so a redelivered
-- webhook isn't credited twice). The service role could only read and
-- insert there.
--
-- Revert: revoke update on public.revenuecat_events from service_role;

grant update (app_user_id) on public.revenuecat_events to service_role;
