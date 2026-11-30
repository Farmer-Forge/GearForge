-- v1.4 (spec 2026-11-28): storage locations. A location is a collection of
-- type 'location' (Garage, then Shelf 2 inside it, then Blue bin): ForgeDB's
-- collections already nest, refuse cycles and keep one household, and move
-- their children up when deleted. An item's location is one item_collection
-- row from the item to a location, the same link kits and trips use. No
-- ForgeDB change: the type is vocabulary data, and the two functions below
-- are GearForge's.
--
-- Both functions are security invoker, like gear.save_item, so ForgeDB's row
-- level security decides what the caller may see and change, and they start
-- with the same two refusals (42501): a suspended caller, and one who never
-- finished setup.

insert into forge.collection_type (key, name) values
  ('location', 'Location')
on conflict (key) do nothing;

-- Adds a location (p_location_id null) or renames and moves one, and returns
-- its id. The name is trimmed and has 1 to 60 characters; the parent is null
-- (top level) or a location the caller can see. Refused (22023) for a bad
-- name, a parent that isn't such a location, or a location the caller can't
-- see. A move into itself, or into a location inside it, is refused by
-- ForgeDB's cycle check (23514).
create function gear.save_location(p_name text, p_parent_id int default null, p_location_id int default null)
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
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
revoke execute on function gear.save_location(text, int, int) from public, anon;
grant execute on function gear.save_location(text, int, int) to authenticated;

-- Saves an item exactly as gear.save_item does (its checks, its refusals,
-- its one transaction), then gives it at most one location: it removes the
-- item's links to locations and adds one to p_location_id (none when null).
-- p_location_id must be a location the caller can see (22023 otherwise, and
-- nothing of the save is kept). Returns the item's id.
create function gear.save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id int,
                                             p_item_id int default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int;
  v_type_id int;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.collection_type t where t.key = 'location';
  if p_location_id is not null and not exists (
       select 1 from forge.collection c where c.id = p_location_id and c.collection_type_id = v_type_id) then
    raise exception 'there is no location %', p_location_id using errcode = '22023';
  end if;
  -- Saving an existing item updates its row first, which locks it until
  -- commit, so two saves of one item can't both leave a location behind.
  v_item_id := gear.save_item(p_name, p_type_key, p_values, p_item_id);
  delete from forge.item_collection ic
  using forge.collection c
  where ic.item_id = v_item_id and c.id = ic.collection_id and c.collection_type_id = v_type_id;
  if p_location_id is not null then
    insert into forge.item_collection (item_id, collection_id) values (v_item_id, p_location_id);
  end if;
  return v_item_id;
end;
$$;
revoke execute on function gear.save_item_with_location(text, text, jsonb, int, int) from public, anon;
grant execute on function gear.save_item_with_location(text, text, jsonb, int, int) to authenticated;
