-- =============================================================================
-- Pitch In: player web join page (no login). PLAN.md §4.2–4.4.
--
-- Players use the `anon` role, which has no table access (previous migration).
-- Everything they can do goes through these SECURITY DEFINER functions:
--   get_join_page(game_id, phone?)          read game + who's in (no phones)
--   join_game(game_id, name, phone, pos)    "I'm in"
--   drop_out(game_id, phone)                back out
--   claim_payment(game_id, phone)           "I've paid"
-- Players identify themselves by phone number (trusted, no OTP; PLAN.md §12).
--
-- Organizer-only: swap_in_backup(dropped_id, backup_id).
--
-- Internal helpers live in the `private` schema, which isn't exposed through
-- the Data API.
-- =============================================================================

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Internal helpers
-- ---------------------------------------------------------------------------

-- The caller's own participation, as returned to the join page.
create function private.participation_json(p_id uuid)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select jsonb_build_object(
    'participation_id', pa.id,
    'player_id',        pa.player_id,
    'name',             p.name,
    'position',         pa.position,
    'role',             pa.role,
    'backup_order',     pa.backup_order,
    'state',            pa.state,
    'late_dropout',     pa.late_dropout,
    'payment_status',   pa.payment_status
  )
  from public.participations pa
  join public.players p on p.id = pa.player_id
  where pa.id = p_id
$$;

-- Keep games.status in step with the confirmed count while the game is still
-- taking sign-ups. Later statuses (teams_made, played, settled) are left alone.
create function private.refresh_fill_status(p_game_id uuid)
returns void
language sql
set search_path = ''
as $$
  update public.games g
  set status = case
    when (select count(*) from public.participations pa
          where pa.game_id = g.id and pa.role = 'confirmed' and pa.state = 'active')
         >= g.slots then 'full'::public.game_status
    else 'open'::public.game_status
  end
  where g.id = p_game_id and g.status in ('open', 'full')
$$;

-- Move a backup into a dropped player's slot (PLAN.md §4.3, §9 payment rule):
--   backup  -> confirmed, owes the share
--   dropper -> replaced, owes nothing
-- Payments already claimed or confirmed are left as they are (the organizer
-- sorts out refunds by hand).
create function private.swap_in_backup(p_dropped_id uuid, p_backup_id uuid)
returns void
language plpgsql
set search_path = ''
as $$
declare
  v_dropped public.participations;
  v_backup  public.participations;
begin
  select * into v_dropped from public.participations where id = p_dropped_id for update;
  select * into v_backup  from public.participations where id = p_backup_id  for update;

  if v_dropped.id is null or v_backup.id is null or v_dropped.game_id <> v_backup.game_id then
    raise exception 'participation_not_found' using errcode = 'P0002';
  end if;
  if v_dropped.role <> 'confirmed' or v_dropped.state <> 'dropped' then
    raise exception 'slot_not_open' using errcode = 'P0001';
  end if;
  if v_backup.role <> 'backup' or v_backup.state <> 'active' then
    raise exception 'not_an_active_backup' using errcode = 'P0001';
  end if;

  update public.participations
  set role = 'confirmed',
      backup_order = null,
      payment_status = case when payment_status in ('claimed', 'confirmed')
                            then payment_status else 'unpaid' end
  where id = v_backup.id;

  update public.participations
  set state = 'replaced',
      replaced_by = v_backup.player_id,
      payment_status = case when payment_status in ('claimed', 'confirmed')
                            then payment_status else 'not_owed' end
  where id = v_dropped.id;

  perform private.refresh_fill_status(v_dropped.game_id);
end;
$$;

-- Live join list for the web page. postgres_changes can't reach `anon`
-- (RLS hides the rows), so broadcast a content-free "changed" ping on a
-- public channel `game:<id>`; the page then re-fetches get_join_page.
create function private.broadcast_game_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Works for both tables: participations has game_id, games only has id.
  v_row     jsonb := to_jsonb(case when tg_op = 'DELETE' then old else new end);
  v_game_id uuid  := coalesce(v_row ->> 'game_id', v_row ->> 'id')::uuid;
begin
  begin
    perform realtime.send(
      jsonb_build_object('game_id', v_game_id),
      'changed',
      'game:' || v_game_id::text,
      false -- public channel; payload carries no personal data
    );
  exception when others then
    -- A failed ping must never block a join or a dropout.
    raise warning 'broadcast_game_change failed: %', sqlerrm;
  end;
  return null;
end;
$$;

create trigger participations_broadcast
  after insert or update or delete on public.participations
  for each row execute function private.broadcast_game_change();

create trigger games_broadcast
  after update on public.games
  for each row execute function private.broadcast_game_change();

-- Organizer app (signed in) uses postgres_changes, which respects RLS.
alter publication supabase_realtime add table public.games, public.participations;

-- ---------------------------------------------------------------------------
-- Public RPCs for the join page (anon + authenticated)
-- ---------------------------------------------------------------------------

