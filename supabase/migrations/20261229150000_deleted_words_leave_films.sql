-- Deleted words leave the film too (#684). A film stores copies of the
-- user's words: `content` (what plays), `ai_fields` (the classic film's
-- lines) and `director` (the AI's record, with lists of the lines it could
-- choose from). Deleting a note or a photo now:
--   1. marks the memory's film (`words_deleted_at`): generate_wrap_up builds
--      a marked film again from what's left, a kept one included, and clears
--      the mark;
--   2. clears the copied words from `director` at once. The AI's picks stay,
--      by id, so no AI call is needed; the titles it wrote itself go, as they
--      may come from the deleted note.
-- Editing a note marks nothing: a kept film doesn't change for it (Leo).
--
-- Also: delete_photo() deletes the notes written on the photo, as the app's
-- "Delete this photo?" sheet says. They stayed in the day, unlinked.
--
-- RLS is unchanged: users read their own row and can write only
-- `published_at`; the mark is written here and by the service role.
--
-- Down/revert notes: drop the triggers journal_notes_words_deleted,
-- photos_words_deleted and wrap_ups_strip_director_words, their functions,
-- wrap_up_director_without_words, wrap_up_picks_without_words and the
-- column; recreate delete_photo from 20260928180524.

alter table public.wrap_ups add column words_deleted_at timestamptz;

comment on column public.wrap_ups.words_deleted_at is
  'A note or photo was deleted since the film was built (#684): build it again before it plays.';

