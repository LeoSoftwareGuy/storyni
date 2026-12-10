-- #516: Add expense sheet — edit and delete in the same sheet.
--
-- Delete is soft: `expenses.deleted_at` is set, and the row disappears from
-- every read (the app filters it; the two views below skip it), so the
-- "deleted" toast can offer Undo by clearing the column again. Totals
-- therefore never count a deleted row. No RLS change: the existing
-- owner-only update policy already covers setting and clearing the column,
-- and deleting a memory still cascades to its expenses.
--
-- Down/revert notes: recreate expense_summary_view and trip_card_view
-- without the `deleted_at is null` filters (see 20260821102951 and
-- 20261123175044), then `alter table public.expenses drop column
-- deleted_at;`

alter table public.expenses add column deleted_at timestamptz;

create or replace view public.expense_summary_view
with (security_invoker = true) as
select
  t.id as trip_id,
  coalesce(sum(e.amount), 0)::numeric(10, 2) as total_amount,
  count(e.id) as item_count
from public.trips t
left join public.expenses e
  on e.trip_id = t.id and e.deleted_at is null
group by t.id;

grant select on public.expense_summary_view to authenticated;

-- Same columns, same order as 20261123175044; only expense_total changes.
create or replace view public.trip_card_view
with (security_invoker = true) as
select
  t.id,
  t.user_id,
  t.name,
  t.destination,
  t.country_code,
  t.start_date,
  t.end_date,
  t.vibes,
  t.cover_image_path,
  t.created_at,
  t.updated_at,
  case
    when t.start_date is null or t.end_date is null then 'undated'
    when current_date < t.start_date then 'upcoming'
    when current_date > t.end_date then 'finished'
    else 'current'
  end as status,
  case
    when t.start_date is null or t.end_date is null then null
    else (t.end_date - t.start_date) + 1
  end as duration_days,
  coalesce(
    (select count(*) from public.photos ph where ph.trip_id = t.id),
    0
  )::int as photo_count,
  coalesce(
    (select sum(pl.points) from public.points_ledger pl where pl.trip_id = t.id),
    0
  )::int as stars,
  coalesce(
    (
      select sum(e.amount)
      from public.expenses e
      where e.trip_id = t.id and e.deleted_at is null
    ),
    0
  )::numeric(10, 2) as expense_total,
  w.published_at as wrap_up_published_at,
  coalesce(
    (select count(*) from public.quests q where q.trip_id = t.id),
    0
  )::int as quest_count,
  t.time_zone
from public.trips t
left join public.wrap_ups w on w.trip_id = t.id;

grant select on public.trip_card_view to authenticated;
