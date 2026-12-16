-- v1.9 (spec 2026-12-15, sections 5 and 8): copying kit templates into a
-- person's own kits, and saving a new item with its library item.

-- One finished call of gear.create_kits_from_templates, so a retry after a
-- lost answer returns its kits instead of making them again.
create table gear.kit_request (
  request_id uuid primary key,
  profile_id uuid not null default auth.uid() references public.profile (id) on delete cascade,
  result jsonb not null,
  created_at timestamptz not null default now()
);
comment on table gear.kit_request is 'A finished copy of kit templates: which kits one request made.';
comment on constraint kit_request_profile_id_fkey on gear.kit_request is
  'cascade: the record means nothing without the person who asked.';
create index kit_request_profile_id_idx on gear.kit_request (profile_id);

alter table gear.kit_request enable row level security;
create policy "people read their own kit requests" on gear.kit_request
  for select to authenticated
  using (profile_id = auth.uid());
create policy "people record their own kit requests" on gear.kit_request
  for insert to authenticated
  with check (profile_id = auth.uid() and gear.is_caller_set_up() and not gear.is_caller_suspended());
grant select on gear.kit_request to authenticated;
grant insert (request_id, result) on gear.kit_request to authenticated;
grant all on gear.kit_request to service_role;

-- Makes a person's kits from what they chose on the Ready-made kits pages:
-- all of it, or nothing. security invoker: ForgeDB's row level security and
-- triggers apply to every row. A template is only a starting point, so the
-- kits aren't compared with one.
--
-- p_items: one object per piece of gear, each with a ref the caller makes up
-- and library_item, an active library item's key.
--   New gear: name, brand and weight_g (grams) are optional; is_needed and
--   is_separate are false unless given.
--   Gear the person has: item_id, active and in their own default household
--   (being able to read it isn't enough). It gets the library item as its
--   source unless it has one. is_needed false means they have it now; true
--   changes nothing, so a kit never turns gear they have into a need.
-- p_kits: one object per kit: ref, name, entries (item_ref, quantity, is_worn)
-- and children (refs of kits in this same call; one level deep).
--
-- Calls with one p_request_id run one at a time (the lock is held to the end
-- of the transaction), and a finished one is never done again: it returns the
-- same kits with was_already_done true. Anything wrong is 22023.
create function gear.create_kits_from_templates(p_request_id uuid, p_items jsonb, p_kits jsonb)
returns table (kit_ref text, collection_id int, was_already_done boolean)
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_household_id int;
  v_kit_type_id int;
  v_result jsonb;
  v_items jsonb := '{}';
  v_kits jsonb := '{}';
  v_children jsonb := '{}';
  v_row jsonb;
  v_part jsonb;
  v_ref text;
  v_name text;
  v_brand text;
  v_library record;
  v_item_id int;
  v_list_id int;
  v_child text;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  if p_request_id is null then
    raise exception 'a request id is needed' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.kit_request ' || p_request_id::text, 0));
  select r.result into v_result from gear.kit_request r where r.request_id = p_request_id;
  if found then
    return query select x ->> 'ref', (x ->> 'id')::int, true from pg_catalog.jsonb_array_elements(v_result) x;
    return;
  end if;

  if p_items is null or pg_catalog.jsonb_typeof(p_items) <> 'array' or p_kits is null or pg_catalog.jsonb_typeof(p_kits) <> 'array' then
    raise exception 'the gear and the kits must be lists' using errcode = '22023';
  end if;
  if pg_catalog.jsonb_array_length(p_kits) not between 1 and 50 or pg_catalog.jsonb_array_length(p_items) > 1000 then
    raise exception 'choose 1 to 50 kits, with up to 1000 pieces of gear' using errcode = '22023';
  end if;
  v_household_id := forge_private.get_default_household_id();
  select t.id into v_kit_type_id from forge.collection_type t where t.key = 'kit';

  for v_row in select x from pg_catalog.jsonb_array_elements(p_items) x loop
    v_ref := v_row ->> 'ref';
    if pg_catalog.jsonb_typeof(v_row) <> 'object' or coalesce(pg_catalog.btrim(v_ref), '') = '' or v_items ? v_ref then
      raise exception 'each piece of gear needs its own ref' using errcode = '22023';
    end if;
    if coalesce(pg_catalog.jsonb_typeof(v_row -> 'is_needed'), 'boolean') <> 'boolean'
       or coalesce(pg_catalog.jsonb_typeof(v_row -> 'is_separate'), 'boolean') <> 'boolean' then
      raise exception 'is_needed and is_separate are true or false' using errcode = '22023';
    end if;
    select li.id, li.name, li.type_id, li.is_consumable into v_library
    from gear.library_item li where li.key = v_row ->> 'library_item' and li.is_active;
    if not found then
      raise exception 'the library has no active item %', coalesce(v_row ->> 'library_item', '(none)') using errcode = '22023';
    end if;

    if coalesce(pg_catalog.jsonb_typeof(v_row -> 'item_id'), 'null') <> 'null' then
      v_item_id := null;
      if pg_catalog.jsonb_typeof(v_row -> 'item_id') = 'number' then
        select i.id into v_item_id from forge.item i
        where i.id::numeric = (v_row ->> 'item_id')::numeric and i.household_id = v_household_id and i.is_active;
      end if;
      if v_item_id is null then
        raise exception 'some of your gear changed while you were choosing (item %)', v_row ->> 'item_id' using errcode = '22023';
      end if;
      insert into gear.item_source (item_id, library_item_id) values (v_item_id, v_library.id)
      on conflict (item_id) do nothing;
      if not coalesce((v_row ->> 'is_needed')::boolean, false) then
        delete from gear.item_need n where n.item_id = v_item_id;
      end if;
    else
      v_name := v_library.name;
      if coalesce(pg_catalog.jsonb_typeof(v_row -> 'name'), 'null') <> 'null' then
        v_name := pg_catalog.btrim(v_row ->> 'name');
        if pg_catalog.jsonb_typeof(v_row -> 'name') <> 'string' or v_name = '' then
          raise exception 'a piece of gear can''t have a blank name' using errcode = '22023';
        end if;
      end if;
      if coalesce(pg_catalog.jsonb_typeof(v_row -> 'brand'), 'null') not in ('null', 'string') then
        raise exception 'a brand must be text' using errcode = '22023';
      end if;
      v_brand := nullif(pg_catalog.btrim(v_row ->> 'brand'), '');
      if coalesce(pg_catalog.jsonb_typeof(v_row -> 'weight_g'), 'null') not in ('null', 'number')
         or (v_row ->> 'weight_g')::numeric not between 0 and 1000000 then
        raise exception 'a weight must be a number of grams from 0 to 1000000' using errcode = '22023';
      end if;

      insert into forge.item (household_id, name) values (v_household_id, v_name) returning id into v_item_id;
      insert into forge.item_type (item_id, type_id, is_primary) values (v_item_id, v_library.type_id, true);
      insert into forge.item_trait (item_id, trait_id, value_bool)
      select v_item_id, t.id, true from forge.trait t where t.key = 'consumable' and v_library.is_consumable;
      insert into forge.item_trait (item_id, trait_id, value_text)
      select v_item_id, t.id, v_brand from forge.trait t where t.key = 'brand' and v_brand is not null;
      insert into forge.item_trait (item_id, trait_id, value_num)
      select v_item_id, t.id, (v_row ->> 'weight_g')::numeric from forge.trait t
      where t.key = 'weight' and (v_row ->> 'weight_g') is not null;
      insert into gear.item_source (item_id, library_item_id, is_separate)
      values (v_item_id, v_library.id, coalesce((v_row ->> 'is_separate')::boolean, false));
      if coalesce((v_row ->> 'is_needed')::boolean, false) then
        insert into gear.item_need (item_id) values (v_item_id);
      end if;
    end if;
    v_items := v_items || pg_catalog.jsonb_build_object(v_ref, v_item_id);
  end loop;

  -- The kits, then what is in them, so a kit can come before its small kits.
  v_result := '[]';
  for v_row in select x from pg_catalog.jsonb_array_elements(p_kits) x loop
    v_ref := v_row ->> 'ref';
    if pg_catalog.jsonb_typeof(v_row) <> 'object' or coalesce(pg_catalog.btrim(v_ref), '') = '' or v_kits ? v_ref then
      raise exception 'each kit needs its own ref' using errcode = '22023';
    end if;
    v_name := pg_catalog.btrim(v_row ->> 'name');
    if coalesce(pg_catalog.jsonb_typeof(v_row -> 'name'), 'null') <> 'string' or v_name = '' then
      raise exception 'a kit can''t have a blank name' using errcode = '22023';
    end if;
    if coalesce(pg_catalog.jsonb_typeof(v_row -> 'entries'), 'array') <> 'array'
       or coalesce(pg_catalog.jsonb_typeof(v_row -> 'children'), 'array') <> 'array' then
      raise exception 'what a kit holds must be lists' using errcode = '22023';
    end if;
    insert into forge.collection (household_id, collection_type_id, name)
    values (v_household_id, v_kit_type_id, v_name) returning id into v_list_id;
    v_kits := v_kits || pg_catalog.jsonb_build_object(v_ref, v_list_id);
    v_result := v_result || pg_catalog.jsonb_build_object('ref', v_ref, 'id', v_list_id);
    for v_child in select x from pg_catalog.jsonb_array_elements_text(coalesce(v_row -> 'children', '[]')) x loop
      if v_child is null or v_children ? v_child then
        raise exception 'a small kit goes into one kit, once' using errcode = '22023';
      end if;
      v_children := v_children || pg_catalog.jsonb_build_object(v_child, v_ref);
    end loop;
  end loop;

  for v_row in select x from pg_catalog.jsonb_array_elements(p_kits) x loop
    v_ref := v_row ->> 'ref';
    v_list_id := (v_kits ->> v_ref)::int;
    for v_part in select x from pg_catalog.jsonb_array_elements(coalesce(v_row -> 'entries', '[]')) x loop
      v_item_id := (v_items ->> (v_part ->> 'item_ref'))::int;
      if v_item_id is null then
        raise exception 'a kit names gear that is not in the request' using errcode = '22023';
      end if;
      if coalesce(pg_catalog.jsonb_typeof(v_part -> 'quantity'), 'null') <> 'number'
         or (v_part ->> 'quantity')::numeric not between 1 and 100000
         or (v_part ->> 'quantity')::numeric <> pg_catalog.trunc((v_part ->> 'quantity')::numeric) then
        raise exception 'a quantity must be a whole number of at least 1' using errcode = '22023';
      end if;
      if coalesce(pg_catalog.jsonb_typeof(v_part -> 'is_worn'), 'boolean') <> 'boolean' then
        raise exception 'is_worn is true or false' using errcode = '22023';
      end if;
      if exists (select 1 from forge.item_collection ic where ic.item_id = v_item_id and ic.collection_id = v_list_id) then
        raise exception 'the same piece of gear is in one kit twice' using errcode = '22023';
      end if;
      insert into forge.item_collection (item_id, collection_id, quantity)
      values (v_item_id, v_list_id, (v_part ->> 'quantity')::numeric::int);
      insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool)
      select v_item_id, v_list_id, t.id, true from forge.trait t
      where t.key = 'worn' and coalesce((v_part ->> 'is_worn')::boolean, false);
    end loop;
    if pg_catalog.jsonb_array_length(coalesce(v_row -> 'children', '[]')) > 0 then
      if v_children ? v_ref then
        raise exception 'a small kit can''t hold another kit' using errcode = '22023';
      end if;
      for v_child in select x from pg_catalog.jsonb_array_elements_text(v_row -> 'children') x loop
        if not v_kits ? v_child then
          raise exception 'a kit names a small kit that is not in the request' using errcode = '22023';
        end if;
        insert into forge.collection_member (parent_collection_id, child_collection_id)
        values (v_list_id, (v_kits ->> v_child)::int);
      end loop;
    end if;
  end loop;

  insert into gear.kit_request (request_id, result) values (p_request_id, v_result);
  return query select x ->> 'ref', (x ->> 'id')::int, false from pg_catalog.jsonb_array_elements(v_result) x;
