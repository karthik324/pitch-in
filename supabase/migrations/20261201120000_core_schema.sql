-- =============================================================================
-- Pitch In: core schema (docs/PLAN.md §9) with Row Level Security on every table.
--
-- Access model
--   * Organizers sign in (Supabase Auth). They can read and write rows of the
--     groups they administer, as listed in `group_admins`.
--   * Players have NO login. The `anon` role gets no table access at all; the
--     web join page goes through the security-definer RPCs in the next
--     migration, which expose names and positions but never phones or ratings.
--   * Phone numbers (`players.phone`) and ratings (`player_ratings`) are
--     therefore readable only by the group's admins.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.admin_role          as enum ('owner', 'co_organizer');
create type public.player_position     as enum ('GK', 'DEF', 'MID', 'FWD');
create type public.game_status         as enum ('open', 'full', 'teams_made', 'played', 'settled');
create type public.participation_role  as enum ('confirmed', 'backup');
create type public.participation_state as enum ('active', 'dropped', 'replaced');
create type public.payment_status      as enum ('unpaid', 'claimed', 'confirmed', 'not_owed');

-- ---------------------------------------------------------------------------
-- Phone normalisation (Indian numbers by default)
--   "98765 43210" -> "+919876543210", "+44 7700 900123" -> "+447700900123"
-- ---------------------------------------------------------------------------
create function public.normalize_phone(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when p is null or btrim(p) = '' then null
    when btrim(p) like '+%' then '+' || regexp_replace(p, '[^0-9]', '', 'g')
    when length(regexp_replace(p, '[^0-9]', '', 'g')) = 10
      then '+91' || regexp_replace(p, '[^0-9]', '', 'g')
    when regexp_replace(p, '[^0-9]', '', 'g') like '0%'
         and length(regexp_replace(p, '[^0-9]', '', 'g')) = 11
      then '+91' || substr(regexp_replace(p, '[^0-9]', '', 'g'), 2)
    else '+' || regexp_replace(p, '[^0-9]', '', 'g')
  end
$$;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.groups (
  id                       uuid primary key default gen_random_uuid(),
  name                     text not null check (char_length(btrim(name)) between 1 and 60),
  created_by               uuid default auth.uid() references auth.users (id) on delete set null,
  default_turf             text check (char_length(default_turf) <= 80),
  default_kickoff_day      smallint check (default_kickoff_day between 0 and 6), -- 0 = Sunday
  default_kickoff_time     time,
  default_players_per_side smallint check (default_players_per_side between 3 and 11), -- 7 = 7v7, 14 slots
  default_cost             numeric(10, 2) check (default_cost >= 0),
  created_at               timestamptz not null default now()
);

-- Admins live in their own table (not groups.organizer_id) so co-organizers
-- can be added later without a schema change. PLAN.md §8.1.
create table public.group_admins (
  group_id   uuid not null references public.groups (id) on delete cascade,
  user_id    uuid not null references auth.users (id) on delete cascade,
  role       public.admin_role not null default 'owner',
  created_at timestamptz not null default now(),
  primary key (group_id, user_id)
);
create index group_admins_user_id_idx on public.group_admins (user_id);

create table public.players (
  id                 uuid primary key default gen_random_uuid(),
  group_id           uuid not null references public.groups (id) on delete cascade,
  name               text not null check (char_length(btrim(name)) between 1 and 40),
  -- Admins only (enforced by RLS: non-admins can't select players rows).
  -- Nullable so the organizer can add someone they found without a number.
  phone              text check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  preferred_position public.player_position,
  -- Set only for organizers: links their login to their player profile.
  user_id            uuid references auth.users (id) on delete set null,
  created_at         timestamptz not null default now(),
  unique (group_id, phone),
  unique (group_id, user_id)
);

-- Admins only. Kept out of `players` so a future players-visible view can
-- never leak them by accident.
create table public.player_ratings (
  player_id    uuid primary key references public.players (id) on delete cascade,
  manual_skill numeric(3, 1) check (manual_skill between 1 and 10),
  elo_rating   numeric(6, 1) check (elo_rating > 0), -- v2 (PLAN.md §6)
  updated_at   timestamptz not null default now()
);

create table public.games (
  id               uuid primary key default gen_random_uuid(),
  group_id         uuid not null references public.groups (id) on delete cascade,
  turf             text not null check (char_length(btrim(turf)) between 1 and 80),
  date_time        timestamptz not null,
  total_cost       numeric(10, 2) not null check (total_cost >= 0),
  -- Slots are always even (PLAN.md §4.1).
  slots            smallint not null check (slots between 2 and 30 and slots % 2 = 0),
  -- Fixed: total cost ÷ slots. Doesn't change when someone drops out.
  share_per_person numeric(10, 2) generated always as (round(total_cost / slots, 2)) stored,
  status           public.game_status not null default 'open',
  created_at       timestamptz not null default now()
);
create index games_group_id_date_time_idx on public.games (group_id, date_time desc);

create table public.participations (
  id             uuid primary key default gen_random_uuid(),
  game_id        uuid not null references public.games (id) on delete cascade,
  player_id      uuid not null references public.players (id) on delete cascade,
  position       public.player_position not null,
  joined_at      timestamptz not null default now(),
  role           public.participation_role not null,
  backup_order   smallint check (backup_order > 0), -- 1, 2, 3… place in the backup line
  state          public.participation_state not null default 'active',
  dropped_at     timestamptz,
  -- Dropped within 12 h of kickoff. Flag only; doesn't change payments in v1.
  late_dropout   boolean not null default false,
  payment_status public.payment_status not null default 'unpaid',
  replaced_by    uuid references public.players (id) on delete set null,
  unique (game_id, player_id),
  constraint backup_has_order   check ((role = 'backup') = (backup_order is not null)),
  constraint dropped_has_time   check ((state = 'active') = (dropped_at is null)),
  constraint replaced_has_by    check (replaced_by is null or state = 'replaced'),
  constraint not_replaced_by_self check (replaced_by is distinct from player_id)
);
create index participations_game_id_idx on public.participations (game_id, role, state);
create index participations_player_id_idx on public.participations (player_id);
create unique index participations_backup_order_uidx
  on public.participations (game_id, backup_order) where backup_order is not null;

create table public.teams (
  game_id    uuid primary key references public.games (id) on delete cascade,
  team_a     uuid[] not null, -- player ids
  team_b     uuid[] not null,
  updated_at timestamptz not null default now()
);

create table public.results (
  game_id    uuid primary key references public.games (id) on delete cascade,
  score_a    smallint not null check (score_a >= 0),
  score_b    smallint not null check (score_b >= 0),
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- RLS helpers. SECURITY DEFINER so policies can look up admin rows without
-- recursing through group_admins' own policies.
-- ---------------------------------------------------------------------------
create function public.is_group_admin(gid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.group_admins
    where group_id = gid and user_id = (select auth.uid())
  )
$$;

create function public.is_group_owner(gid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.group_admins
    where group_id = gid and user_id = (select auth.uid()) and role = 'owner'
  )
$$;

create function public.game_group_id(gid uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select group_id from public.games where id = gid
$$;

create function public.player_group_id(pid uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select group_id from public.players where id = pid
$$;

-- ---------------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------------

-- Whoever creates a group becomes its owner. Runs as definer because the
-- group_admins insert policy only lets existing owners add admins.
create function public.handle_new_group()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.created_by is not null then
    insert into public.group_admins (group_id, user_id, role)
    values (new.id, new.created_by, 'owner');
  end if;
  return new;
end;
$$;

create trigger on_group_created
  after insert on public.groups
  for each row execute function public.handle_new_group();

create function public.normalize_player_phone()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.phone := public.normalize_phone(new.phone);
  return new;
end;
$$;

create trigger players_normalize_phone
  before insert or update of phone on public.players
  for each row execute function public.normalize_player_phone();

create function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger player_ratings_touch before update on public.player_ratings
  for each row execute function public.touch_updated_at();
create trigger teams_touch before update on public.teams
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.groups         enable row level security;
alter table public.group_admins   enable row level security;
alter table public.players        enable row level security;
alter table public.player_ratings enable row level security;
alter table public.games          enable row level security;
alter table public.participations enable row level security;
alter table public.teams          enable row level security;
alter table public.results        enable row level security;

-- Players (anon) never touch tables directly. Belt and braces on top of RLS.
revoke all on table
  public.groups, public.group_admins, public.players, public.player_ratings,
  public.games, public.participations, public.teams, public.results
from anon;

-- groups ---------------------------------------------------------------------
-- `created_by = auth.uid()` in select lets `insert … returning` see the row
-- before the owner trigger's admin row is visible.
create policy "admins read their groups" on public.groups
  for select to authenticated
  using (public.is_group_admin(id) or created_by = (select auth.uid()));

create policy "signed-in users create groups they own" on public.groups
  for insert to authenticated
  with check (created_by = (select auth.uid()));

create policy "admins update their groups" on public.groups
  for update to authenticated
  using (public.is_group_admin(id))
  with check (public.is_group_admin(id));

create policy "owners delete their groups" on public.groups
  for delete to authenticated
  using (public.is_group_owner(id));

-- group_admins ---------------------------------------------------------------
create policy "admins see their group's admins" on public.group_admins
  for select to authenticated
  using (public.is_group_admin(group_id));

-- For co-organizers later: only an owner can add admins.
create policy "owners add admins" on public.group_admins
  for insert to authenticated
  with check (public.is_group_owner(group_id));

create policy "owners remove admins, admins remove themselves" on public.group_admins
  for delete to authenticated
  using (public.is_group_owner(group_id) or user_id = (select auth.uid()));

-- players (phone numbers: admins only) ---------------------------------------
create policy "admins read players" on public.players
  for select to authenticated
  using (public.is_group_admin(group_id));

-- user_id may only point at an admin of the same group (the organizer's own
-- profile); nobody can attach someone else's login to a player.
create policy "admins add players" on public.players
  for insert to authenticated
  with check (
    public.is_group_admin(group_id)
    and (
      user_id is null
      or user_id = (select auth.uid())
      or exists (
        select 1 from public.group_admins ga
        where ga.group_id = players.group_id and ga.user_id = players.user_id
      )
    )
  );

create policy "admins update players" on public.players
  for update to authenticated
  using (public.is_group_admin(group_id))
  with check (
    public.is_group_admin(group_id)
    and (
      user_id is null
      or user_id = (select auth.uid())
      or exists (
        select 1 from public.group_admins ga
        where ga.group_id = players.group_id and ga.user_id = players.user_id
      )
    )
  );

create policy "admins delete players" on public.players
  for delete to authenticated
  using (public.is_group_admin(group_id));

-- player_ratings (admins only) ------------------------------------------------
create policy "admins manage ratings" on public.player_ratings
  for all to authenticated
  using (public.is_group_admin(public.player_group_id(player_id)))
  with check (public.is_group_admin(public.player_group_id(player_id)));

-- games ----------------------------------------------------------------------
create policy "admins manage games" on public.games
  for all to authenticated
  using (public.is_group_admin(group_id))
  with check (public.is_group_admin(group_id));

-- participations -------------------------------------------------------------
-- The player and replacement must belong to the game's group.
create policy "admins manage participations" on public.participations
  for all to authenticated
  using (public.is_group_admin(public.game_group_id(game_id)))
  with check (
    public.is_group_admin(public.game_group_id(game_id))
    and public.player_group_id(player_id) = public.game_group_id(game_id)
    and (replaced_by is null
         or public.player_group_id(replaced_by) = public.game_group_id(game_id))
  );

-- teams / results ------------------------------------------------------------
create policy "admins manage teams" on public.teams
  for all to authenticated
  using (public.is_group_admin(public.game_group_id(game_id)))
  with check (public.is_group_admin(public.game_group_id(game_id)));

create policy "admins manage results" on public.results
  for all to authenticated
  using (public.is_group_admin(public.game_group_id(game_id)))
  with check (public.is_group_admin(public.game_group_id(game_id)));

-- ---------------------------------------------------------------------------
-- First-time setup (PLAN.md §8.1): create the group and the organizer's own
-- player profile in one transaction. SECURITY INVOKER: runs under the RLS
-- policies above.
-- ---------------------------------------------------------------------------
create function public.create_group(p_group_name text, p_name text, p_phone text)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_group_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;

  insert into public.groups (name, created_by)
  values (btrim(p_group_name), (select auth.uid()))
  returning id into v_group_id;

  insert into public.players (group_id, name, phone, user_id)
  values (v_group_id, btrim(p_name), p_phone, (select auth.uid()));

  return v_group_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Function privileges. Postgres grants EXECUTE to PUBLIC by default; lock
-- everything down, then grant only what each role needs.
-- ---------------------------------------------------------------------------
revoke execute on function
  public.is_group_admin(uuid), public.is_group_owner(uuid),
  public.game_group_id(uuid), public.player_group_id(uuid),
  public.handle_new_group(), public.normalize_player_phone(),
  public.touch_updated_at(), public.create_group(text, text, text)
from public, anon;

-- Policy helpers run as the querying role, so it needs EXECUTE on them.
grant execute on function
  public.is_group_admin(uuid), public.is_group_owner(uuid),
  public.game_group_id(uuid), public.player_group_id(uuid),
  public.create_group(text, text, text)
to authenticated;

grant execute on function public.normalize_phone(text) to anon, authenticated;
