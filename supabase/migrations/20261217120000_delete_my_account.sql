-- Account deletion (Google Play requires it in the app; docs/PLAN.md §13).
--
-- An organizer deletes their own account from the Group tab. Everything
-- happens in one transaction, so it either all goes or nothing does:
--   1. Groups where they're the only admin are deleted. The foreign keys
--      cascade to players (phones), ratings, games, participations
--      (payments), teams and results.
--   2. In groups that still have another admin (co-organizers, later),
--      only their admin row goes; the group stays with the others.
--   3. Their auth user is deleted (identities and sessions cascade). Any
--      player row still linked to them is unlinked (on delete set null).
--
-- SECURITY DEFINER because deleting from auth.users needs the owner's
-- rights. It only ever acts on auth.uid(), never on an argument, so a
-- caller can't delete anyone else. Players have no login; their data is
-- deleted on request by email (web/privacy.html#delete).

create function public.delete_my_account()
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'Not signed in' using errcode = '28000';
  end if;

  delete from public.groups g
  where exists (
      select 1 from public.group_admins a
      where a.group_id = g.id and a.user_id = v_uid
    )
    and not exists (
      select 1 from public.group_admins o
      where o.group_id = g.id and o.user_id <> v_uid
    );

  delete from public.group_admins where user_id = v_uid;

  delete from auth.users where id = v_uid;
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