end;
$$;
revoke execute on function gear.create_kits_from_templates(uuid, jsonb, jsonb) from public, anon;
grant execute on function gear.create_kits_from_templates(uuid, jsonb, jsonb) to authenticated;

-- gear.save_item_with_location takes one more argument, the library item a
-- new item comes from, so it is dropped and made again with the checks and
-- grants it had. An item keeps the source it has: the argument is refused
-- (22023) with p_item_id, and so is an unknown or retired key.
drop function gear.save_item_with_location(text, text, jsonb, int, int);
create function gear.save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id int,
                                             p_item_id int default null, p_library_item text default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int;
  v_type_id int;
  v_library_item_id int;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.collection_type t where t.key = 'location';
  if p_location_id is not null and not exists (
       select 1 from forge.collection c where c.id = p_location_id and c.collection_type_id = v_type_id) then
    raise exception 'there is no location %', p_location_id using errcode = '22023';
  end if;
  if p_library_item is not null then
    if p_item_id is not null then
      raise exception 'only a new item takes a library item' using errcode = '22023';
    end if;
    select li.id into v_library_item_id from gear.library_item li where li.key = p_library_item and li.is_active;
    if v_library_item_id is null then
      raise exception 'the library has no active item %', p_library_item using errcode = '22023';
    end if;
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
  if v_library_item_id is not null then
    insert into gear.item_source (item_id, library_item_id) values (v_item_id, v_library_item_id);
  end if;
  return v_item_id;
end;
$$;
revoke execute on function gear.save_item_with_location(text, text, jsonb, int, int, text) from public, anon;
grant execute on function gear.save_item_with_location(text, text, jsonb, int, int, text) to authenticated;