-- The AI's picks for one film: the ids, without the titles it wrote.
create function public.wrap_up_picks_without_words(p_section jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select case
    when jsonb_typeof(p_section) = 'object'
      and p_section->>'picks_version' = '2'
      and jsonb_typeof(p_section->'picks') = 'object'
    then jsonb_build_object(
      'picks_version', 2,
      'picks', coalesce(
        (
          select jsonb_object_agg(
            slot.key,
            jsonb_build_object(
              'ids', coalesce(slot.value->'ids', '[]'::jsonb),
              'free_title', null
            )
          )
          from jsonb_each(p_section->'picks') slot
          where jsonb_typeof(slot.value) = 'object'
        ),
        '{}'::jsonb
      )
    )
    -- Older shapes hold a whole film and are no longer read.
    else 'null'::jsonb
  end;
$$;

-- The AI's record without any copied words. A list of what stays, so a new
-- field is dropped until it's added here.
create function public.wrap_up_director_without_words(p_director jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select case
    when p_director is null then null
    when jsonb_typeof(p_director) <> 'object' then null
    else coalesce(
      (
        select jsonb_object_agg(
          field.key,
          case
            when field.key in (
              'sky', 'golden_vows', 'neon_night', 'field_notes', 'first_snow',
              'sunkissed'
            ) then public.wrap_up_picks_without_words(field.value)
            else field.value
          end
        )
        from jsonb_each(p_director) field
        where field.key in (
            'director_version', 'status', 'attempts', 'model', 'ran_at',
            'photos', 'failed_ids', 'photo_paths', 'photo_days', 'run_count',
            'inputs', 'usage', 'template', 'route', 'special_film',
            'section_attempts', 'orientations', 'hero_scores',
            'golden_vows_source', 'neon_night_source', 'field_notes_source',
            'first_snow_source', 'sunkissed_source',
            'sky', 'golden_vows', 'neon_night', 'field_notes', 'first_snow',
            'sunkissed'
          )
          -- What made it a wedding: kept when it was a photo's description,
          -- not the user's words. The rebuild needs it.
          or (field.key = 'gv_trigger' and field.value->>'source' = 'photo')
      ),
      '{}'::jsonb
    ) || jsonb_build_object('problems', '[]'::jsonb)
  end;
$$;

-- Once per delete, however many rows go. A deleted memory's film goes with
-- it, so there is nothing to mark.
create function public.mark_film_words_deleted()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.wrap_ups w
  set words_deleted_at = clock_timestamp(),
      director = public.wrap_up_director_without_words(w.director)
  where w.trip_id in (select distinct g.trip_id from gone g)
    and exists (select 1 from public.trips t where t.id = w.trip_id);
  return null;
end;
$$;

create trigger journal_notes_words_deleted
after delete on public.journal_notes
referencing old table as gone
for each statement execute function public.mark_film_words_deleted();

create trigger photos_words_deleted
after delete on public.photos
referencing old table as gone
for each statement execute function public.mark_film_words_deleted();

-- An AI run that started before the delete can finish after it: while the
-- film is marked, its record is stored without words.
create function public.strip_director_words()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.words_deleted_at is not null
    and new.director is distinct from old.director
  then
    new.director := public.wrap_up_director_without_words(new.director);
  end if;
  return new;
end;
$$;

create trigger wrap_ups_strip_director_words
before update of director on public.wrap_ups
for each row execute function public.strip_director_words();

revoke all on function public.wrap_up_picks_without_words(jsonb)
  from public, anon, authenticated;
revoke all on function public.wrap_up_director_without_words(jsonb)
  from public, anon, authenticated;
revoke all on function public.mark_film_words_deleted()
  from public, anon, authenticated;
revoke all on function public.strip_director_words()
  from public, anon, authenticated;
-- strip_director_words() runs as the role that updates the row.
grant execute on function public.wrap_up_picks_without_words(jsonb)
  to service_role;
grant execute on function public.wrap_up_director_without_words(jsonb)
  to service_role;

create or replace function public.delete_photo(p_photo_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner uuid;
  v_completed_bonus boolean;
begin
  select t.user_id into v_owner
  from public.photos p
  join public.trips t on t.id = p.trip_id
  where p.id = p_photo_id;

  if v_owner is null then
    return;
  end if;

  if v_owner is distinct from auth.uid() then
    raise exception using
      errcode = '42501',
      message = 'photo not found or not owned by caller';
  end if;

  -- Checked before the delete: the FK's `set null` would erase the link.
  select exists (
    select 1 from public.bonus_task_assignments
    where photo_id = p_photo_id and completed_at is not null
  ) into v_completed_bonus;

  -- The notes written on it go with it (#684); their stars stay, as for
  -- any deleted note (#397).
  delete from public.journal_notes where photo_id = p_photo_id;

  delete from public.photos where id = p_photo_id;

  if not v_completed_bonus then
    delete from public.points_ledger
    where user_id = v_owner and source = 'photo' and source_id = p_photo_id;
  end if;
end;
$$;

-- Films built before this: marked when they were built with a note or photo
-- that's gone since. `content.local_times` lists the notes and photos a film
-- was built from (#461), `director.inputs` those the AI saw (#596). A film
-- without the list can't be told apart, so it's marked too.
create function pg_temp.names_a_gone_one(
  p_trip uuid, p_notes jsonb, p_photos jsonb
) returns boolean language sql stable as $$
  select
    exists (
      select 1
      from jsonb_object_keys(
        case when jsonb_typeof(p_notes) = 'object' then p_notes else '{}' end
      ) k
      where not exists (
        select 1 from public.journal_notes n
        where n.trip_id = p_trip and n.id::text = k
      )
    )
    or exists (
      select 1
      from jsonb_object_keys(
        case when jsonb_typeof(p_photos) = 'object' then p_photos else '{}' end
      ) k
      where not exists (
        select 1 from public.photos p
        where p.trip_id = p_trip and p.id::text = k
      )
    );
$$;

update public.wrap_ups w
set words_deleted_at = clock_timestamp()
where w.content is not null
  and (
    jsonb_typeof(w.content->'local_times') is distinct from 'object'
    or pg_temp.names_a_gone_one(
      w.trip_id,
      w.content->'local_times'->'notes',
      w.content->'local_times'->'photos'
    )
  );

update public.wrap_ups w
set director = public.wrap_up_director_without_words(w.director)
where w.director is not null
  and (
    w.words_deleted_at is not null
    or jsonb_typeof(w.director->'inputs') is distinct from 'object'
    or pg_temp.names_a_gone_one(
      w.trip_id,
      w.director->'inputs'->'notes',
      w.director->'inputs'->'photos'
    )
  );

drop function pg_temp.names_a_gone_one(uuid, jsonb, jsonb);
