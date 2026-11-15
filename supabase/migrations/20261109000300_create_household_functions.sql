-- First use: app data is created when a signed-in user first needs it, never
-- at sign-up. These are the only ways a household is created.

-- ensure_profile(): idempotent and safe under concurrent calls. Always returns
-- a valid default household id for the caller, creating whatever is missing:
-- the profile (for users who existed before the model), the profile_setting,
-- and, with no memberships at all, a personal household owned by the caller.
-- When everything is already valid it changes nothing.
create function forge.ensure_profile()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_household_id int;
  v_name text;
begin
  -- Authorization: a signed-in user, acting only on their own rows.
  if v_uid is null then
    raise exception 'ensure_profile() needs a signed-in user' using errcode = '42501';
  end if;
  -- Concurrent calls for the same user queue here, so only one creates anything.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('forge.ensure_profile:' || v_uid::text, 0));

  insert into public.profile (id, display_name)
  select u.id, u.raw_user_meta_data ->> 'display_name'
  from auth.users u
  where u.id = v_uid
  on conflict (id) do nothing;
  if not exists (select 1 from public.profile p where p.id = v_uid) then
    raise exception 'no auth user for the caller' using errcode = '42501';
  end if;

  insert into forge.profile_setting (profile_id) values (v_uid)
  on conflict (profile_id) do nothing;

  select s.default_household_id into v_household_id
  from forge.profile_setting s where s.profile_id = v_uid;
  if v_household_id is not null and exists (
       select 1 from forge.household_member m
       where m.household_id = v_household_id and m.profile_id = v_uid) then
    return v_household_id;
  end if;

  select m.household_id into v_household_id
  from forge.household_member m
  where m.profile_id = v_uid
  order by m.joined_at, m.household_id
  limit 1;

  if v_household_id is null then
    select nullif(pg_catalog.btrim(p.display_name), '') into v_name
    from public.profile p where p.id = v_uid;
    insert into forge.household (name)
    values (coalesce(v_name || '''s household', 'My household'))
    returning id into v_household_id;
    insert into forge.household_member (household_id, profile_id, role)
    values (v_household_id, v_uid, 'owner');
  end if;

  update forge.profile_setting s set default_household_id = v_household_id
  where s.profile_id = v_uid;
  return v_household_id;
end;
$$;
revoke execute on function forge.ensure_profile() from public, anon;
grant execute on function forge.ensure_profile() to authenticated;

-- create_household(): makes a household with the caller as its owner.
create function forge.create_household(p_name text)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_household_id int;
begin
  -- Authorization: a signed-in user, who becomes the owner.
  if v_uid is null then
    raise exception 'create_household() needs a signed-in user' using errcode = '42501';
  end if;
  insert into public.profile (id, display_name)
  select u.id, u.raw_user_meta_data ->> 'display_name'
  from auth.users u
  where u.id = v_uid
  on conflict (id) do nothing;

  insert into forge.household (name) values (p_name) returning id into v_household_id;
  insert into forge.household_member (household_id, profile_id, role)
  values (v_household_id, v_uid, 'owner');
  return v_household_id;
end;
$$;
revoke execute on function forge.create_household(text) from public, anon;
grant execute on function forge.create_household(text) to authenticated;
