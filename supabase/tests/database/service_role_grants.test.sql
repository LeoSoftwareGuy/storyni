-- The service role's grants on what sync_entitlement, revenuecat_webhook and
-- delete_account touch (#606, #656). service_role bypasses RLS but not
-- Postgres grants, so a missing grant is a 500 in production that no edge
-- function test (with fakes) can catch. Run with `supabase test db` (local stack up).

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(8);

select ok(
  has_table_privilege('service_role', 'public.entitlements', 'select')
    and has_table_privilege('service_role', 'public.entitlements', 'insert')
    and has_table_privilege('service_role', 'public.entitlements', 'update'),
  'service_role can read and write entitlements (sync_entitlement reads it back)'
);

select ok(
  has_table_privilege('service_role', 'public.film_pass_ledger', 'select'),
  'service_role can read film_pass_ledger'
);
select ok(
  has_table_privilege('service_role', 'public.film_pass_ledger', 'insert'),
  'service_role can insert into film_pass_ledger'
);
select ok(
  has_table_privilege('service_role', 'public.revenuecat_events', 'select'),
  'service_role can read revenuecat_events (webhook dedupe)'
);
select ok(
  has_table_privilege('service_role', 'public.revenuecat_events', 'insert'),
  'service_role can record revenuecat_events'
);
select ok(
  has_column_privilege('service_role', 'public.revenuecat_events', 'app_user_id', 'update'),
  'service_role can clear a deleted user''s id from revenuecat_events (#656)'
);
select ok(
  has_function_privilege('service_role', 'public.credit_film_passes(uuid, integer, text, text, text)', 'execute'),
  'service_role can credit passes'
);
select ok(
  has_function_privilege('service_role', 'public.film_pass_balance(uuid)', 'execute'),
  'service_role can read a pass balance'
);

select * from finish();
rollback;