-- Game header, who's in, backups. `p_phone` (remembered on the device) adds
-- the caller's own entry as `me`. Never returns phone numbers or ratings.
create function public.get_join_page(p_game_id uuid, p_phone text default null)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'game', jsonb_build_object(
      'id',               g.id,
      'turf',             g.turf,
      'date_time',        g.date_time,
      'slots',            g.slots,
      'share_per_person', g.share_per_person,
      'status',           g.status
    ),
    'group_name', gr.name,
    'organizer_name', (
      select p.name
      from public.group_admins ga
      join public.players p on p.group_id = ga.group_id and p.user_id = ga.user_id
      where ga.group_id = g.group_id and ga.role = 'owner'
      limit 1
    ),
    'participants', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'participation_id', pa.id,
          'name',             p.name,
          'position',         pa.position,
          'role',             pa.role,
          'backup_order',     pa.backup_order,
          'payment_status',   pa.payment_status
        )
        order by pa.role, pa.backup_order nulls first, pa.joined_at
      )
      from public.participations pa
      join public.players p on p.id = pa.player_id
      where pa.game_id = g.id and pa.state = 'active'
    ), '[]'::jsonb),
    'me', (
      select private.participation_json(pa.id)
      from public.participations pa
      join public.players p on p.id = pa.player_id
      where pa.game_id = g.id
        and p.phone = public.normalize_phone(p_phone)
    )
  )
  from public.games g
  join public.groups gr on gr.id = g.group_id
  where g.id = p_game_id
$$;

