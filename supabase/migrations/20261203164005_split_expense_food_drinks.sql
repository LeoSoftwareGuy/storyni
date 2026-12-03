-- Split "Food & Drinks" into Food and Drinks (#486).
--
-- Every existing `food_drinks` expense becomes `food`; nothing is deleted
-- and amounts, dates and trips are untouched, so totals stay the same.
-- `expense_summary_view` doesn't group by category, so it needs no change.
--
-- Down/revert notes:
--   alter table public.expenses drop constraint expenses_category_check;
--   update public.expenses set category = 'food_drinks'
--     where category in ('food', 'drinks');
--   alter table public.expenses add constraint expenses_category_check
--     check (category in ('food_drinks', 'transport', 'accommodation',
--       'activities', 'shopping', 'other'));

alter table public.expenses drop constraint expenses_category_check;

update public.expenses set category = 'food' where category = 'food_drinks';

alter table public.expenses add constraint expenses_category_check check (
  category in (
    'food',
    'drinks',
    'transport',
    'accommodation',
    'activities',
    'shopping',
    'other'
  )
);
