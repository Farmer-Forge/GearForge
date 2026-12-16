-- v1.9 (spec 2026-12-15, sections 4 and 6): where a piece of gear came from
-- in the library, and whether the person still needs it.
--
-- gear.item_source: this item came from, or stands in for, that library item,
-- so until the person enters a weight the library item's typical weight counts.
-- gear.item_need: a row means the person still needs the item; no row means
-- they have it. Tables and not traits, because gear.save_item rewrites all of
-- an item's trait values on every save.
--
-- Who may do what: whoever can read an item reads its two rows, so a list
-- shared with someone adds up the same for them; members of the item's
-- household, set up and not suspended, write them.
--
-- The weight rule, here in gear.list_contents and in the app's itemWeight():
-- the person's own weight, else the library item's typical weight, else none.

create table gear.item_source (
  item_id int primary key references forge.item (id) on delete cascade,
  library_item_id int not null references gear.library_item (id) on delete restrict,
  -- It belongs to one kit (a first aid kit's bandages): no other kit offers it.
  is_separate boolean not null default false,
  created_at timestamptz not null default now()
);
comment on table gear.item_source is 'The library item an item came from or stands in for; one per item.';
comment on constraint item_source_item_id_fkey on gear.item_source is
  'cascade: the source means nothing without its item.';
comment on constraint item_source_library_item_id_fkey on gear.item_source is
  'block: a library item is retired, never deleted under the gear that came from it.';
create index item_source_library_item_id_idx on gear.item_source (library_item_id);

create table gear.item_need (
  item_id int primary key references forge.item (id) on delete cascade,
  created_at timestamptz not null default now()
);
comment on table gear.item_need is 'An item the person still needs. A row means needed; no row means they have it.';
comment on constraint item_need_item_id_fkey on gear.item_need is
  'cascade: the need means nothing without its item.';

alter table gear.item_source enable row level security;
alter table gear.item_need enable row level security;

create policy "people read the source of items they can reach" on gear.item_source
  for select to authenticated
  using (forge_private.can_read_item(item_id));
create policy "members record the source of their household's items" on gear.item_source
  for insert to authenticated
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended()
              and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));

create policy "people read the needs of items they can reach" on gear.item_need
  for select to authenticated
  using (forge_private.can_read_item(item_id));
create policy "members mark their household's items as needed" on gear.item_need
  for insert to authenticated
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended()
              and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));
create policy "members mark their household's items as no longer needed" on gear.item_need
  for delete to authenticated
  using (gear.is_caller_set_up() and not gear.is_caller_suspended()
         and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));

-- No update on either, and no delete on item_source: it goes with its item.
grant select on gear.item_source to authenticated;
grant insert (item_id, library_item_id, is_separate) on gear.item_source to authenticated;
grant select, delete on gear.item_need to authenticated;
grant insert (item_id) on gear.item_need to authenticated;
grant all on gear.item_source, gear.item_need to service_role;

-- A needed item has no ticks: marking it as needed unticks it on every list,
-- and getting it starts it unticked, even if the API ticked it meanwhile.
-- security definer because nobody has a delete grant on forge.collection_check.
-- Trigger only: Postgres refuses a direct call. It acts on the row's own item,
-- after that row's policy has passed, and it can't refuse a signed-out caller,
-- because deleting an account deletes items with nobody signed in (01000
-- names it as the one exception).
create function gear.clear_item_ticks()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from forge.collection_check k where k.item_id = coalesce(new.item_id, old.item_id);
  return null;
end;
$$;
revoke execute on function gear.clear_item_ticks() from public, anon, authenticated;

create trigger item_need_clear_ticks
  after insert or delete on gear.item_need
  for each row execute function gear.clear_item_ticks();

-- gear.list_contents and gear.list_weight return more columns, so they are
-- dropped and made again, with the checks, attributes and grants they had.
drop function gear.list_weight(int);
drop function gear.list_contents(int);

-- One row per item under a kit or trip, as before, plus is_typical_weight
-- (the weight is the library item's) and is_needed. A needed item is never
-- ticked: its checked_at is null, whatever the API did.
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
  checked_at timestamptz,
  is_typical_weight boolean,
  is_needed boolean
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  return query
    select cc.item_id,
           cc.item_name,
           ty.key,
           ty.name,
           cc.via_collection_id,
           cc.path,
           ic.quantity,
           coalesce(w.value_num, li.weight_g),
           coalesce(w.value_num, li.weight_g) * ic.quantity,
           coalesce(worn.value_bool, false),
           coalesce(cons.value_bool, false),
           case when n.item_id is null then cc.checked_at end,
           w.value_num is null and li.weight_g is not null,
           n.item_id is not null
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
     and worn.trait_id = (select t.id from forge.trait t where t.key = 'worn')
    left join gear.item_source s on s.item_id = cc.item_id
    left join gear.library_item li on li.id = s.library_item_id
    left join gear.item_need n on n.item_id = cc.item_id;
end;
$$;
revoke execute on function gear.list_contents(int) from public, anon;
grant execute on function gear.list_contents(int) to authenticated;

-- One row of totals, from gear.list_contents, as before. Every figure is over
-- the gear the person has; needed_count and needed_g are over what they still
-- need, and typical_count is how many of the weights counted are typical.
create function gear.list_weight(p_collection_id int)
returns table (
  total_g numeric,
  base_g numeric,
  worn_g numeric,
  consumable_g numeric,
  item_count int,
  checked_count int,
  unweighed_count int,
  typical_count int,
  needed_count int,
  needed_g numeric
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if gear.is_caller_suspended() then
    raise exception 'your access to Gear is paused' using errcode = '42501';
  end if;
  if not gear.is_caller_set_up() then
    raise exception 'finish setting up Gear first (during the beta it needs an invite)' using errcode = '42501';
  end if;
  return query
    select coalesce(sum(c.line_weight_g) filter (where not c.is_needed), 0),
           coalesce(sum(c.line_weight_g) filter (where not c.is_needed and not c.is_worn and not c.is_consumable), 0),
           coalesce(sum(c.line_weight_g) filter (where not c.is_needed and c.is_worn), 0),
           coalesce(sum(c.line_weight_g) filter (where not c.is_needed and c.is_consumable and not c.is_worn), 0),
           (count(*) filter (where not c.is_needed))::int,
           count(c.checked_at)::int,
           (count(*) filter (where not c.is_needed and c.weight_g is null))::int,
           (count(*) filter (where not c.is_needed and c.is_typical_weight))::int,
           (count(*) filter (where c.is_needed))::int,
           coalesce(sum(c.line_weight_g) filter (where c.is_needed), 0)
    from gear.list_contents(p_collection_id) c
    having exists (select 1 from forge.collection k where k.id = p_collection_id);
end;
$$;
revoke execute on function gear.list_weight(int) from public, anon;
grant execute on function gear.list_weight(int) to authenticated;

-- What is due, as before, without gear the person doesn't have yet. The same
-- columns, so create or replace keeps the view's grants.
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
          and exists (select 1 from forge.item_type it where it.item_id = i.id and it.is_primary and it.type_id = t.type_id)))
left join lateral (
  select max(e.occurred_on) as occurred_on from gear.item_event e where e.care_task_id = t.id and e.item_id = i.id
) last_done on true
left join lateral (
  select v.value_date from forge.item_trait v join forge.trait tr on tr.id = v.trait_id
  where v.item_id = i.id and tr.key = 'purchase_date'
) bought on true
where not exists (select 1 from gear.item_need n where n.item_id = i.id);
