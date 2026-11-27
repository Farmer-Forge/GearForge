-- v1.3 (spec 2026-11-27): purchase, condition, expiry and size details on
-- gear. They are single values, so they are traits: vocabulary rows in
-- ForgeDB's tables, like 20261117000200, and no new table. Three groups, each
-- offered by the types it fits:
--   Purchase and condition: every type, now and later (gear.admin_add_type
--     is replaced below, so a type an admin adds gets them too);
--   Expiry: food, fuel, first aid, toiletries and electronics;
--   Size and material: boat, paddle, tent, tarp, backpack, sleeping bag,
--     quilt, sleeping pad and dry bag.
-- Everything refers to vocabulary by key and skips rows that already exist,
-- so re-running it changes nothing.

-- Length is always stored in centimetres; the app converts for display.
insert into forge.trait (key, label, data_type, unit) values
  ('purchase_date', 'Purchase date', 'date', null),
  ('purchase_price', 'Purchase price', 'number', 'USD'),
  ('vendor', 'Bought from', 'text', null),
  ('serial_number', 'Serial number', 'text', null),
  ('warranty_until', 'Warranty until', 'date', null),
  ('condition', 'Condition', 'option', null),
  ('manual_url', 'Manual or product page', 'text', null),
  ('expires_on', 'Expires on', 'date', null),
  ('material', 'Material', 'text', null),
  ('length', 'Length', 'number', 'cm'),
  ('packed_volume', 'Packed volume', 'number', 'L')
on conflict (key) do nothing;

-- Condition is a pick-list. Gear that is out of use for good is archived, so
-- there is no "retired" option.
insert into forge.trait_option (trait_id, value, sort_order)
select tr.id, v.value, v.sort_order
from (values ('New', 1), ('Good', 2), ('Worn', 3), ('Needs repair', 4)) as v (value, sort_order)
join forge.trait tr on tr.key = 'condition'
on conflict (trait_id, value) do nothing;

-- Purchase and condition: every type there is, after the four standard
-- traits (sort orders 1 to 4).
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, v.sort_order
from forge.type ty
cross join (values ('purchase_date', 10), ('purchase_price', 11), ('vendor', 12), ('serial_number', 13),
                   ('warranty_until', 14), ('condition', 15), ('manual_url', 16)) as v (trait_key, sort_order)
join forge.trait tr on tr.key = v.trait_key
on conflict (type_id, trait_id) do nothing;

-- Expiry.
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, 20
from forge.type ty
join forge.trait tr on tr.key = 'expires_on'
where ty.key in ('food', 'fuel', 'first_aid', 'toiletries', 'electronics')
on conflict (type_id, trait_id) do nothing;

-- Size and material.
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, v.sort_order
from forge.type ty
cross join (values ('material', 30), ('length', 31), ('packed_volume', 32)) as v (trait_key, sort_order)
join forge.trait tr on tr.key = v.trait_key
where ty.key in ('boat', 'paddle', 'tent', 'tarp', 'backpack', 'sleeping_bag', 'quilt', 'sleeping_pad', 'dry_bag')
on conflict (type_id, trait_id) do nothing;

-- Adds a type and returns its key, as 20261121000300 did, except that a new
-- type now offers the four standard traits and the seven purchase and
-- condition traits (11), in the same order as every starting type. Refused
-- (22023) when the name is blank or gives no key that starts with a letter,
-- and (23505) when the key is taken.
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
revoke execute on function gear.admin_add_type(text) from public, anon;
grant execute on function gear.admin_add_type(text) to authenticated;
