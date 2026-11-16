-- Check-off and contents. A check is per root collection being checked (a
-- job, say), never on the item: collection_check (root, item). A row means
-- checked, no row means not checked. A kit's state is calculated, never stored.

-- Every active collection reachable from the root by both edge types, with
-- its shortest distance. The walk is bounded by the household's collection
-- count (no simple path is longer), and UNION drops repeated rows, so it ends
-- even if a cycle somehow exists. Internal: called only by the definer
-- functions below, so it is not security definer and no API role runs it.
create function forge_private.collection_descendants(p_root_id int)
returns table (collection_id int, depth int)
language sql
stable
set search_path = ''
as $$
  with recursive root as (
    select c.id, c.household_id,
           (select count(*) from forge.collection x where x.household_id = c.household_id) as max_depth
    from forge.collection c where c.id = p_root_id
  ),
  edge (parent_id, child_id) as (
    select c.parent_collection_id, c.id
    from forge.collection c join root on c.household_id = root.household_id
    where c.parent_collection_id is not null and c.is_active
    union all
    select m.parent_collection_id, m.child_collection_id
    from forge.collection_member m
    join forge.collection c on c.id = m.child_collection_id and c.is_active
    join root on c.household_id = root.household_id
  ),
  walk (id, depth) as (
    select root.id, 0 from root
    union
    select e.child_id, w.depth + 1
    from walk w join edge e on e.parent_id = w.id
    where w.depth < (select root.max_depth from root)
  )
  select w.id, min(w.depth)::int from walk w group by w.id;
$$;
revoke execute on function forge_private.collection_descendants(int) from public, anon, authenticated;

-- One flat row per active item under the root. An item reachable by two
-- routes uses the shortest; ties go to the lowest collection id. path is the
-- via collection's name, then its physical ancestors (parent_collection_id),
-- innermost first, joined by ' › ', stopping before the root; empty when the
-- item is directly in the root. No access returns no rows, so it can't reveal
-- that a collection exists. Shared users see physical ancestors' names in
-- path even when they can't read them: knowing where to find it is the point.
create function forge.collection_contents(p_collection_id int)
returns table (
  item_id int,
  item_name text,
  via_collection_id int,
  path text,
  checked_at timestamptz,
  checked_by uuid
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Authorization, once, before anything is read.
  if not forge_private.can_read_collection(p_collection_id) then
    return;
  end if;
  return query
  with recursive reach as (
    select d.collection_id, d.depth from forge_private.collection_descendants(p_collection_id) d
  ),
  best as (
    select distinct on (ic.item_id) ic.item_id, ic.collection_id as via_id
    from reach r
    join forge.item_collection ic on ic.collection_id = r.collection_id
    join forge.item i on i.id = ic.item_id and i.is_active
    order by ic.item_id, r.depth, ic.collection_id
  ),
  up (via_id, collection_id, name, step) as (
    select b.via_id, c.id, c.name, 0
    from (select distinct best.via_id from best) b
    join forge.collection c on c.id = b.via_id
    where b.via_id <> p_collection_id
    union all
    select up.via_id, p.id, p.name, up.step + 1
    from up
    join forge.collection c on c.id = up.collection_id
    join forge.collection p on p.id = c.parent_collection_id
    where p.id <> p_collection_id and up.step < 100
  ),
  via_path as (
    select up.via_id, string_agg(up.name, ' › ' order by up.step) as path
    from up group by up.via_id
  )
  select b.item_id, i.name, b.via_id, coalesce(vp.path, ''), cc.checked_at, cc.checked_by
  from best b
  join forge.item i on i.id = b.item_id
  left join via_path vp on vp.via_id = b.via_id
  left join forge.collection_check cc on cc.collection_id = p_collection_id and cc.item_id = b.item_id;
end;
$$;
revoke execute on function forge.collection_contents(int) from public, anon;
grant execute on function forge.collection_contents(int) to authenticated;

-- Tick or untick one item while checking a root. The caller must be able to
-- check the root (a household member, or an editor share on it or above it),
-- and the item must be under the root. Ticking an already-ticked item keeps
-- the original time. checked_by is the caller (the audit trigger), whatever
-- the client sends.
create function forge.set_item_checked(p_collection_id int, p_item_id int, p_is_checked boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Authorization first.
  if not forge_private.can_check_collection(p_collection_id) then
    raise exception 'not allowed to check collection %', p_collection_id using errcode = '42501';
  end if;
  if not exists (select 1 from forge.collection_contents(p_collection_id) cc where cc.item_id = p_item_id) then
    raise exception 'item % is not under collection %', p_item_id, p_collection_id using errcode = '22023';
  end if;
  if p_is_checked then
    insert into forge.collection_check (collection_id, item_id, checked_at, checked_by)
    values (p_collection_id, p_item_id, pg_catalog.now(), auth.uid())
    on conflict (collection_id, item_id) do nothing;
  else
    delete from forge.collection_check cc
    where cc.collection_id = p_collection_id and cc.item_id = p_item_id;
  end if;
end;
$$;
revoke execute on function forge.set_item_checked(int, int, boolean) from public, anon;
grant execute on function forge.set_item_checked(int, int, boolean) to authenticated;

-- The one-tap kit tick: every item under the sub-collection, while checking
-- the root, in one statement. The sub-collection must be the root or under
-- it. Returns how many items changed state.
create function forge.set_collection_checked(p_collection_id int, p_sub_collection_id int, p_is_checked boolean)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count int;
begin
  -- Authorization first.
  if not forge_private.can_check_collection(p_collection_id) then
    raise exception 'not allowed to check collection %', p_collection_id using errcode = '42501';
  end if;
  if not exists (select 1 from forge_private.collection_descendants(p_collection_id) d
                 where d.collection_id = p_sub_collection_id) then
    raise exception 'collection % is not under collection %', p_sub_collection_id, p_collection_id using errcode = '22023';
  end if;
  if p_is_checked then
    insert into forge.collection_check (collection_id, item_id, checked_at, checked_by)
    select p_collection_id, cc.item_id, pg_catalog.now(), auth.uid()
    from forge.collection_contents(p_sub_collection_id) cc
    on conflict (collection_id, item_id) do nothing;
  else
    delete from forge.collection_check k
    where k.collection_id = p_collection_id
      and k.item_id in (select cc.item_id from forge.collection_contents(p_sub_collection_id) cc);
  end if;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;
revoke execute on function forge.set_collection_checked(int, int, boolean) from public, anon;
grant execute on function forge.set_collection_checked(int, int, boolean) to authenticated;
