-- v1.10 (spec 2026-12-20, sections 5 and 6): an admin adds, changes, retires
-- and restores library items and ready-made kits (kit templates), and says
-- which library items a kit holds, how many, worn or not, and in what order.
-- Small kits inside kits (gear.kit_template_member) stay migration-only: no
-- function here touches them. Nothing is ever deleted from the library
-- itself; removing an item from a kit deletes only that kit's entry.
--
-- Every write is one of these admin functions. They are security definer,
-- because no API role may write the library tables (v1.9, 02500), and each
-- starts with the admin check, then the suspended check (01000 test 16).
-- A key is made from the name once, the way gear.admin_add_type makes one,
-- and never changes: renaming changes only the name.

-- Names are unique whatever their case or spaces at the ends, so two admins
-- racing can't both win. v1.9's rows have no such clash (checked first).
create unique index library_item_name_lower_key on gear.library_item (pg_catalog.lower(pg_catalog.btrim(name)));
create unique index kit_template_name_lower_key on gear.kit_template (pg_catalog.lower(pg_catalog.btrim(name)));

-- Every library item, active and retired, by name, with how many ready-made
-- kits hold it and how much gear (everyone's) came from it. Counts only:
-- never whose gear.
create function gear.admin_list_library_items()
returns table (
  key text,
  name text,
  type_key text,
  weight_g numeric,
  is_consumable boolean,
  is_active boolean,
  kit_count int,
  gear_count int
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
  select li.key,
         li.name,
         t.key,
         li.weight_g,
         li.is_consumable,
         li.is_active,
         (select count(*)::int from gear.kit_template_entry e where e.library_item_id = li.id),
         (select count(*)::int from gear.item_source s where s.library_item_id = li.id)
  from gear.library_item li
  join forge.type t on t.id = li.type_id
  order by li.name collate "C", li.key collate "C";
end;
$$;
revoke execute on function gear.admin_list_library_items() from public, anon;
grant execute on function gear.admin_list_library_items() to authenticated;

-- Adds a library item and returns its key. Refused (22023) for a name that is
-- blank, over 60 characters or gives no key starting with a letter, an
-- unknown type, a weight not over 0 and up to 1,000,000 g, or a null
-- consumable; (23505) when the name, in any case, or the key is taken.
create function gear.admin_add_library_item(p_name text, p_type_key text, p_weight_g numeric, p_is_consumable boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_key text;
  v_type_id int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a library item name has 1 to 60 characters' using errcode = '22023';
  end if;
  v_key := pg_catalog.btrim(pg_catalog.regexp_replace(pg_catalog.lower(v_name), '[^a-z0-9]+', '_', 'g'), '_');
  if v_key !~ '^[a-z][a-z0-9_]*$' then
    raise exception 'a library item name must start with a letter (a to z)' using errcode = '22023';
  end if;
  select t.id into v_type_id from forge.type t where t.key = p_type_key;
  if v_type_id is null then
    raise exception 'there is no gear type %', coalesce(p_type_key, '(none)') using errcode = '22023';
  end if;
  if p_weight_g is null or p_weight_g <= 0 or p_weight_g > 1000000 then
    raise exception 'a typical weight is more than 0 and at most 1,000,000 g' using errcode = '22023';
  end if;
  if p_is_consumable is null then
    raise exception 'consumable is true or false' using errcode = '22023';
  end if;
  if exists (select 1 from gear.library_item li where pg_catalog.lower(pg_catalog.btrim(li.name)) = pg_catalog.lower(v_name)) then
    raise exception 'there is already a library item named %', v_name using errcode = '23505';
  end if;
  if exists (select 1 from gear.library_item li where li.key = v_key and not li.is_active) then
    raise exception 'there is already a retired library item with the key %: % (restore it instead)', v_key, (select li.name from gear.library_item li where li.key = v_key) using errcode = '23505';
  end if;
  if exists (select 1 from gear.library_item li where li.key = v_key) then
    raise exception 'there is already a library item with the key %: %', v_key, (select li.name from gear.library_item li where li.key = v_key) using errcode = '23505';
  end if;
  begin
    insert into gear.library_item (key, name, type_id, weight_g, is_consumable)
    values (v_key, v_name, v_type_id, p_weight_g, p_is_consumable);
  exception when unique_violation then
    raise exception 'there is already a library item named % or with the key %', v_name, v_key using errcode = '23505';
  end;
  return v_key;
end;
$$;
revoke execute on function gear.admin_add_library_item(text, text, numeric, boolean) from public, anon;
grant execute on function gear.admin_add_library_item(text, text, numeric, boolean) to authenticated;

-- Changes a library item's name, type, typical weight and consumable. The key
-- stays. Gear that came from it shows the new typical weight (v1.9: the
-- weight is never copied), and keeps its own name and type. Refused as
-- admin_add_library_item refuses, and (22023) for an unknown key.
create function gear.admin_update_library_item(p_key text, p_name text, p_type_key text, p_weight_g numeric, p_is_consumable boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id int;
  v_name text;
  v_type_id int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  select li.id into v_id from gear.library_item li where li.key = p_key for update;
  if v_id is null then
    raise exception 'there is no library item %', coalesce(p_key, '(none)') using errcode = '22023';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a library item name has 1 to 60 characters' using errcode = '22023';
  end if;
  select t.id into v_type_id from forge.type t where t.key = p_type_key;
  if v_type_id is null then
    raise exception 'there is no gear type %', coalesce(p_type_key, '(none)') using errcode = '22023';
  end if;
  if p_weight_g is null or p_weight_g <= 0 or p_weight_g > 1000000 then
    raise exception 'a typical weight is more than 0 and at most 1,000,000 g' using errcode = '22023';
  end if;
  if p_is_consumable is null then
    raise exception 'consumable is true or false' using errcode = '22023';
  end if;
  if exists (select 1 from gear.library_item li
             where pg_catalog.lower(pg_catalog.btrim(li.name)) = pg_catalog.lower(v_name) and li.id <> v_id) then
    raise exception 'there is already a library item named %', v_name using errcode = '23505';
  end if;
  begin
    update gear.library_item
    set name = v_name, type_id = v_type_id, weight_g = p_weight_g, is_consumable = p_is_consumable
    where id = v_id;
  exception when unique_violation then
    raise exception 'there is already a library item named %', v_name using errcode = '23505';
  end;
end;
$$;
revoke execute on function gear.admin_update_library_item(text, text, text, numeric, boolean) from public, anon;
grant execute on function gear.admin_update_library_item(text, text, text, numeric, boolean) to authenticated;

-- Retires (false) or restores (true) a library item. A retired item leaves
-- Add item's search and every ready-made kit's copy; gear that came from it
-- keeps its typical weight. Refused (22023) for an unknown key or a null.
create function gear.admin_set_library_item_active(p_key text, p_is_active boolean)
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
  if p_is_active is null then
    raise exception 'active is true or false' using errcode = '22023';
  end if;
  update gear.library_item li set is_active = p_is_active where li.key = p_key;
  if not found then
    raise exception 'there is no library item %', coalesce(p_key, '(none)') using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_set_library_item_active(text, boolean) from public, anon;
grant execute on function gear.admin_set_library_item_active(text, boolean) to authenticated;

-- Adds a ready-made kit, with no entries, and returns its key. It goes last
-- in its group (an existing group's highest sort order, so its id puts it
-- after the others), or last of all in a new group. Refused (22023) for a
-- name blank or over 60 characters or giving no key, a description blank or
-- over 300, a group blank or over 40, or a null always-separate; (23505)
-- when the name, in any case, or the key is taken.
create function gear.admin_add_kit_template(p_name text, p_description text, p_group_name text, p_is_always_separate boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_description text;
  v_group text;
  v_key text;
  v_sort int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  v_description := pg_catalog.btrim(coalesce(p_description, ''));
  v_group := pg_catalog.btrim(coalesce(p_group_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a kit name has 1 to 60 characters' using errcode = '22023';
  end if;
  v_key := pg_catalog.btrim(pg_catalog.regexp_replace(pg_catalog.lower(v_name), '[^a-z0-9]+', '_', 'g'), '_');
  if v_key !~ '^[a-z][a-z0-9_]*$' then
    raise exception 'a kit name must start with a letter (a to z)' using errcode = '22023';
  end if;
  if v_description = '' or char_length(v_description) > 300 then
    raise exception 'a kit description has 1 to 300 characters' using errcode = '22023';
  end if;
  if v_group = '' or char_length(v_group) > 40 then
    raise exception 'a group name has 1 to 40 characters' using errcode = '22023';
  end if;
  if p_is_always_separate is null then
    raise exception 'always separate is true or false' using errcode = '22023';
  end if;
  if exists (select 1 from gear.kit_template k where pg_catalog.lower(pg_catalog.btrim(k.name)) = pg_catalog.lower(v_name)) then
    raise exception 'there is already a ready-made kit named %', v_name using errcode = '23505';
  end if;
  if exists (select 1 from gear.kit_template k where k.key = v_key and not k.is_active) then
    raise exception 'there is already a retired ready-made kit with the key %: % (restore it instead)', v_key, (select k.name from gear.kit_template k where k.key = v_key) using errcode = '23505';
  end if;
  if exists (select 1 from gear.kit_template k where k.key = v_key) then
    raise exception 'there is already a ready-made kit with the key %: %', v_key, (select k.name from gear.kit_template k where k.key = v_key) using errcode = '23505';
  end if;
  select coalesce((select max(k.sort_order) from gear.kit_template k where k.group_name = v_group),
                  (select max(k.sort_order) + 1 from gear.kit_template k), 1)
  into v_sort;
  begin
    insert into gear.kit_template (key, name, description, group_name, sort_order, is_always_separate)
    values (v_key, v_name, v_description, v_group, v_sort, p_is_always_separate);
  exception when unique_violation then
    raise exception 'there is already a ready-made kit named % or with the key %', v_name, v_key using errcode = '23505';
  end;
  return v_key;
end;
$$;
revoke execute on function gear.admin_add_kit_template(text, text, text, boolean) from public, anon;
grant execute on function gear.admin_add_kit_template(text, text, text, boolean) to authenticated;

-- Changes a ready-made kit's name, description, group and always-separate.
-- The key stays. Moved to another group, it goes last there, as a new kit
-- would. Refused as admin_add_kit_template refuses, and (22023) for an
-- unknown key.
create function gear.admin_update_kit_template(p_key text, p_name text, p_description text, p_group_name text, p_is_always_separate boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id int;
  v_old_group text;
  v_name text;
  v_description text;
  v_group text;
  v_sort int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  select k.id, k.group_name, k.sort_order into v_id, v_old_group, v_sort from gear.kit_template k where k.key = p_key for update;
  if v_id is null then
    raise exception 'there is no ready-made kit %', coalesce(p_key, '(none)') using errcode = '22023';
  end if;
  v_name := pg_catalog.btrim(coalesce(p_name, ''));
  v_description := pg_catalog.btrim(coalesce(p_description, ''));
  v_group := pg_catalog.btrim(coalesce(p_group_name, ''));
  if v_name = '' or char_length(v_name) > 60 then
    raise exception 'a kit name has 1 to 60 characters' using errcode = '22023';
  end if;
  if v_description = '' or char_length(v_description) > 300 then
    raise exception 'a kit description has 1 to 300 characters' using errcode = '22023';
  end if;
  if v_group = '' or char_length(v_group) > 40 then
    raise exception 'a group name has 1 to 40 characters' using errcode = '22023';
  end if;
  if p_is_always_separate is null then
    raise exception 'always separate is true or false' using errcode = '22023';
  end if;
  if exists (select 1 from gear.kit_template k
             where pg_catalog.lower(pg_catalog.btrim(k.name)) = pg_catalog.lower(v_name) and k.id <> v_id) then
    raise exception 'there is already a ready-made kit named %', v_name using errcode = '23505';
  end if;
  -- Moved to another group, it goes after every other kit, so it is last
  -- in its new group whatever its id (the order is sort_order, then id).
  if v_group <> v_old_group then
    select coalesce(max(k.sort_order), 0) + 1 into v_sort from gear.kit_template k where k.id <> v_id;
  end if;
  begin
    update gear.kit_template
    set name = v_name, description = v_description, group_name = v_group, sort_order = v_sort,
        is_always_separate = p_is_always_separate
    where id = v_id;
  exception when unique_violation then
    raise exception 'there is already a ready-made kit named %', v_name using errcode = '23505';
  end;
end;
$$;
revoke execute on function gear.admin_update_kit_template(text, text, text, text, boolean) from public, anon;
grant execute on function gear.admin_update_kit_template(text, text, text, text, boolean) to authenticated;

-- Retires (false) or restores (true) a ready-made kit. A retired kit isn't
-- offered, and is left out of any kit it is inside when that is copied.
-- Refused (22023) for an unknown key or a null.
create function gear.admin_set_kit_template_active(p_key text, p_is_active boolean)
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
  if p_is_active is null then
    raise exception 'active is true or false' using errcode = '22023';
  end if;
  update gear.kit_template k set is_active = p_is_active where k.key = p_key;
  if not found then
    raise exception 'there is no ready-made kit %', coalesce(p_key, '(none)') using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_set_kit_template_active(text, boolean) from public, anon;
grant execute on function gear.admin_set_kit_template_active(text, boolean) to authenticated;

-- What a kit holds. Each of these locks the kit's row first, so two admins
-- changing one kit's entries queue, and the order stays whole.

-- Adds an active library item to a kit, last. Refused (22023) for an unknown
-- kit or item, a retired item, a quantity not 1 to 99, or a null worn;
-- (23505) when the item is already in the kit.
create function gear.admin_add_kit_entry(p_kit_key text, p_item_key text, p_quantity int, p_is_worn boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_kit_id int;
  v_item_id int;
  v_item_active boolean;
  v_item_name text;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  select k.id into v_kit_id from gear.kit_template k where k.key = p_kit_key for update;
  if v_kit_id is null then
    raise exception 'there is no ready-made kit %', coalesce(p_kit_key, '(none)') using errcode = '22023';
  end if;
  select li.id, li.is_active, li.name into v_item_id, v_item_active, v_item_name from gear.library_item li where li.key = p_item_key;
  if v_item_id is null then
    raise exception 'there is no library item %', coalesce(p_item_key, '(none)') using errcode = '22023';
  end if;
  if not v_item_active then
    raise exception '% is retired, so it can''t go into a kit', v_item_name using errcode = '22023';
  end if;
  if p_quantity is null or p_quantity not between 1 and 99 then
    raise exception 'a quantity is a whole number from 1 to 99' using errcode = '22023';
  end if;
  if p_is_worn is null then
    raise exception 'worn is true or false' using errcode = '22023';
  end if;
  if exists (select 1 from gear.kit_template_entry e where e.kit_template_id = v_kit_id and e.library_item_id = v_item_id) then
    raise exception '% is already in this kit', v_item_name using errcode = '23505';
  end if;
  insert into gear.kit_template_entry (kit_template_id, library_item_id, quantity, is_worn, sort_order)
  values (v_kit_id, v_item_id, p_quantity, p_is_worn,
          coalesce((select max(e.sort_order) + 1 from gear.kit_template_entry e where e.kit_template_id = v_kit_id), 1));
end;
$$;
revoke execute on function gear.admin_add_kit_entry(text, text, int, boolean) from public, anon;
grant execute on function gear.admin_add_kit_entry(text, text, int, boolean) to authenticated;

-- Changes an entry's quantity and worn. A retired item's entry may still be
-- changed. Refused (22023) for an unknown kit, an item not in it, a quantity
-- not 1 to 99, or a null worn.
create function gear.admin_update_kit_entry(p_kit_key text, p_item_key text, p_quantity int, p_is_worn boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_kit_id int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  select k.id into v_kit_id from gear.kit_template k where k.key = p_kit_key for update;
  if v_kit_id is null then
    raise exception 'there is no ready-made kit %', coalesce(p_kit_key, '(none)') using errcode = '22023';
  end if;
  if p_quantity is null or p_quantity not between 1 and 99 then
    raise exception 'a quantity is a whole number from 1 to 99' using errcode = '22023';
  end if;
  if p_is_worn is null then
    raise exception 'worn is true or false' using errcode = '22023';
  end if;
  update gear.kit_template_entry e
  set quantity = p_quantity, is_worn = p_is_worn
  where e.kit_template_id = v_kit_id
    and e.library_item_id = (select li.id from gear.library_item li where li.key = p_item_key);
  if not found then
    raise exception 'that library item is not in this kit' using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_update_kit_entry(text, text, int, boolean) from public, anon;
grant execute on function gear.admin_update_kit_entry(text, text, int, boolean) to authenticated;

-- Takes a library item out of a kit (the entry only; the item stays in the
-- library). Refused (22023) for an unknown kit or an item not in it.
create function gear.admin_remove_kit_entry(p_kit_key text, p_item_key text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_kit_id int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  select k.id into v_kit_id from gear.kit_template k where k.key = p_kit_key for update;
  if v_kit_id is null then
    raise exception 'there is no ready-made kit %', coalesce(p_kit_key, '(none)') using errcode = '22023';
  end if;
  delete from gear.kit_template_entry e
  where e.kit_template_id = v_kit_id
    and e.library_item_id = (select li.id from gear.library_item li where li.key = p_item_key);
  if not found then
    raise exception 'that library item is not in this kit' using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_remove_kit_entry(text, text) from public, anon;
grant execute on function gear.admin_remove_kit_entry(text, text) to authenticated;

-- Moves an entry one place up (p_is_up true) or down in its kit. The kit's
-- entries are first numbered 1, 2, 3 in their current order (sort order,
-- then the library item's id, as the wizard reads them), then the entry and
-- its neighbour swap. Moving the first up or the last down changes nothing.
-- Refused (22023) for an unknown kit, an item not in it, or a null.
create function gear.admin_move_kit_entry(p_kit_key text, p_item_key text, p_is_up boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_kit_id int;
  v_item_id int;
  v_place int;
  v_count int;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  select k.id into v_kit_id from gear.kit_template k where k.key = p_kit_key for update;
  if v_kit_id is null then
    raise exception 'there is no ready-made kit %', coalesce(p_kit_key, '(none)') using errcode = '22023';
  end if;
  if p_is_up is null then
    raise exception 'up is true or false' using errcode = '22023';
  end if;
  select li.id into v_item_id from gear.library_item li where li.key = p_item_key;
  if v_item_id is null or not exists (select 1 from gear.kit_template_entry e
                                      where e.kit_template_id = v_kit_id and e.library_item_id = v_item_id) then
    raise exception 'that library item is not in this kit' using errcode = '22023';
  end if;
  update gear.kit_template_entry e
  set sort_order = n.place
  from (select x.library_item_id, (row_number() over (order by x.sort_order, x.library_item_id))::int as place
        from gear.kit_template_entry x where x.kit_template_id = v_kit_id) n
  where e.kit_template_id = v_kit_id and e.library_item_id = n.library_item_id;
  select e.sort_order into v_place from gear.kit_template_entry e
  where e.kit_template_id = v_kit_id and e.library_item_id = v_item_id;
  select count(*)::int into v_count from gear.kit_template_entry e where e.kit_template_id = v_kit_id;
  if (p_is_up and v_place = 1) or (not p_is_up and v_place = v_count) then
    return;
  end if;
  update gear.kit_template_entry e
  set sort_order = case when e.library_item_id = v_item_id then v_place + (case when p_is_up then -1 else 1 end) else v_place end
  where e.kit_template_id = v_kit_id
    and (e.library_item_id = v_item_id or e.sort_order = v_place + (case when p_is_up then -1 else 1 end));
end;
$$;
revoke execute on function gear.admin_move_kit_entry(text, text, boolean) from public, anon;
grant execute on function gear.admin_move_kit_entry(text, text, boolean) to authenticated;
