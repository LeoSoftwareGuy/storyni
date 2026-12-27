-- Client events (#632): what the app reports about itself that the server
-- can't see. First kind: a film that crashed while playing and handed over
-- to the next one (a template → Sky Story → the classic film), so its
-- cause can be fixed. No third-party service.
--
-- Insert-only for the signed-in user, for their own rows; nobody reads
-- them through the API (no select policy): they're read with the service
-- role (the dashboard's SQL editor). A row goes with its account.
--
-- Revert: drop table public.client_events;

create table public.client_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  kind text not null check (kind in ('film_fallback')),
  -- The memory. Kept when the memory is deleted, without it.
  trip_id uuid references public.trips (id) on delete set null,
  from_template text check (char_length(from_template) <= 40),
  to_template text check (char_length(to_template) <= 40),
  error text check (char_length(error) <= 1000),
  stack text check (char_length(stack) <= 4000),
  app_version text check (char_length(app_version) <= 40),
  device_model text check (char_length(device_model) <= 60),
  created_at timestamptz not null default now()
);

create index client_events_kind_created_at_idx
  on public.client_events (kind, created_at desc);

alter table public.client_events enable row level security;

create policy "client_events_insert_own"
  on public.client_events
  for insert
  to authenticated
  with check (user_id = (select auth.uid()));

revoke all on public.client_events from anon, authenticated;
grant insert on public.client_events to authenticated;
