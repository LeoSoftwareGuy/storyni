-- #482 item 1: "First Adventure" showed 1 OF 1 but stayed locked. The
-- app only called check_achievements() after a bonus task (and, since
-- #487, once in the country backfill), so a memory, photo, note or star
-- never marked a badge earned — the Profile computed the progress
-- client-side, the earned row was never written.
--
-- Now the database checks itself: after every write that can move a metric
-- (memories, countries, photos, notes/days, stars), statement-level
-- triggers run the check for each user the statement touched. The app's
-- own calls stay harmless (the check is idempotent). Then every existing
-- account is checked once, so badges already deserved are awarded.
--
-- check_achievements_for(user) holds the logic; check_achievements() keeps
-- its signature for the app (auth.uid()). Only the database calls the
-- _for variant: no grant to clients.
--
-- Revert: drop the six triggers and both trigger functions, restore
-- check_achievements() from 20261204100956_place_country_codes.sql, then
-- drop check_achievements_for(uuid). Awarded rows stay (they were earned).

create or replace function public.check_achievements_for(p_user uuid)
returns text[]
language plpgsql
security definer
set search_path = public
as $$
declare
  v_newly_earned text[] := '{}';
  v_template record;
  v_metric_value numeric;
begin
  if p_user is null then
    return v_newly_earned;
  end if;

  for v_template in select * from public.achievement_templates loop
    if exists (
      select 1 from public.user_achievements ua
      where ua.user_id = p_user and ua.template_id = v_template.id
    ) then
      continue;
    end if;

    v_metric_value := case v_template.metric
      when 'trips' then (
        select count(*) from public.trips
        where user_id = p_user
      )
      -- Picked places and photo GPS (#487).
      when 'countries' then public.user_country_count(p_user)
      when 'days_logged' then (
        select count(distinct d.day_date)
        from (
          select trip_id, day_date from public.journal_notes
          union
          select trip_id, day_date from public.photos where day_date is not null
        ) d
        join public.trips t on t.id = d.trip_id
        where t.user_id = p_user
      )
      when 'stars' then (
        select coalesce(sum(points), 0) from public.points_ledger
        where user_id = p_user
      )
      when 'photos' then (
        select count(*)
        from public.photos ph
        join public.trips t on t.id = ph.trip_id
        where t.user_id = p_user
      )
      when 'notes' then (
        -- Days with at least one note, not notes (#397).
        select count(*)
        from (
          select distinct jn.trip_id, jn.day_date
          from public.journal_notes jn
          join public.trips t on t.id = jn.trip_id
          where t.user_id = p_user
        ) note_days
      )
    end;

    if v_metric_value >= v_template.target then
      insert into public.user_achievements (user_id, template_id)
      values (p_user, v_template.id)
      on conflict do nothing;
      v_newly_earned := array_append(v_newly_earned, v_template.code);
    end if;
  end loop;

  return v_newly_earned;
end;
$$;

revoke execute on function public.check_achievements_for(uuid)
  from public, anon, authenticated;

-- The app's entry point, unchanged: the signed-in user.
create or replace function public.check_achievements()
returns text[]
language plpgsql
security definer
set search_path = public
as $$
begin
  return public.check_achievements_for(auth.uid());
end;
$$;

grant execute on function public.check_achievements() to authenticated;

-- Rows that carry their user (trips, points_ledger).
create or replace function public.check_achievements_after_user_rows()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid;
begin
  for v_user in select distinct user_id from new_rows loop
    perform public.check_achievements_for(v_user);
  end loop;
  return null;
end;
$$;

-- Rows that belong to a memory (photos, journal_notes).
create or replace function public.check_achievements_after_trip_rows()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid;
begin
  for v_user in
    select distinct t.user_id
    from new_rows n
    join public.trips t on t.id = n.trip_id
  loop
    perform public.check_achievements_for(v_user);
  end loop;
  return null;
end;
$$;

revoke execute on function public.check_achievements_after_user_rows()
  from public, anon, authenticated;
revoke execute on function public.check_achievements_after_trip_rows()
  from public, anon, authenticated;

-- Statement-level, so a batch (the country backfill, a date change) checks
-- each user once. Updates count too: a picked place or a photo's GPS
-- country can add a country (#487). Transition tables can't be combined
-- with a column list, so any update fires; the check is cheap and
-- returns early for earned badges.
create trigger trips_check_achievements_insert
  after insert on public.trips
  referencing new table as new_rows
  for each statement execute function public.check_achievements_after_user_rows();

create trigger trips_check_achievements_update
  after update on public.trips
  referencing new table as new_rows
  for each statement execute function public.check_achievements_after_user_rows();

create trigger points_ledger_check_achievements
  after insert on public.points_ledger
  referencing new table as new_rows
  for each statement execute function public.check_achievements_after_user_rows();

create trigger photos_check_achievements_insert
  after insert on public.photos
  referencing new table as new_rows
  for each statement execute function public.check_achievements_after_trip_rows();

create trigger photos_check_achievements_update
  after update on public.photos
  referencing new table as new_rows
  for each statement execute function public.check_achievements_after_trip_rows();

create trigger journal_notes_check_achievements
  after insert on public.journal_notes
  referencing new table as new_rows
  for each statement execute function public.check_achievements_after_trip_rows();

-- Every existing account, once: badges already deserved (#482).
select public.check_achievements_for(p.id) from public.profiles p;
