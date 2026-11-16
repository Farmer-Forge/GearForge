-- Vocabulary that values depend on: a trait_option in use can't be deleted
-- (or renamed), and a trait's data_type can't change once values exist.
-- security definer, so they see every household's values, not only the
-- caller's. Trigger only: Postgres refuses a direct call.

create function forge_private.protect_used_trait_option()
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
     or exists (select 1 from forge.collection_trait v where v.trait_id = old.trait_id and v.value_text = old.value) then
    raise exception 'option % of trait % is in use', old.value, old.trait_id using errcode = '23503';
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.protect_used_trait_option() from public, anon, authenticated;

create trigger trait_option_protect_in_use
  before update or delete on forge.trait_option
  for each row execute function forge_private.protect_used_trait_option();

create function forge_private.protect_trait_data_type()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.data_type is distinct from old.data_type and (
       exists (select 1 from forge.item_trait v where v.trait_id = old.id)
       or exists (select 1 from forge.collection_trait v where v.trait_id = old.id)) then
    raise exception 'trait % has values, so its data_type cannot change', old.id using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.protect_trait_data_type() from public, anon, authenticated;

create trigger trait_protect_data_type
  before update of data_type on forge.trait
  for each row execute function forge_private.protect_trait_data_type();
