-- v1.1 (spec 2026-11-21, sections 3 and 4): an admin adds and renames gear
-- types. A new type's key comes from its name ('Bear canister' becomes
-- 'bear_canister') and never changes; rename changes only the name. A new
-- type offers the standard four item traits, like every starting type
-- (20261117000200). There is no delete.

-- Every type, by name, with how many items (everyone's) have it as their
-- main type. Counts only: never an item's name.
create function gear.admin_list_types()
returns table (
  key text,
  name text,
  item_count int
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
  select t.key,
         t.name,
         (select count(*)::int from forge.item_type it where it.type_id = t.id and it.is_primary)
  from forge.type t
  order by t.name collate "C", t.key collate "C";
end;
$$;
revoke execute on function gear.admin_list_types() from public, anon;
grant execute on function gear.admin_list_types() to authenticated;

-- Adds a type and returns its key. Refused (22023) when the name is blank or
-- gives no key that starts with a letter, and (23505) when the key is taken.
create function gear.admin_add_type(p_name text)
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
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
  from (values ('weight', 1), ('brand', 2), ('model', 3), ('consumable', 4)) as v (trait_key, sort_order)
  join forge.trait tr on tr.key = v.trait_key;
  get diagnostics v_traits = row_count;
  if v_traits <> 4 then
    raise exception 'the standard item traits are missing' using errcode = '22023';
  end if;
  return v_key;
end;
$$;
revoke execute on function gear.admin_add_type(text) from public, anon;
grant execute on function gear.admin_add_type(text) to authenticated;

-- Renames a type. Its key, and every item that has it, stay as they are.
create function gear.admin_rename_type(p_key text, p_name text)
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
    raise exception 'your access to GearForge is paused' using errcode = '42501';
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
revoke execute on function gear.admin_rename_type(text, text) from public, anon;
grant execute on function gear.admin_rename_type(text, text) to authenticated;
