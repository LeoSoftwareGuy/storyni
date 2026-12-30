-- The language of the sign-in emails (#612). Supabase's email templates can
-- read the auth user's metadata but not `profiles`, so the UI language a user
-- picks (`profiles.language`, #236) is copied to `raw_user_meta_data`.
--
-- Only 'en' and 'ru' are copied: the emails exist in those two. NULL ("System
-- default") keeps the last known language, which sign-up sets from the phone.
--
-- RLS is unchanged: users can still update only their own profile, so they
-- can only ever set their own metadata.
--
-- Down/revert: drop trigger profiles_email_language on public.profiles;
-- drop function public.copy_language_to_auth_user();

create function public.copy_language_to_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update auth.users
  set raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb)
    || jsonb_build_object('language', new.language)
  where id = new.id;
  return null;
end;
$$;

revoke all on function public.copy_language_to_auth_user()
  from public, anon, authenticated;

create trigger profiles_email_language
after update of language on public.profiles
for each row
when (new.language in ('en', 'ru') and new.language is distinct from old.language)
execute function public.copy_language_to_auth_user();

-- Accounts that picked a language before this.
update auth.users u
set raw_user_meta_data = coalesce(u.raw_user_meta_data, '{}'::jsonb)
  || jsonb_build_object('language', p.language)
from public.profiles p
where p.id = u.id and p.language in ('en', 'ru');
