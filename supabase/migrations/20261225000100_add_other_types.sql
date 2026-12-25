-- v1.13 (spec 2026-12-25, section 4): gear with more than one type. An item
-- has one main type (forge.item_type.is_primary) and any number of others,
-- and it is of each of them: its fields, care tasks and the admin's counts
-- follow all its types. ForgeDB's model already allows it, so nothing in
-- forge changes, and existing items need no change.

-- The save functions take the other types, so they are dropped and made
-- again, with the checks and grants they had: with two signatures the API
-- couldn't tell which one a call means.
drop function gear.save_item_with_location(text, text, jsonb, int, int, text);
drop function gear.save_item(text, text, jsonb, int);

-- As before, with p_other_type_keys: the item's whole set of other types, as
-- p_values is all its values. Null or left out means none; a repeated key, or
-- the main type's, counts once; an unknown or null key is refused (22023). A
-- value is accepted when any of the item's types offers its trait.
create function gear.save_item(p_name text, p_type_key text, p_values jsonb default '{}', p_item_id int default null,
                               p_other_type_keys text[] default '{}')
returns int
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int := p_item_id;
  v_type_id int;
  v_type_ids int[];  -- the main type and the others, each once
  v_values jsonb := coalesce(p_values, '{}');
  v_key text;
  v_trait record;
  v_text text;
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  select t.id into v_type_id from forge.type t where t.key = p_type_key;
  if v_type_id is null then
    raise exception 'there is no type %', p_type_key using errcode = '22023';
  end if;
  for v_key in select k from pg_catalog.unnest(p_other_type_keys) k loop
    if v_key is null or not exists (select 1 from forge.type t where t.key = v_key) then
      raise exception 'there is no type %', coalesce(v_key, '(none)') using errcode = '22023';
    end if;
  end loop;
  select pg_catalog.array_agg(t.id) into v_type_ids
  from forge.type t where t.id = v_type_id or t.key = any (p_other_type_keys);
  if pg_catalog.jsonb_typeof(v_values) <> 'object' then
    raise exception 'p_values must be a JSON object' using errcode = '22023';
  end if;
  for v_key in select pg_catalog.jsonb_object_keys(v_values) loop
    if not exists (select 1 from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
                   where tt.type_id = any (v_type_ids) and tr.key = v_key) then
      raise exception 'none of the item''s types has a trait %', v_key using errcode = '22023';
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
  insert into forge.item_type (item_id, type_id, is_primary)
  select v_item_id, x.id, x.id = v_type_id from pg_catalog.unnest(v_type_ids) x (id);

  for v_trait in
    select tr.id, tr.data_type, v_values -> tr.key as value
    from forge.trait tr
    where v_values ? tr.key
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
revoke execute on function gear.save_item(text, text, jsonb, int, text[]) from public, anon;
grant execute on function gear.save_item(text, text, jsonb, int, text[]) to authenticated;

create function gear.save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id int,
                                             p_item_id int default null, p_library_item text default null,
                                             p_other_type_keys text[] default '{}')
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
  v_item_id := gear.save_item(p_name, p_type_key, p_values, p_item_id, p_other_type_keys);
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
revoke execute on function gear.save_item_with_location(text, text, jsonb, int, int, text, text[]) from public, anon;
grant execute on function gear.save_item_with_location(text, text, jsonb, int, int, text, text[]) to authenticated;

-- A type's care task covers every item of that type, main type or not. Both
-- keep their exists test, so a task and an item still make one row at most.
create or replace function gear.check_item_event_care_task()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.care_task_id is not null and not exists (
       select 1
       from gear.care_task t
       join forge.item i on i.id = new.item_id
       where t.id = new.care_task_id
         and (t.item_id = i.id
              or (t.type_id is not null and i.household_id = t.household_id
                  and exists (select 1 from forge.item_type it
                              where it.item_id = i.id and it.type_id = t.type_id)))) then
    raise exception 'care task % does not cover item %', new.care_task_id, new.item_id using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace view gear.care_due with (security_invoker = true) as
select
  t.id as care_task_id,
  i.id as item_id,
  i.name as item_name,
  i.is_active as item_is_active,
  t.title,
  t.interval_days,
  t.type_id,
  last_done.occurred_on as last_done_on,
  case when t.interval_days is null then null
       else coalesce(last_done.occurred_on, bought.value_date, t.starts_on) + t.interval_days
  end as next_due_on
from gear.care_task t
join forge.item i
  on (i.id = t.item_id
      or (t.type_id is not null and i.household_id = t.household_id
          and exists (select 1 from forge.item_type it where it.item_id = i.id and it.type_id = t.type_id)))
left join lateral (
  select max(e.occurred_on) as occurred_on from gear.item_event e where e.care_task_id = t.id and e.item_id = i.id
) last_done on true
left join lateral (
  select v.value_date from forge.item_trait v join forge.trait tr on tr.id = v.trait_id
  where v.item_id = i.id and tr.key = 'purchase_date'
) bought on true
where not exists (select 1 from gear.item_need n where n.item_id = i.id);

-- How many items are of each type. An item with two types counts in both.
create or replace function gear.admin_list_types()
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
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  return query
  select t.key,
         t.name,
         (select count(*)::int from forge.item_type it where it.type_id = t.id)
  from forge.type t
  order by t.name collate "C", t.key collate "C";
end;
$$;
