-- v1.16 (spec 2026-12-28, section 3): people who opened Gear signed in but
-- haven't finished setup, for the admin's user page. Gear runs
-- forge.ensure_profile() on every signed-in load, before the invite check,
-- so a forge.profile_setting row with no gear.profile_setting row means
-- someone stopped at the invite. Admins are left out: Start over removes
-- their settings row, and they need no invite.
--
-- A function of its own, because gear.admin_report() counts the rows of
-- gear.admin_users(). Privacy: who they are and dates, nothing else.
create function gear.admin_waiting_people()
returns table (
  profile_id uuid,
  email text,
  display_name text,
  signed_up_at timestamptz,
  first_opened_at timestamptz,
  last_sign_in_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  return query
  select p.id, u.email::text, p.display_name, u.created_at, f.created_at, u.last_sign_in_at
  from forge.profile_setting f
  join public.profile p on p.id = f.profile_id
  join auth.users u on u.id = p.id
  where not p.is_admin
    and not exists (select 1 from gear.profile_setting s where s.profile_id = f.profile_id)
  order by f.created_at desc, p.id;
end;
$$;
revoke execute on function gear.admin_waiting_people() from public, anon;
grant execute on function gear.admin_waiting_people() to authenticated;
