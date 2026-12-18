-- #577: the film choice per photo is one boolean, "shown in the film".
-- Before (#294, three states in photos.use_in_wrap_up):
--   null = Auto, true = Always, false = Leave out
-- After (same column, no rename, so the stamp trigger and
-- use_in_wrap_up_set_at keep working):
--   true  = shown in the film (default; the film's own pacing decides which
--           shots become main moments)
--   false = never in the film
-- Leave out -> false; Auto and Always -> true.
--
-- The stamp trigger is switched off for the backfill: null -> true is not a
-- change the user made, and stamping it would tell every kept film that its
-- photos changed ("Photos changed · Rebuild film").
--
-- Down/revert notes: `alter table public.photos alter column use_in_wrap_up
-- drop not null, alter column use_in_wrap_up drop default;` (the old
-- Auto / Always split can't be restored; every true would read as Always).

alter table public.photos disable trigger photos_stamp_use_in_wrap_up;

update public.photos set use_in_wrap_up = true where use_in_wrap_up is null;

alter table public.photos enable trigger photos_stamp_use_in_wrap_up;

alter table public.photos
  alter column use_in_wrap_up set default true,
  alter column use_in_wrap_up set not null;
