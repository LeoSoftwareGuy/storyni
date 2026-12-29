-- Storyni Director (#672, docs/storyni-director.md): whether the account
-- lets the AI (Claude, by Anthropic) make its films. App Review Guideline
-- 5.1.2(i): explicit permission before personal data goes to a third-party
-- AI. generate_wrap_up reads it before every AI run.
--
-- One row per account that has answered: no row = never asked, which is
-- off too, but the app still shows the sign-up screen once.
-- wording_version is the wording the user saw; a "yes" to an older one
-- counts as off (storyni_director.json holds the current version).
--
-- The user reads their own row and answers only through
-- set_storyni_director, so the time is the server's. The row goes with
-- the account.
--
-- Revert: drop function public.set_storyni_director(boolean, int, int);
-- drop table public.storyni_director;

create table public.storyni_director (
  user_id uuid primary key references auth.users (id) on delete cascade,
  enabled boolean not null,
  wording_version int not null check (wording_version > 0),
  updated_at timestamptz not null default now()
);

alter table public.storyni_director enable row level security;

create policy "storyni_director_select_own" on public.storyni_director
for select to authenticated
using (user_id = (select auth.uid()));

revoke all on public.storyni_director from anon, authenticated;
grant select on public.storyni_director to authenticated;
grant select on public.storyni_director to service_role;

-- Saves the caller's answer and returns what is stored. An answer given
-- offline is sent later with how long ago it was given (measured on the
-- phone, so a wrong phone clock doesn't matter); the newest answer wins.
create function public.set_storyni_director(
  p_enabled boolean,
  p_wording_version int,
  p_answered_seconds_ago int default 0
) returns public.storyni_director
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_at timestamptz :=
    now() - make_interval(secs => greatest(coalesce(p_answered_seconds_ago, 0), 0));
  v_row public.storyni_director;
begin
  if v_user is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;

  insert into public.storyni_director as d
    (user_id, enabled, wording_version, updated_at)
  values (v_user, p_enabled, p_wording_version, v_at)
  on conflict (user_id) do update
    set enabled = excluded.enabled,
        wording_version = excluded.wording_version,
        updated_at = excluded.updated_at
    where excluded.updated_at >= d.updated_at;

  select * into v_row from public.storyni_director where user_id = v_user;
  return v_row;
end;
$$;

revoke all on function public.set_storyni_director(boolean, int, int)
  from public, anon;
grant execute on function public.set_storyni_director(boolean, int, int)
  to authenticated;
