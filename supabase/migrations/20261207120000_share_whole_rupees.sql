-- =============================================================================
-- Share per person in whole rupees, rounded up (matches Create.dc.html).
--
-- Before: round(total_cost / slots, 2)  → ₹2,800 ÷ 12 = ₹233.33
-- After:  ceil(total_cost / slots)       → ₹2,800 ÷ 12 = ₹234
--
-- Whole rupees are easier to pay by UPI or cash, and rounding up means the
-- organizer never ends up short (here they'd collect ₹8 over the booking).
-- Still fixed per game: it never changes when someone drops out.
-- Existing rows are recomputed (Postgres 17: SET EXPRESSION rewrites them).
-- =============================================================================

alter table public.games
  alter column share_per_person
  set expression as (ceil(total_cost / slots));
