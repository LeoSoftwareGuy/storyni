-- #487: countries come from places the user picked and from photos' GPS.
--
-- trips: "Where did it happen?" stays free text (`destination`). When the
--   user picks a suggestion from the app's offline place list, the app also
--   stores the city (English name, null for a whole country), its ISO-2
--   `country_code` (an existing column, until now never written) and the
--   city's coordinates. Free text stores none of them.
-- photos.country_code: the country of the photo's GPS, decided by the app
--   (nearest listed city within 100 km) at upload or by its one-time
--   backfill. Null without GPS or far from any listed city.
--
-- Countries (Profile stat, "World Wanderer") = distinct codes over both,
-- across the user's memories. Free text alone never counts.
--
-- No SQL backfill: the place list lives in the app, which backfills its
-- user's photos and exact "where" matches once, then re-runs
-- check_achievements().
--
-- Revert: restore check_achievements() and profile_stats_view from
-- 20261117200000_create_journal_notes.sql, then drop photos.country_code,
-- trips.place_city / place_lat / place_lng and both country_code checks.

alter table public.trips
  add column place_city text,
  add column place_lat double precision check (place_lat between -90 and 90),
  add column place_lng double precision check (place_lng between -180 and 180),
  add constraint trips_country_code_iso2
    check (country_code is null or country_code ~ '^[A-Z]{2}$');

alter table public.photos
  add column country_code text
    check (country_code is null or country_code ~ '^[A-Z]{2}$');

-- Owners already update their own trips and photos (table-level grants,
-- RLS by owner), so the new columns need no new grants.

-- The countries a user's memories have: picked places and photo GPS.
create or replace function public.user_country_count(p_user uuid)
returns bigint
language sql
stable
security invoker
set search_path = public
as $$
  select count(distinct code)
  from (
    select t.country_code as code
    from public.trips t
    where t.user_id = p_user and t.country_code is not null
    union
    select ph.country_code
    from public.photos ph
    join public.trips t on t.id = ph.trip_id
    where t.user_id = p_user and ph.country_code is not null
  ) codes;
$$;

grant execute on function public.user_country_count(uuid) to authenticated;

create or replace function public.check_achievements()
returns text[]
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_newly_earned text[] := '{}';
  v_template record;
  v_metric_value numeric;
begin
  for v_template in select * from public.achievement_templates loop
    if exists (
      select 1 from public.user_achievements ua
      where ua.user_id = v_user and ua.template_id = v_template.id
    ) then
      continue;
    end if;

    v_metric_value := case v_template.metric
      when 'trips' then (
        select count(*) from public.trips
        where user_id = v_user
      )
      -- Picked places and photo GPS (#487).
      when 'countries' then public.user_country_count(v_user)
      when 'days_logged' then (
        select count(distinct d.day_date)
        from (
          select trip_id, day_date from public.journal_notes
          union
          select trip_id, day_date from public.photos where day_date is not null
        ) d
        join public.trips t on t.id = d.trip_id
        where t.user_id = v_user
      )
      when 'stars' then (
        select coalesce(sum(points), 0) from public.points_ledger
        where user_id = v_user
      )
      when 'photos' then (
        select count(*)
        from public.photos ph
        join public.trips t on t.id = ph.trip_id
        where t.user_id = v_user
      )
      when 'notes' then (
        -- Days with at least one note, not notes (#397): many short
        -- notes on one day count once.
        select count(*)
        from (
          select distinct jn.trip_id, jn.day_date
          from public.journal_notes jn
          join public.trips t on t.id = jn.trip_id
          where t.user_id = v_user
        ) note_days
      )
    end;

    if v_metric_value >= v_template.target then
      insert into public.user_achievements (user_id, template_id)
      values (v_user, v_template.id)
      on conflict do nothing;
      v_newly_earned := array_append(v_newly_earned, v_template.code);
    end if;
  end loop;

  return v_newly_earned;
end;
$$;

grant execute on function public.check_achievements() to authenticated;

-- Same columns in the same order; only countries_count changes.
create or replace view public.profile_stats_view
with (security_invoker = true) as
select
  p.id as user_id,
  (
    select count(*) from public.trips t
    where t.user_id = p.id
  ) as memories_count,
  (
    select count(distinct place_text)
    from (
      select q.place_text
      from public.quests q
      join public.trips t on t.id = q.trip_id
      where t.user_id = p.id and q.place_text is not null
      union
      select ph.place_text
      from public.photos ph
      join public.trips t on t.id = ph.trip_id
      where t.user_id = p.id and ph.place_text is not null
    ) places
  ) as places_count,
  public.user_country_count(p.id) as countries_count,
  (
    select count(distinct d.day_date)
    from (
      select trip_id, day_date from public.journal_notes
      union
      select trip_id, day_date from public.photos where day_date is not null
    ) d
    join public.trips t on t.id = d.trip_id
    where t.user_id = p.id
  ) as days_logged,
  coalesce(
    (
      select sum(pl.points) from public.points_ledger pl
      where pl.user_id = p.id
    ),
    0
  ) as stars_total,
  (
    select count(*)
    from public.photos ph
    join public.trips t on t.id = ph.trip_id
    where t.user_id = p.id
  ) as photos_count,
  (
    select count(*)
    from (
      select distinct jn.trip_id, jn.day_date
      from public.journal_notes jn
      join public.trips t on t.id = jn.trip_id
      where t.user_id = p.id
    ) note_days
  ) as notes_count
from public.profiles p;

grant select on public.profile_stats_view to authenticated;
