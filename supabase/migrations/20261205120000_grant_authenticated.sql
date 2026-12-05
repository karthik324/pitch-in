-- =============================================================================
-- Explicit table privileges for signed-in organizers.
--
-- This project doesn't auto-grant new public tables to the Data API roles,
-- so the RLS policies in 20261201120000_core_schema.sql were never reached:
-- every organizer query failed with "permission denied for table …" (42501).
--
-- GRANT decides which operations a role may attempt at all; RLS still decides
-- which rows. Only operations that have a policy are granted. `anon` stays
-- with no table access: players go through the join-page RPCs.
-- =============================================================================

grant select, insert, update, delete on table
  public.groups,
  public.players,
  public.player_ratings,
  public.games,
  public.participations,
  public.teams,
  public.results
to authenticated;

-- No update policy on group_admins: admins are added or removed, not edited.
grant select, insert, delete on table public.group_admins to authenticated;

-- service_role bypasses RLS (dashboard, future Edge Functions) but still
-- needs table privileges. Never shipped in the app (CLAUDE.md).
grant all on table
  public.groups,
  public.group_admins,
  public.players,
  public.player_ratings,
  public.games,
  public.participations,
  public.teams,
  public.results
to service_role;
