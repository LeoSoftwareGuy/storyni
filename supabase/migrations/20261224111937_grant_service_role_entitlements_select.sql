-- sync_entitlement (#267, #600) reads public.entitlements with the
-- service-role client after crediting passes and applying Pro, but
-- 20260922143542 granted service_role only insert and update (the webhook's
-- writes). service_role bypasses RLS, not Postgres grants, so that read
-- failed with "permission denied" and every sync_entitlement call returned
-- 500 ("entitlements lookup failed"): Restore purchases, the app's own
-- crediting after a purchase and the Pro repair all failed (#606).
--
-- Down/revert notes: `revoke select on public.entitlements from service_role;`

grant select on public.entitlements to service_role;