-- "I'm in". Creates the player on first join (matched by phone within the
-- group, so a new device links to the same profile). Fills a slot if one is
-- free and nobody is waiting; otherwise joins the back of the backup line.
create function public.join_game(
  p_game_id  uuid,
  p_name     text,
  p_phone    text,
  p_position public.player_position
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_game       public.games;
  v_phone      text := public.normalize_phone(p_phone);
  v_player_id  uuid;
  v_existing   public.participations;
  v_confirmed  int;
  v_backups    int;
  v_role       public.participation_role;
  v_order      smallint;
  v_part_id    uuid;
  v_reclaiming boolean := false;
begin
  if v_phone is null or v_phone !~ '^\+[1-9][0-9]{7,14}$' then
    raise exception 'invalid_phone' using errcode = '22023';
  end if;
  if char_length(btrim(coalesce(p_name, ''))) not between 1 and 40 then
    raise exception 'invalid_name' using errcode = '22023';
  end if;
  if p_position is null then
    raise exception 'invalid_position' using errcode = '22023';
  end if;

  -- Serialise sign-ups per game so two people can't take the last slot.
  select * into v_game from public.games where id = p_game_id for update;
  if not found then
    raise exception 'game_not_found' using errcode = 'P0002';
  end if;
  if v_game.status not in ('open', 'full', 'teams_made') or v_game.date_time < now() then
    raise exception 'game_closed' using errcode = 'P0001';
  end if;

  -- Existing name is kept: knowing someone's number shouldn't let you rename them.
  insert into public.players (group_id, name, phone, preferred_position)
  values (v_game.group_id, btrim(p_name), v_phone, p_position)
  on conflict (group_id, phone) do update
    set preferred_position = excluded.preferred_position
  returning id into v_player_id;

  select * into v_existing
  from public.participations
  where game_id = v_game.id and player_id = v_player_id
  for update;

  -- Already in: just update the position.
  if v_existing.id is not null and v_existing.state = 'active' then
    update public.participations set position = p_position where id = v_existing.id;
    return private.participation_json(v_existing.id);
  end if;

  select
    count(*) filter (where role = 'confirmed' and state = 'active'),
    count(*) filter (where role = 'backup'    and state = 'active')
  into v_confirmed, v_backups
  from public.participations
  where game_id = v_game.id;

  -- Backups already waiting get the open slot first (the organizer picks
  -- between them), so a late joiner never jumps the line.
  if v_confirmed < v_game.slots and v_backups = 0 then
    v_role := 'confirmed';
    v_order := null;
  else
    v_role := 'backup';
    select coalesce(max(backup_order), 0) + 1 into v_order
    from public.participations where game_id = v_game.id;
  end if;

  -- Someone who dropped out (unreplaced) and comes back takes their own slot.
  v_reclaiming := v_existing.id is not null
                  and v_existing.state = 'dropped'
                  and v_existing.role = 'confirmed'
                  and v_role = 'confirmed';

  if v_existing.id is not null then
    -- Rejoining after dropping out.
    update public.participations
    set position       = p_position,
        role           = v_role,
        backup_order   = v_order,
        state          = 'active',
        dropped_at     = null,
        late_dropout   = false,
        replaced_by    = null,
        joined_at      = now(),
        payment_status = case
          when payment_status in ('claimed', 'confirmed') then payment_status
          when v_role = 'confirmed' then 'unpaid'::public.payment_status
          else 'not_owed'::public.payment_status
        end
    where id = v_existing.id
    returning id into v_part_id;
  else
    insert into public.participations (game_id, player_id, position, role, backup_order, payment_status)
    values (
      v_game.id, v_player_id, p_position, v_role, v_order,
      case when v_role = 'confirmed' then 'unpaid'::public.payment_status
           else 'not_owed'::public.payment_status end
    )
    returning id into v_part_id;
  end if;

  -- A newcomer filling a slot someone dropped: that dropper no longer owes.
  if v_role = 'confirmed' and not v_reclaiming then
    update public.participations
    set state = 'replaced',
        replaced_by = v_player_id,
        payment_status = case when payment_status in ('claimed', 'confirmed')
                              then payment_status else 'not_owed' end
    where id = (
      select id from public.participations
      where game_id = v_game.id and role = 'confirmed' and state = 'dropped'
        and player_id <> v_player_id
      order by dropped_at
      limit 1
    );
  end if;

  perform private.refresh_fill_status(v_game.id);
  return private.participation_json(v_part_id);
end;
$$;

-- Back out. A confirmed player who drops keeps owing the share unless someone
-- takes the slot. With exactly one backup waiting, they're swapped in
-- automatically; with several, the organizer chooses (swap_in_backup).
-- Within 12 h of kickoff it's flagged as a late dropout.
create function public.drop_out(p_game_id uuid, p_phone text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_game    public.games;
  v_part    public.participations;
  v_backups uuid[];
begin
  select * into v_game from public.games where id = p_game_id for update;
  if not found then
    raise exception 'game_not_found' using errcode = 'P0002';
  end if;
  if v_game.status not in ('open', 'full', 'teams_made') then
    raise exception 'game_closed' using errcode = 'P0001';
  end if;

  select pa.* into v_part
  from public.participations pa
  join public.players p on p.id = pa.player_id
  where pa.game_id = v_game.id
    and p.phone = public.normalize_phone(p_phone)
    and pa.state = 'active'
  for update of pa;
  if v_part.id is null then
    raise exception 'not_joined' using errcode = 'P0002';
  end if;

  if v_part.role = 'backup' then
    update public.participations
    set state = 'dropped',
        dropped_at = now(),
        payment_status = case when payment_status in ('claimed', 'confirmed')
                              then payment_status else 'not_owed' end
    where id = v_part.id;
  else
    update public.participations
    set state = 'dropped',
        dropped_at = now(),
        late_dropout = now() > v_game.date_time - interval '12 hours'
    where id = v_part.id;

    select array_agg(id order by backup_order) into v_backups
    from public.participations
    where game_id = v_game.id and role = 'backup' and state = 'active';

    if cardinality(v_backups) = 1 then
      perform private.swap_in_backup(v_part.id, v_backups[1]);
    end if;
  end if;

  perform private.refresh_fill_status(v_game.id);
  return private.participation_json(v_part.id);
end;
$$;

-- "I've paid". The organizer confirms it in the app.
create function public.claim_payment(p_game_id uuid, p_phone text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_part_id uuid;
begin
  update public.participations pa
  set payment_status = 'claimed'
  from public.players p
  where p.id = pa.player_id
    and pa.game_id = p_game_id
    and p.phone = public.normalize_phone(p_phone)
    and pa.payment_status = 'unpaid'
  returning pa.id into v_part_id;

  if v_part_id is null then
    -- Already claimed / confirmed / not owed: return current state unchanged.
    select pa.id into v_part_id
    from public.participations pa
    join public.players p on p.id = pa.player_id
    where pa.game_id = p_game_id and p.phone = public.normalize_phone(p_phone);
    if v_part_id is null then
      raise exception 'not_joined' using errcode = 'P0002';
    end if;
  end if;

  return private.participation_json(v_part_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Organizer RPC: choose which backup takes a dropped player's slot.
-- ---------------------------------------------------------------------------
create function public.swap_in_backup(p_dropped_id uuid, p_backup_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_game_id uuid;
begin
  select game_id into v_game_id from public.participations where id = p_dropped_id;
  if v_game_id is null or not public.is_group_admin(public.game_group_id(v_game_id)) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;

  perform 1 from public.games where id = v_game_id for update;
  perform private.swap_in_backup(p_dropped_id, p_backup_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
revoke execute on all functions in schema private from public, anon, authenticated;

revoke execute on function
  public.get_join_page(uuid, text),
  public.join_game(uuid, text, text, public.player_position),
  public.drop_out(uuid, text),
  public.claim_payment(uuid, text),
  public.swap_in_backup(uuid, uuid)
from public;

grant execute on function
  public.get_join_page(uuid, text),
  public.join_game(uuid, text, text, public.player_position),
  public.drop_out(uuid, text),
  public.claim_payment(uuid, text)
to anon, authenticated;

grant execute on function public.swap_in_backup(uuid, uuid) to authenticated;
