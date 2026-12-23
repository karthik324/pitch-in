-- Removing players (Players tab → player sheet → Remove from group).
--
-- Two kinds of removal:
--   * Hide (players.removed_at): for anyone who has been in a game. They
--     leave the Players list and the player count, but their games,
--     payments, teams, results and ratings stay, so history and stats
--     don't change. Joining again from a link brings them back
--     (join_game below); the organizer adding the same phone by hand
--     does too (app side).
--   * Delete: only for players who have never been in a game (added by
--     mistake). Deleting anyone else would cascade away their
--     participations, so the delete policy refuses it. The organizer's own
--     profile can't be deleted either.

alter table public.players add column removed_at timestamptz;

comment on column public.players.removed_at is
  'Set when the organizer removes the player; null while active. History is kept.';

-- Delete: admins, never their own profile, never anyone with games -------------

drop policy "admins delete players" on public.players;

create policy "admins delete players with no games" on public.players
  for delete to authenticated
  using (
    public.is_group_admin(group_id)
    and user_id is null
    and not exists (
      select 1 from public.participations pa
      where pa.player_id = players.id
         or pa.replaced_by = players.id
    )
  );

-- join_game: unchanged except that rejoining clears removed_at -----------------
-- (create or replace keeps the existing grants.)

create or replace function public.join_game(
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
  -- A player the organizer removed comes back by joining again.
  on conflict (group_id, phone) do update
    set preferred_position = excluded.preferred_position,
        removed_at = null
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
