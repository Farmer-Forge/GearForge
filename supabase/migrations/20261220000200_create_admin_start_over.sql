-- v1.10 (spec 2026-12-20, section 7): an admin starts over. Their household,
-- and everything in it, is deleted, and they go through first-time setup
-- again from an empty account, as a new person would.
--
-- The household comes only from the caller's own default
-- (forge.profile_setting.default_household_id): the function takes no
-- argument, so nothing can point it at another household. It refuses while
-- anyone else shares the household, when the caller isn't its owner, when
-- the caller belongs to any other household, and while the household still
-- has photo files in Storage that the caller could remove (the app removes
-- them first, while the caller is still a member, because the bucket's
-- delete policy needs that). A file the bucket's policies already hide from
-- every member (its item is gone, or its path isn't a photo path) can't be
-- removed by anyone in the app, so it doesn't stop a start over. Every
-- refusal but the files' is also gear.admin_check_start_over(), which the
-- app asks before it removes any file.
--
-- It deletes the forge.household row itself, which ForgeDB cascades to its
-- gear, lists, care tasks, events, photo rows, sources and needs. It never
-- deletes the membership first: forge_private.keep_household_owner()
-- refuses removing a household's last owner while the household exists,
-- and lets the cascade through once the household row is gone. Then
-- forge_private.repoint_default_household() leaves the caller's default
-- null, and forge.ensure_profile() makes a fresh household on the next
-- load. Deleting the caller's gear.profile_setting row means they aren't
-- set up; their kit requests name kits that are gone, so they go too. Their
-- profile, admin flag, invites and sign-in stay.
-- Every refusal but the photo files', with nothing deleted: the app asks
-- this before it removes a single file, so a start over that would be
-- refused (a shared household, above all) never costs anyone a photo.
-- Returns the household that would be deleted, for the app to take the
-- files from.
create function gear.admin_check_start_over()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid;
  v_household_id int;
  v_role text;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  v_uid := auth.uid();
  select s.default_household_id into v_household_id from forge.profile_setting s where s.profile_id = v_uid;
  if v_household_id is null then
    raise exception 'you have no household to start over from' using errcode = '22023';
  end if;
  perform 1 from forge.household h where h.id = v_household_id for update;
  if not found then
    raise exception 'you have no household to start over from' using errcode = '22023';
  end if;
  select m.role into v_role from forge.household_member m where m.household_id = v_household_id and m.profile_id = v_uid;
  if v_role is distinct from 'owner' then
    raise exception 'only the owner can start over' using errcode = '22023';
  end if;
  if exists (select 1 from forge.household_member m where m.household_id = v_household_id and m.profile_id <> v_uid) then
    raise exception 'someone else shares this gear, so it can''t be deleted' using errcode = '22023';
  end if;
  if exists (select 1 from forge.household_member m where m.profile_id = v_uid and m.household_id <> v_household_id) then
    raise exception 'you are also a member of someone else''s gear, so starting over isn''t possible' using errcode = '22023';
  end if;
  return v_household_id;
end;
$$;
revoke execute on function gear.admin_check_start_over() from public, anon;
grant execute on function gear.admin_check_start_over() to authenticated;

create function gear.admin_start_over()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid;
  v_household_id int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  v_uid := auth.uid();
  -- The lock forge.ensure_profile() takes, so it can't run in between.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('forge.ensure_profile:' || v_uid::text, 0));
  -- The same refusals the app asked about first, again now that the lock is held.
  v_household_id := gear.admin_check_start_over();
  if exists (select 1 from storage.objects o
             where o.bucket_id = 'item-photos' and o.name like v_household_id::text || '/%'
               and gear.is_photo_path_mine(o.name)) then
    raise exception 'remove the photo files first' using errcode = '22023';
  end if;
  delete from forge.household h where h.id = v_household_id;
  delete from gear.kit_request r where r.profile_id = v_uid;
  delete from gear.profile_setting s where s.profile_id = v_uid;
end;
$$;
revoke execute on function gear.admin_start_over() from public, anon;
grant execute on function gear.admin_start_over() to authenticated;
