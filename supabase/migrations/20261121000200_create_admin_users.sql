-- v1.1 (spec 2026-11-21, sections 3, 4 and 6): the admin's user list, the
-- report, and making someone an admin or suspending them.
--
-- Privacy: these functions return who people are (email, display name),
-- which apps they use, their flags, dates and counts. They never return the
-- name or contents of anyone's items, kits or trips (01800 checks every
-- result column).

-- Everyone who uses GearForge (has finished setup: a gear.profile_setting
-- row), one row each, by email. Counts cover the households they belong to,
-- archived rows included. last_change_at is the newest created_at or
-- updated_at across those items and lists. (Which other apps a person uses
-- is left out of v1.1: decisions file, D2.)
create function gear.admin_users()
returns table (
  profile_id uuid,
  email text,
  display_name text,
  is_admin boolean,
  is_suspended boolean,
  created_at timestamptz,
  last_sign_in_at timestamptz,
  item_count int,
  kit_count int,
  trip_count int,
  last_change_at timestamptz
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  return query
  select p.id,
         u.email::text,
         p.display_name,
         p.is_admin,
         s.is_suspended,
         u.created_at,
         u.last_sign_in_at,
         (select count(*)::int from forge.item i
          where i.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'kit'
            and c.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'trip'
            and c.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
         greatest(
           (select max(greatest(i.created_at, i.updated_at)) from forge.item i
            where i.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)),
           (select max(greatest(c.created_at, c.updated_at)) from forge.collection c
            where c.household_id in (select m.household_id from forge.household_member m where m.profile_id = p.id)))
  from gear.profile_setting s
  join public.profile p on p.id = s.profile_id
  join auth.users u on u.id = p.id
  order by u.email collate "C", p.id;
end;
$$;
revoke execute on function gear.admin_users() from public, anon;
grant execute on function gear.admin_users() to authenticated;

-- The report's totals (spec section 6), one row. The people figures come
-- from gear.admin_users(): active means signed in within the last 7 or 30
-- days. Items, kits and trips are counted once per household, across the
-- households that have at least one GearForge user, so a household shared by
-- two people is not counted twice. The per-person grid is gear.admin_users().
create function gear.admin_report()
returns table (
  gear_user_count int,
  active_7_day_count int,
  active_30_day_count int,
  suspended_count int,
  admin_count int,
  invite_pending_count int,
  invite_used_count int,
  item_count int,
  kit_count int,
  trip_count int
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  return query
  select count(*)::int,
         (count(*) filter (where a.last_sign_in_at >= pg_catalog.now() - interval '7 days'))::int,
         (count(*) filter (where a.last_sign_in_at >= pg_catalog.now() - interval '30 days'))::int,
         (count(*) filter (where a.is_suspended))::int,
         (count(*) filter (where a.is_admin))::int,
         (select count(*)::int from gear.invite i where i.used_at is null and i.revoked_at is null),
         (select count(*)::int from gear.invite i where i.used_at is not null),
         (select count(*)::int from forge.item i
          where i.household_id in (select m.household_id from forge.household_member m
                                   join gear.profile_setting s on s.profile_id = m.profile_id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'kit'
            and c.household_id in (select m.household_id from forge.household_member m
                                   join gear.profile_setting s on s.profile_id = m.profile_id)),
         (select count(*)::int from forge.collection c join forge.collection_type t on t.id = c.collection_type_id
          where t.key = 'trip'
            and c.household_id in (select m.household_id from forge.household_member m
                                   join gear.profile_setting s on s.profile_id = m.profile_id))
  from gear.admin_users() a;
end;
$$;
revoke execute on function gear.admin_report() from public, anon;
grant execute on function gear.admin_report() to authenticated;

-- Make someone an admin, or remove it. public.profile.is_admin is ForgeDB's
-- one admin flag, so this also decides who may write the vocabulary. Nobody
-- can leave the project with no admin, and an admin can't remove their own
-- flag (another admin must). A suspended person can't be made an admin
-- (unsuspend them first), so nobody is ever both (decisions file, D25). One
-- change at a time, with gear.admin_set_suspended, so two admins can't undo
-- each other's guards at the same moment.
create function gear.admin_set_admin(p_profile_id uuid, p_is_admin boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if p_is_admin is null then
    raise exception 'p_is_admin must be true or false' using errcode = '22023';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.admin_set_admin', 0));
  -- Asked again after the lock: another admin may have just removed ours.
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if not exists (select 1 from public.profile p where p.id = p_profile_id) then
    raise exception 'there is no person %', p_profile_id using errcode = '22023';
  end if;
  if not p_is_admin
     and not exists (select 1 from public.profile p where p.is_admin and p.id <> p_profile_id) then
    raise exception 'the last admin can''t be removed' using errcode = '23514';
  end if;
  if not p_is_admin and p_profile_id = auth.uid() then
    raise exception 'you can''t remove your own admin flag; ask another admin' using errcode = '42501';
  end if;
  if p_is_admin and exists (select 1 from gear.profile_setting s where s.profile_id = p_profile_id and s.is_suspended) then
    raise exception 'a suspended person can''t be made an admin; unsuspend them first' using errcode = '23514';
  end if;
  update public.profile p set is_admin = p_is_admin where p.id = p_profile_id;
end;
$$;
revoke execute on function gear.admin_set_admin(uuid, boolean) from public, anon;
grant execute on function gear.admin_set_admin(uuid, boolean) to authenticated;

-- Suspend or unsuspend someone in GearForge. Only a GearForge user (one with
-- a settings row) can be, never the caller themselves, and never an admin:
-- remove their admin flag first (decisions file, D25), because ForgeDB's own
-- vocabulary policies ignore suspend. It takes gear.admin_set_admin's lock
-- and asks again after it, so a "make admin" and a "suspend" of the same
-- person, at the same moment, can't both succeed.
create function gear.admin_set_suspended(p_profile_id uuid, p_is_suspended boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if p_is_suspended is null then
    raise exception 'p_is_suspended must be true or false' using errcode = '22023';
  end if;
  if p_profile_id = auth.uid() then
    raise exception 'you can''t suspend or unsuspend yourself' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.admin_set_admin', 0));
  -- Asked again after the lock: another admin may have just changed ours.
  if not forge_private.is_app_admin() or gear.is_caller_suspended() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if p_is_suspended and exists (select 1 from public.profile p where p.id = p_profile_id and p.is_admin) then
    raise exception 'an admin can''t be suspended; remove their admin flag first' using errcode = '23514';
  end if;
  update gear.profile_setting s set is_suspended = p_is_suspended where s.profile_id = p_profile_id;
  if not found then
    raise exception 'person % doesn''t use GearForge', p_profile_id using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_set_suspended(uuid, boolean) from public, anon;
grant execute on function gear.admin_set_suspended(uuid, boolean) to authenticated;
