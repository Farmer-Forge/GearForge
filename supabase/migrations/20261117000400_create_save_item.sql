-- gear.save_item: saves one item, its primary type and its trait values in a
-- single transaction, so a failed save never leaves an item half-written
-- (without its type or its weight). security invoker: ForgeDB's row level
-- security decides, exactly as for the API calls it replaces, so a person can
-- only create items in, and save items of, their own household.
--
-- p_values holds one value per trait key, and every key must be a trait the
-- type offers: a number for number traits (weight in grams), a string for
-- text and option traits, true or false for booleans, 'YYYY-MM-DD' for dates.
-- null, an empty string and false are stored as no row. Saving replaces the
-- item's type and all its trait values. A new item (p_item_id null) goes to
-- the caller's default household. Returns the item's id.
create function gear.save_item(p_name text, p_type_key text, p_values jsonb default '{}', p_item_id int default null)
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
revoke execute on function gear.save_item(text, text, jsonb, int) from public, anon;
grant execute on function gear.save_item(text, text, jsonb, int) to authenticated;
