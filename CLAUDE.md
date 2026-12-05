# Pitch In

Pickup football organizer. The person who books the turf (organizer) uses a Flutter app; players use a Flutter **web** link opened from WhatsApp, with no install and no login. It covers what happens *after* booking on Playo: who's in, backups, who has paid, and balanced teams.

**Read before starting any feature:**
- `docs/PLAN.md`: the full product plan, data model, rules and milestones. It is the source of truth for behaviour.
- `docs/DESIGN.md`: colours, fonts, spacing, components, and which design file is which screen.
- `docs/design/screens/*.dc.html`: one HTML mockup per screen. Read the markup for exact layout, copy, colours and sizes. Ignore the `<x-dc>`, `<sc-for>`, `<sc-if>` and `{{…}}` template syntax; those belong to the design tool, not the app.

## Stack

- Flutter (Android first; iOS later). The player join page is **Flutter web** in the same repo.
- State management: **BLoC** (`flutter_bloc`). Use Cubits for simple screens.
- Backend: **Supabase** (`supabase_flutter`): Postgres, Auth, Realtime.
- Organizer login: **Google Sign-In** (`google_sign_in` → `supabase.auth.signInWithIdToken`).
- Routing: `go_router`.
- Fonts: `google_fonts` (Space Grotesk for headings, Inter for body).

## Project structure

```
lib/
  app/              # app widget, router, theme (built from docs/DESIGN.md tokens)
  core/             # supabase client, error types, shared widgets
  features/
    auth/           # sign in, first-time setup
    games/          # home, create game, game details, payments, backups
    players/        # player list, private ratings
    teams/          # balanced teams, lineup card
    group/          # group defaults, rules, profile
    join/           # player web join page (web-only entry point)
      data/ domain/ presentation/   # inside each feature
packages/
  team_balancer/    # pure Dart: team balancing + Elo. No Flutter imports. Fully unit-tested.
supabase/
  migrations/       # every schema + RLS change as a SQL migration (Supabase CLI)
docs/
```

## Rules

- **Follow `docs/PLAN.md` for all business rules.** Key ones:
  - The share per person is fixed: total cost ÷ slots.
  - Slots are always even. Extra joiners become backups.
  - If there's one backup, they're swapped in automatically. With several, the first in line is pre-selected and the organizer chooses.
  - A dropout pays unless someone takes their slot.
  - Dropping out within 12 hours of kickoff is flagged as a late dropout. In this version it doesn't change payments.
- **Privacy:** skill ratings and phone numbers are visible **only to group admins**. Enforce it with **Row Level Security** in Supabase, not just in the UI. Every table has RLS enabled.
- **Grants:** this Supabase project does **not** auto-grant new tables to the API roles. Every migration that creates a table must also `grant` the needed operations to `authenticated` (and `all` to `service_role`); `anon` gets none. Without it, queries fail with `42501 permission denied` before RLS runs.
- **Never** put the Supabase `service_role` key in the app. Only the anon key, loaded from a non-committed env file.
- No WhatsApp Business API. Messages are generated as text and shared via the share sheet / clipboard / `wa.me` links.
- No in-app payments or UPI in this version. Payment tracking only.
- The `team_balancer` package must stay pure Dart with unit tests for every rule (positions, odd counts, top-N variety).
- Match the designs. Use the theme tokens from `docs/DESIGN.md` via `ThemeData` / a tokens class; don't hard-code hex values in widgets.
- Touch targets ≥ 44 px. Real buttons, with semantics labels on icon-only buttons.
- Before writing code for a feature, propose a short plan (files to create, tables touched) and wait for approval.
- Keep changes small and focused on one milestone step at a time. Run `flutter analyze` and tests before saying a step is done.
