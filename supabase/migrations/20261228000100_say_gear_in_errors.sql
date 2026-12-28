-- The app is called Gear (GearForge is the project's name). Eleven functions
-- still said GearForge in their error messages. Each is made again exactly as
-- it was, with only that wording changed; "create or replace" keeps the
-- grants, the owner and the comments.

create or replace function gear.redeem_invite(p_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_invite_id int;
begin
  if auth.uid() is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  -- One setup at a time per person, so two tabs can't use up two invites.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.redeem_invite:' || auth.uid()::text, 0));
  if exists (select 1 from gear.profile_setting s where s.profile_id = auth.uid()) then
    return;
  end if;
  if pg_catalog.btrim(coalesce(p_code, '')) = '' then
    if not forge_private.is_app_admin() then
      raise exception 'Gear is invite-only during the beta' using errcode = '42501';
    end if;
  else
    update gear.invite i
    set used_by = auth.uid(), used_at = pg_catalog.now()
    where i.code = pg_catalog.btrim(p_code) and i.used_at is null and i.revoked_at is null
    returning i.id into v_invite_id;
    if v_invite_id is null then
      raise exception 'Gear is invite-only during the beta' using errcode = '42501';
    end if;
  end if;
  insert into gear.profile_setting (profile_id) values (auth.uid());
end;
$$;

create or replace function gear.admin_create_invite(p_note text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code text;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  v_code := pg_catalog.translate(
    pg_catalog.rtrim(pg_catalog.encode(extensions.gen_random_bytes(16), 'base64'), '='), '+/', '-_');
  insert into gear.invite (code, note, created_by)
  values (v_code, nullif(pg_catalog.btrim(p_note), ''), auth.uid());
  return v_code;
end;
$$;

create or replace function gear.admin_list_invites()
returns table (
  invite_id int,
  code text,
  note text,
  status text,
  created_at timestamptz,
  created_by_name text,
  used_at timestamptz,
  used_by_email text,
  revoked_at timestamptz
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
  select i.id,
         case when i.used_at is null and i.revoked_at is null then i.code end,
         i.note,
         case when i.used_at is not null then 'used' when i.revoked_at is not null then 'revoked' else 'pending' end,
         i.created_at,
         cp.display_name,
         i.used_at,
         uu.email::text,
         i.revoked_at
  from gear.invite i
  left join public.profile cp on cp.id = i.created_by
  left join auth.users uu on uu.id = i.used_by
  order by i.created_at desc, i.id desc;
end;
$$;

create or replace function gear.admin_revoke_invite(p_invite_id int)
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
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  update gear.invite i set revoked_at = pg_catalog.now()
  where i.id = p_invite_id and i.used_at is null and i.revoked_at is null;
  if not found then
    raise exception 'there is no pending invite %', p_invite_id using errcode = '22023';
  end if;
end;
$$;

create or replace function gear.admin_users()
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
    raise exception 'your access to Gear is paused' using errcode = '42501';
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

create or replace function gear.admin_report()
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
    raise exception 'your access to Gear is paused' using errcode = '42501';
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

create or replace function gear.admin_set_admin(p_profile_id uuid, p_is_admin boolean)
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
    raise exception 'your access to Gear is paused' using errcode = '42501';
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

create or replace function gear.admin_set_suspended(p_profile_id uuid, p_is_suspended boolean)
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
    raise exception 'your access to Gear is paused' using errcode = '42501';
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
    raise exception 'person % doesn''t use Gear', p_profile_id using errcode = '22023';
  end if;
end;
$$;

create or replace function gear.admin_add_type(p_name text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_key text;
  v_type_id int;
  v_traits int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a type name has 1 to 60 characters' using errcode = '22023';
  end if;
  v_key := pg_catalog.btrim(pg_catalog.regexp_replace(pg_catalog.lower(v_name), '[^a-z0-9]+', '_', 'g'), '_');
  if v_key !~ '^[a-z][a-z0-9_]*$' then
    raise exception 'a type name must start with a letter (a to z)' using errcode = '22023';
  end if;
  if exists (select 1 from forge.type t where t.key = v_key) then
    raise exception 'there is already a type with the key %', v_key using errcode = '23505';
  end if;
  insert into forge.type (key, name) values (v_key, v_name) returning id into v_type_id;
  insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
  select v_type_id, tr.id, false, v.sort_order
  from (values ('weight', 1), ('brand', 2), ('model', 3), ('consumable', 4),
               ('purchase_date', 10), ('purchase_price', 11), ('vendor', 12), ('serial_number', 13),
               ('warranty_until', 14), ('condition', 15), ('manual_url', 16)) as v (trait_key, sort_order)
  join forge.trait tr on tr.key = v.trait_key;
  get diagnostics v_traits = row_count;
  if v_traits <> 11 then
    raise exception 'the standard item traits are missing' using errcode = '22023';
  end if;
  return v_key;
end;
$$;

create or replace function gear.admin_rename_type(p_key text, p_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a type name has 1 to 60 characters' using errcode = '22023';
  end if;
  update forge.type t set name = v_name where t.key = p_key;
  if not found then
    raise exception 'there is no type %', p_key using errcode = '22023';
  end if;
end;
$$;

create or replace function gear.save_location(p_name text, p_parent_id int default null, p_location_id int default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_name text;
  v_type_id int;
  v_id int := p_location_id;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a location name has 1 to 60 characters' using errcode = '22023';
  end if;
  select t.id into v_type_id from forge.collection_type t where t.key = 'location';
  if p_parent_id is not null and not exists (
       select 1 from forge.collection c where c.id = p_parent_id and c.collection_type_id = v_type_id) then
    raise exception 'there is no location % to put it in', p_parent_id using errcode = '22023';
  end if;
  if v_id is null then
    insert into forge.collection (collection_type_id, parent_collection_id, name)
    values (v_type_id, p_parent_id, v_name)
    returning id into v_id;
  else
    -- Row level security hides other households' collections, so for them
    -- this updates nothing.
    update forge.collection c set name = v_name, parent_collection_id = p_parent_id
    where c.id = v_id and c.collection_type_id = v_type_id;
    if not found then
      raise exception 'there is no location % to save', v_id using errcode = '22023';
    end if;
  end if;
  return v_id;
end;
$$;
