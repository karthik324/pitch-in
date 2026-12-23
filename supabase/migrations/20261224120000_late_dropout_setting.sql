-- Late-dropout window per group (Group tab → Group rules).
--
-- Dropping out within this many hours of kickoff flags the dropout as late.
-- It's a label only; payments don't change (PLAN.md §4.3). 12 is the
-- default (the old fixed value); 0 turns it off. Each dropout is flagged
-- when it happens, so changing the setting doesn't relabel past ones.

alter table public.groups
  add column late_dropout_hours smallint not null default 12
    check (late_dropout_hours between 0 and 72);

-- The existing "admins update their groups" policy and grants cover saving it.

-- get_join_page: unchanged except the game also carries the group's window,
-- so the join page can warn before a late dropout. -----------------------------
-- (create or replace keeps the existing grants.)

create or replace function public.get_join_page(p_game_id uuid, p_phone text default null)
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
      'status',           g.status,
      'late_dropout_hours', gr.late_dropout_hours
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

-- drop_out: unchanged except the window comes from the group. ----------------

create or replace function public.drop_out(p_game_id uuid, p_phone text)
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
  v_hours   smallint;
begin
  select * into v_game from public.games where id = p_game_id for update;
  if not found then
    raise exception 'game_not_found' using errcode = 'P0002';
  end if;
  if v_game.status not in ('open', 'full', 'teams_made') then
    raise exception 'game_closed' using errcode = 'P0001';
  end if;
  select late_dropout_hours into v_hours from public.groups where id = v_game.group_id;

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
        -- 0 = Off: never flagged.
        late_dropout = v_hours > 0
                       and now() > v_game.date_time - make_interval(hours => v_hours)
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
