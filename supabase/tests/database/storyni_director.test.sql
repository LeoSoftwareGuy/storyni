-- Storyni Director (#672): a user sets and reads only their own answer,
-- only through set_storyni_director, and the newest answer wins.
-- Run with `supabase test db`.

begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(13);

insert into auth.users (id, email, raw_user_meta_data)
values
  ('00000000-0000-0000-0000-0000000007a1', 'd1@test.local', '{}'),
  ('00000000-0000-0000-0000-0000000007b2', 'd2@test.local', '{}');

select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000007a1', 'role', 'authenticated')::text, true);
select set_config('role', 'authenticated', true);

select is(
  (select count(*)::int from public.storyni_director),
  0,
  'a new account has no answer'
);
select ok(
  (select enabled from public.set_storyni_director(true, 1)),
  'turning on returns the stored answer'
);
select is(
  (select wording_version from public.storyni_director),
  1,
  'the user reads their own answer, with the wording they saw'
);
select ok(
  (select enabled from public.set_storyni_director(false, 1, 3600)),
  'an older offline answer never replaces a newer one'
);
select ok(
  not (select enabled from public.set_storyni_director(false, 1)),
  'turning off works the same way'
);
select ok(
  (select updated_at <= now() from public.set_storyni_director(true, 1, -3600)),
  'an answer is never dated in the future'
);
select throws_ok(
  $$ select public.set_storyni_director(true, 0) $$,
  '23514',
  null,
  'the wording version is required'
);
select throws_ok(
  $$ update public.storyni_director set enabled = true $$,
  '42501',
  null,
  'no direct writes'
);
select throws_ok(
  $$ insert into public.storyni_director (user_id, enabled, wording_version)
     values ('00000000-0000-0000-0000-0000000007b2', true, 1) $$,
  '42501',
  null,
  'nobody answers for someone else'
);

select set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-0000000007b2', 'role', 'authenticated')::text, true);
select is(
  (select count(*)::int from public.storyni_director),
  0,
  'another user''s answer is not visible'
);

select set_config('role', 'anon', true);
select set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
select throws_ok(
  $$ select public.set_storyni_director(true, 1) $$,
  '42501',
  null,
  'a signed-out caller cannot answer'
);

select set_config('role', 'service_role', true);
select is(
  (select enabled from public.storyni_director
   where user_id = '00000000-0000-0000-0000-0000000007a1'),
  true,
  'generate_wrap_up (service role) reads the answer'
);

select set_config('role', 'postgres', true);
delete from auth.users where id = '00000000-0000-0000-0000-0000000007a1';
select is(
  (select count(*)::int from public.storyni_director),
  0,
  'the answer goes with the account'
);

select * from finish();
rollback;
