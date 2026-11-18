-- v0.2.0: the vocabulary guards also count values on item-in-collection links,
-- so a used option or a used trait's data_type is protected wherever the
-- value lives. Replaces the two function bodies from 20261109000700; the
-- triggers that call them are unchanged.

create or replace function forge_private.protect_used_trait_option()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.trait_id = old.trait_id and new.value = old.value then
    return new;
  end if;
  if exists (select 1 from forge.item_trait v where v.trait_id = old.trait_id and v.value_text = old.value)
     or exists (select 1 from forge.collection_trait v where v.trait_id = old.trait_id and v.value_text = old.value)
     or exists (select 1 from forge.item_collection_trait v where v.trait_id = old.trait_id and v.value_text = old.value) then
    raise exception 'option % of trait % is in use', old.value, old.trait_id using errcode = '23503';
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.protect_used_trait_option() from public, anon, authenticated;

create or replace function forge_private.protect_trait_data_type()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.data_type is distinct from old.data_type and (
       exists (select 1 from forge.item_trait v where v.trait_id = old.id)
       or exists (select 1 from forge.collection_trait v where v.trait_id = old.id)
       or exists (select 1 from forge.item_collection_trait v where v.trait_id = old.id)) then
    raise exception 'trait % has values, so its data_type cannot change', old.id using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.protect_trait_data_type() from public, anon, authenticated;
