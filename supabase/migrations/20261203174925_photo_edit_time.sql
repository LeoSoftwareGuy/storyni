-- #483: "Edit time" on a photo, as on a note (#468).
--
-- A photo added to a Journal day it wasn't taken on shows "added later" at
-- the end of its day. set_photo_time sets when it happened on its own
-- Journal day (or that night, before 08:00); from then on its time is a
-- real time for the Journal and the films. utc_offset_source 'user' marks
-- it, so generate_wrap_up never re-resolves it (only 'wall' rows are).
--
-- Revert: drop set_photo_time; once no row holds 'user', restore the check
-- to ('exif', 'device', 'wall', 'gps', 'place', 'phone') from
-- 20261125201111.

alter table public.photos
  drop constraint photos_utc_offset_source_check,
  add constraint photos_utc_offset_source_check
    check (utc_offset_source in
      ('exif', 'device', 'wall', 'gps', 'place', 'phone', 'user'));

-- When the photo happened, on its own Journal day: [p_taken_at] at the
-- place's offset [p_utc_offset_minutes] must fall on the photo's day_date,
-- or the night after it before 08:00 (the logical-day rule). RLS decides
-- whose photos can be changed (security invoker).
create function public.set_photo_time(
  p_photo_id uuid,
  p_taken_at timestamptz,
  p_utc_offset_minutes smallint
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_day date;
  v_local timestamp;
begin
  if auth.uid() is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if p_utc_offset_minutes is null
    or p_utc_offset_minutes not between -1080 and 1080 then
    raise exception 'invalid offset' using errcode = '22023';
  end if;
  select day_date into v_day from public.photos where id = p_photo_id;
  if not found then
    raise exception 'photo not found' using errcode = 'P0002';
  end if;
  if v_day is null then
    raise exception 'the photo has no day' using errcode = '22023';
  end if;
  v_local := (p_taken_at at time zone 'UTC')
    + make_interval(mins => p_utc_offset_minutes);
  if not (
    v_local::date = v_day
    or (v_local::date = v_day + 1 and extract(hour from v_local) < 8)
  ) then
    raise exception 'the time is not on the photo''s day' using errcode = '22023';
  end if;
  update public.photos
    set taken_at = p_taken_at,
        utc_offset_minutes = p_utc_offset_minutes,
        utc_offset_source = 'user'
    where id = p_photo_id;
  -- Deleted between the select and the update: say so, don't no-op.
  if not found then
    raise exception 'photo not found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.set_photo_time(uuid, timestamptz, smallint)
  from public, anon;
grant execute on function public.set_photo_time(uuid, timestamptz, smallint)
  to authenticated;
