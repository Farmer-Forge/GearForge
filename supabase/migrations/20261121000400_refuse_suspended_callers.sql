-- v1.1 (spec 2026-11-21, section 3): GearForge's own functions refuse a
-- suspended caller, and a caller who never finished setup (no settings row,
-- so no invite: decisions file, D26), both 42501. gear.list_contents,
-- gear.list_weight and gear.save_item are replaced with the same signatures,
-- attributes and grants (create or replace keeps the grants) and the same
-- bodies, plus those two checks first. The two list functions become plpgsql
-- only so that they can raise; their queries are v1's. The v1 migrations
-- (20261117000300, 20261117000400) are never edited.

create or replace function gear.list_contents(p_collection_id int)
returns table (
  item_id int,
  item_name text,
  type_key text,
  type_name text,
  via_collection_id int,
  path text,
  quantity int,
  weight_g numeric,
  line_weight_g numeric,
  is_worn boolean,
  is_consumable boolean,
  checked_at timestamptz
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  return query
    select cc.item_id,
           cc.item_name,
           ty.key,
           ty.name,
           cc.via_collection_id,
           cc.path,
           ic.quantity,
           w.value_num,
           w.value_num * ic.quantity,
           coalesce(worn.value_bool, false),
           coalesce(cons.value_bool, false),
           cc.checked_at
    from forge.collection_contents(p_collection_id) cc
    join forge.item_collection ic
      on ic.item_id = cc.item_id and ic.collection_id = cc.via_collection_id
    left join forge.item_type it on it.item_id = cc.item_id and it.is_primary
    left join forge.type ty on ty.id = it.type_id
    left join forge.item_trait w
      on w.item_id = cc.item_id and w.trait_id = (select t.id from forge.trait t where t.key = 'weight')
    left join forge.item_trait cons
      on cons.item_id = cc.item_id and cons.trait_id = (select t.id from forge.trait t where t.key = 'consumable')
    left join forge.item_collection_trait worn
      on worn.item_id = ic.item_id and worn.collection_id = ic.collection_id
     and worn.trait_id = (select t.id from forge.trait t where t.key = 'worn');
end;
$$;

create or replace function gear.list_weight(p_collection_id int)
returns table (
  total_g numeric,
  base_g numeric,
  worn_g numeric,
  consumable_g numeric,
  item_count int,
  checked_count int,
  unweighed_count int
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  return query
    select coalesce(sum(c.line_weight_g), 0),
           coalesce(sum(c.line_weight_g), 0)
             - coalesce(sum(c.line_weight_g) filter (where c.is_worn), 0)
             - coalesce(sum(c.line_weight_g) filter (where c.is_consumable and not c.is_worn), 0),
           coalesce(sum(c.line_weight_g) filter (where c.is_worn), 0),
           coalesce(sum(c.line_weight_g) filter (where c.is_consumable and not c.is_worn), 0),
           count(*)::int,
           count(c.checked_at)::int,
           (count(*) filter (where c.weight_g is null))::int
    from gear.list_contents(p_collection_id) c
    having exists (select 1 from forge.collection k where k.id = p_collection_id);
end;
$$;

create or replace function gear.save_item(p_name text, p_type_key text, p_values jsonb default '{}', p_item_id int default null)
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int := p_item_id;
  v_type_id int;
  v_values jsonb := coalesce(p_values, '{}');
  v_key text;
  v_trait record;
  v_text text;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish GearForge setup first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.type t where t.key = p_type_key;
  if v_type_id is null then
    raise exception 'there is no type %', p_type_key using errcode = '22023';
  end if;
  if pg_catalog.jsonb_typeof(v_values) <> 'object' then
    raise exception 'p_values must be a JSON object' using errcode = '22023';
  end if;
  for v_key in select pg_catalog.jsonb_object_keys(v_values) loop
    if not exists (select 1 from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
                   where tt.type_id = v_type_id and tr.key = v_key) then
      raise exception 'type % has no trait %', p_type_key, v_key using errcode = '22023';
    end if;
  end loop;

  if v_item_id is null then
    insert into forge.item (name) values (p_name) returning id into v_item_id;
  else
    -- Row level security hides other households' items, so for them this
    -- updates nothing, and the save stops before it changes anything.
    update forge.item i set name = p_name where i.id = v_item_id;
    if not found then
      raise exception 'there is no item % to save', v_item_id using errcode = '42501';
    end if;
    delete from forge.item_type it where it.item_id = v_item_id;
    delete from forge.item_trait v where v.item_id = v_item_id;
  end if;
  insert into forge.item_type (item_id, type_id, is_primary) values (v_item_id, v_type_id, true);

  for v_trait in
    select tr.id, tr.data_type, v_values -> tr.key as value
    from forge.type_trait tt
    join forge.trait tr on tr.id = tt.trait_id
    where tt.type_id = v_type_id and v_values ? tr.key
  loop
    continue when pg_catalog.jsonb_typeof(v_trait.value) = 'null';
    v_text := nullif(pg_catalog.btrim(v_trait.value #>> '{}'), '');
    continue when v_text is null;
    if v_trait.data_type = 'number' then
      insert into forge.item_trait (item_id, trait_id, value_num) values (v_item_id, v_trait.id, v_text::numeric);
    elsif v_trait.data_type = 'boolean' then
      if v_text::boolean then
        insert into forge.item_trait (item_id, trait_id, value_bool) values (v_item_id, v_trait.id, true);
      end if;
    elsif v_trait.data_type = 'date' then
      insert into forge.item_trait (item_id, trait_id, value_date) values (v_item_id, v_trait.id, v_text::date);
    else
      insert into forge.item_trait (item_id, trait_id, value_text) values (v_item_id, v_trait.id, v_text);
    end if;
  end loop;
  return v_item_id;
end;
$$;
