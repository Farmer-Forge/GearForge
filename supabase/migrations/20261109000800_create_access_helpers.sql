-- Access helpers for RLS policies. All security definer and stable, in
-- forge_private (never in [api] schemas, so the API can't call them), each
-- answering one question about the caller, auth.uid(). With no signed-in
-- user every one of them answers false: that is the authorization check.
-- Ancestors means both edge types: parent_collection_id and collection_member.

create function forge_private.is_app_admin()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    return false;
  end if;
  return coalesce((select p.is_admin from public.profile p where p.id = auth.uid()), false);
end;
$$;

-- Role order: member < admin < owner.
create function forge_private.is_household_member(p_household_id int, p_min_role text default 'member')
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or p_household_id is null then
    return false;
  end if;
  return exists (
    select 1 from forge.household_member m
    where m.household_id = p_household_id
      and m.profile_id = auth.uid()
      and case m.role when 'owner' then 3 when 'admin' then 2 else 1 end
          >= case p_min_role when 'owner' then 3 when 'admin' then 2 else 1 end);
end;
$$;

-- The collection and every ancestor of it, by both edge types.
-- Not a policy helper and not security definer: only the definer helpers
-- below call it (so it runs as their owner), and no API role may execute it.
create function forge_private.collection_ancestors(p_collection_id int)
returns table (collection_id int)
language sql
stable
set search_path = ''
as $$
  with recursive up (id) as (
    select p_collection_id
    union
    select e.parent_id
    from up
    join lateral (
      select c.parent_collection_id as parent_id from forge.collection c
      where c.id = up.id and c.parent_collection_id is not null
      union all
      select m.parent_collection_id from forge.collection_member m
      where m.child_collection_id = up.id
    ) e on true
  )
  select up.id from up;
$$;

create function forge_private.can_read_collection(p_collection_id int)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or p_collection_id is null then
    return false;
  end if;
  -- The common case first: a member of the collection's household.
  if forge_private.is_household_member((select c.household_id from forge.collection c where c.id = p_collection_id)) then
    return true;
  end if;
  return exists (
    select 1 from forge_private.collection_ancestors(p_collection_id) a
    join forge.collection_share s on s.collection_id = a.collection_id
    where s.profile_id = auth.uid());
end;
$$;

create function forge_private.can_check_collection(p_collection_id int)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or p_collection_id is null then
    return false;
  end if;
  if forge_private.is_household_member((select c.household_id from forge.collection c where c.id = p_collection_id)) then
    return true;
  end if;
  return exists (
    select 1 from forge_private.collection_ancestors(p_collection_id) a
    join forge.collection_share s on s.collection_id = a.collection_id
    where s.profile_id = auth.uid() and s.role = 'editor');
end;
$$;

create function forge_private.can_read_item(p_item_id int)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or p_item_id is null then
    return false;
  end if;
  if forge_private.is_household_member((select i.household_id from forge.item i where i.id = p_item_id)) then
    return true;
  end if;
  return exists (
    select 1 from forge.item_collection ic
    where ic.item_id = p_item_id and forge_private.can_read_collection(ic.collection_id));
end;
$$;

-- Yourself; anyone in a household with you; and, for a share on collection C
-- (the exact collection, not its ancestors), C's share holders with each
-- other, and a holder with the members of C's household.
create function forge_private.can_see_profile(p_profile_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null or p_profile_id is null then
    return false;
  end if;
  if p_profile_id = v_uid then
    return true;
  end if;
  return exists (
      select 1 from forge.household_member mine
      join forge.household_member theirs on theirs.household_id = mine.household_id
      where mine.profile_id = v_uid and theirs.profile_id = p_profile_id)
    or exists (  -- co-holders of a share on the same collection
      select 1 from forge.collection_share mine
      join forge.collection_share theirs on theirs.collection_id = mine.collection_id
      where mine.profile_id = v_uid and theirs.profile_id = p_profile_id)
    or exists (  -- they hold a share on a collection of my household
      select 1 from forge.collection_share s
      join forge.collection c on c.id = s.collection_id
      join forge.household_member m on m.household_id = c.household_id
      where s.profile_id = p_profile_id and m.profile_id = v_uid)
    or exists (  -- I hold a share on a collection of their household
      select 1 from forge.collection_share s
      join forge.collection c on c.id = s.collection_id
      join forge.household_member m on m.household_id = c.household_id
      where s.profile_id = v_uid and m.profile_id = p_profile_id);
end;
$$;

revoke execute on function forge_private.is_app_admin(), forge_private.is_household_member(int, text),
  forge_private.collection_ancestors(int), forge_private.can_read_collection(int),
  forge_private.can_check_collection(int), forge_private.can_read_item(int),
  forge_private.can_see_profile(uuid) from public, anon;
grant execute on function forge_private.is_app_admin(), forge_private.is_household_member(int, text),
  forge_private.can_read_collection(int), forge_private.can_check_collection(int),
  forge_private.can_read_item(int), forge_private.can_see_profile(uuid) to authenticated;
