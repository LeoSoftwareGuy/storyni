-- Deleted words leave the film (#684): deleting a note or photo marks the
-- memory's film and clears the words copied into the AI's record.
-- Run with `supabase test db`.

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(17);

insert into auth.users (id, email, raw_user_meta_data)
values ('00000000-0000-0000-0000-0000000000e1', 'e1@test.local', '{}');

insert into public.trips (id, user_id, name, start_date, end_date)
values
  ('e0000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000e1', 'One', '2026-01-01', '2026-01-03'),
  ('e0000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000e1', 'Two', '2026-01-01', '2026-01-03');

insert into public.photos (id, trip_id, day_date, storage_path)
values ('e1000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-000000000001', '2026-01-01', 'x/y/z.jpg');

insert into public.journal_notes (id, trip_id, day_date, content, photo_id)
values
  ('e2000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-000000000001', '2026-01-01', 'A secret', null),
  ('e2000000-0000-0000-0000-000000000002', 'e0000000-0000-0000-0000-000000000001', '2026-01-01', 'On the photo', 'e1000000-0000-0000-0000-000000000001'),
  ('e2000000-0000-0000-0000-000000000003', 'e0000000-0000-0000-0000-000000000001', '2026-01-02', 'Stays', null);

create function pg_temp.record() returns jsonb language sql as $$
  select '{
    "status": "planned", "problems": ["A secret: too long"], "failed_ids": [],
    "inputs": {"notes": {}, "photos": {}},
    "sky": {"picks_version": 2, "picks": {"p1.line": {"ids": ["p1.line/n:1"], "free_title": "A secret"}}},
    "golden_vows": {"chapters": ["A secret"]},
    "sky_slots": [{"candidates": [{"text": "A secret"}]}],
    "sky_unlisted": [{"text": "A secret"}],
    "gv_trigger": {"word": "A secret", "source": "note", "id": "x"},
    "a_new_field": "A secret"
  }'::jsonb;
$$;

insert into public.wrap_ups (trip_id, content, director)
values
  ('e0000000-0000-0000-0000-000000000001', '{}', pg_temp.record()),
  ('e0000000-0000-0000-0000-000000000002', '{}', pg_temp.record());

create function pg_temp.film(n int) returns public.wrap_ups language sql as $$
  select * from public.wrap_ups
  where trip_id = ('e0000000-0000-0000-0000-00000000000' || n)::uuid;
$$;

create function pg_temp.act_as_owner() returns void language sql as $$
  select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000e1","role":"authenticated"}', true);
  select set_config('role', 'authenticated', true);
$$;
create function pg_temp.as_admin() returns void language sql as $$
  select set_config('role', 'postgres', true);
$$;

-- An edit changes nothing.
select pg_temp.act_as_owner();
update public.journal_notes set content = 'A secret, edited'
where id = 'e2000000-0000-0000-0000-000000000001';
select pg_temp.as_admin();
select is((pg_temp.film(1)).words_deleted_at, null, 'editing a note leaves the film alone');
select is((pg_temp.film(1)).director, pg_temp.record(), 'and the AI record');

-- A deleted note.
select pg_temp.act_as_owner();
delete from public.journal_notes where id = 'e2000000-0000-0000-0000-000000000001';
select pg_temp.as_admin();
select isnt((pg_temp.film(1)).words_deleted_at, null, 'deleting a note marks the film');
select unalike((pg_temp.film(1)).director::text, '%secret%', 'no copied words stay in the AI record');
select is(
  (pg_temp.film(1)).director->'sky'->'picks'->'p1.line'->'ids',
  '["p1.line/n:1"]'::jsonb,
  'the picks stay, by id'
);
select is((pg_temp.film(1)).director->'problems', '[]'::jsonb, 'still a readable record');
select is((pg_temp.film(1)).director->'golden_vows', 'null'::jsonb, 'an old whole section goes');
select is((pg_temp.film(2)).words_deleted_at, null, 'another memory is untouched');

-- An AI run that finishes after the delete.
update public.wrap_ups set director = pg_temp.record()
where trip_id = 'e0000000-0000-0000-0000-000000000001';
select unalike((pg_temp.film(1)).director::text, '%secret%', 'a late AI run is stored without words');
update public.wrap_ups set words_deleted_at = null
where trip_id = 'e0000000-0000-0000-0000-000000000001';
update public.wrap_ups set director = pg_temp.record()
where trip_id = 'e0000000-0000-0000-0000-000000000001';
select is((pg_temp.film(1)).director, pg_temp.record(), 'once built again, a new run is stored whole');

-- A deleted photo takes its notes.
select pg_temp.act_as_owner();
select public.delete_photo('e1000000-0000-0000-0000-000000000001');
select pg_temp.as_admin();
select is(
  (select array_agg(content) from public.journal_notes where trip_id = 'e0000000-0000-0000-0000-000000000001'),
  array['Stays'],
  'the note on the photo goes with it, others stay'
);
select isnt((pg_temp.film(1)).words_deleted_at, null, 'deleting a photo marks the film');

-- Users can't clear the mark or call the helpers.
select pg_temp.act_as_owner();
select throws_ok(
  $$ update public.wrap_ups set words_deleted_at = null $$,
  '42501', null, 'users cannot clear the mark'
);
select throws_ok(
  $$ select public.wrap_up_director_without_words('{}') $$,
  '42501', null, 'users cannot call the helper'
);
select pg_temp.as_admin();

-- The service role writes the record while marked (generate_wrap_up).
select set_config('role', 'service_role', true);
select lives_ok(
  $$ update public.wrap_ups set director = '{"status":"planned","problems":[]}'
     where trip_id = 'e0000000-0000-0000-0000-000000000001' $$,
  'the service role can store a record on a marked film'
);
select pg_temp.as_admin();

select lives_ok(
  $$ delete from public.trips where id = 'e0000000-0000-0000-0000-000000000001' $$,
  'a memory still deletes'
);
select lives_ok(
  $$ delete from auth.users where id = '00000000-0000-0000-0000-0000000000e1' $$,
  'an account still deletes'
);

select * from finish();
rollback;
