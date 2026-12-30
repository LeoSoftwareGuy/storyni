-- The emails' language follows the profile's (#612). Run with
-- `supabase test db`.

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(5);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-0000000000f1', 'f1@test.local', '{"username": "ada", "language": "en"}'),
  ('00000000-0000-0000-0000-0000000000f2', 'f2@test.local', '{"language": "en"}');

create function pg_temp.meta(p_id uuid) returns jsonb language sql as $$
  select raw_user_meta_data from auth.users where id = p_id;
$$;

-- As the user themselves, the way the app writes it.
select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000000f1', 'role', 'authenticated')::text, true);
select set_config('role', 'authenticated', true);
select lives_ok(
  $$ update public.profiles set language = 'ru' where id = '00000000-0000-0000-0000-0000000000f1' $$,
  'a user can still change their language'
);
update public.profiles set language = 'ru' where id = '00000000-0000-0000-0000-0000000000f2';
select set_config('role', 'postgres', true);

select is(
  pg_temp.meta('00000000-0000-0000-0000-0000000000f1'),
  '{"username": "ada", "language": "ru"}'::jsonb,
  'the emails follow, and the rest of the metadata stays'
);
select is(
  pg_temp.meta('00000000-0000-0000-0000-0000000000f2') ->> 'language', 'en',
  'nobody changes another account''s'
);

update public.profiles set language = null where id = '00000000-0000-0000-0000-0000000000f1';
select is(
  pg_temp.meta('00000000-0000-0000-0000-0000000000f1') ->> 'language', 'ru',
  'System default keeps the last known one'
);

update public.profiles set language = 'et' where id = '00000000-0000-0000-0000-0000000000f1';
select is(
  pg_temp.meta('00000000-0000-0000-0000-0000000000f1') ->> 'language', 'ru',
  'a language without emails is not copied'
);

select * from finish();
rollback;
