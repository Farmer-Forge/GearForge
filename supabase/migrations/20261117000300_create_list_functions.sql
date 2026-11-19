-- What the kit and trip screens read (spec section 6). Both functions are
-- security invoker: forge.collection_contents() checks access and returns
-- nothing without it, and every table joined here is behind ForgeDB's row
-- level security, so a caller only ever sees their own rows.

-- One row per item under a kit or trip. quantity and worn come from the list
-- entry the item is reached by: collection_contents' via_collection_id, joined
-- back to forge.item_collection on (item_id, via_collection_id). An item in
-- two places uses ForgeDB's shortest route, so an entry straight on a trip
-- wins over the same item in one of its kits.
create function gear.list_contents(p_collection_id int)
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
language sql
stable
security invoker
set search_path = ''
as $$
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
$$;
revoke execute on function gear.list_contents(int) from public, anon;
grant execute on function gear.list_contents(int) to authenticated;

-- One row of totals, computed from gear.list_contents so the totals always
-- match the list. A worn consumable counts as worn only. No access (or no
-- such list) returns no row at all; an empty list the caller can read
-- returns a row of zeros.
create function gear.list_weight(p_collection_id int)
returns table (
  total_g numeric,
  base_g numeric,
  worn_g numeric,
  consumable_g numeric,
  item_count int,
  checked_count int,
  unweighed_count int
)
language sql
stable
security invoker
set search_path = ''
as $$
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
$$;
revoke execute on function gear.list_weight(int) from public, anon;
grant execute on function gear.list_weight(int) to authenticated;
