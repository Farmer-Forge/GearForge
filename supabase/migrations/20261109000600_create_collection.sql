-- Collections: where things are and how they are grouped, plus the link,
-- sharing and check-off tables, and the rules that keep the graph sound.
-- The graph: collection.parent_collection_id (where a collection physically
-- is) and collection_member (a collection listed in another) are both edges.
-- RLS is enabled on every table; policies come with the access helpers.

create table forge.collection (
  id int generated always as identity primary key,
  household_id int not null default forge_private.get_default_household_id()
    references forge.household (id) on delete cascade,
  collection_type_id int not null references forge.collection_type (id) on delete restrict,
  -- Deferred: when a collection is deleted, its children move up to its
  -- parent in an after-statement trigger, so the check waits for commit.
  parent_collection_id int references forge.collection (id) deferrable initially deferred,
  name text not null check (pg_catalog.btrim(name) <> ''),
  description text,
  is_active boolean not null default true,
  created_by uuid references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (parent_collection_id <> id)
);
comment on table forge.collection is 'A group of things owned by a household: a place, a container, a list.';
comment on constraint collection_household_id_fkey on forge.collection is
  'cascade: a collection means nothing without the household that owns it.';
comment on constraint collection_collection_type_id_fkey on forge.collection is
  'block: a collection type is shared vocabulary and must not vanish under its collections.';
comment on constraint collection_parent_collection_id_fkey on forge.collection is
  'no action, deferred: deleting a parent moves its children up to the grandparent (collection_reparent_children).';
comment on constraint collection_created_by_fkey on forge.collection is
  'set null: an audit column; deleting an account never deletes data.';
create index collection_household_id_idx on forge.collection (household_id);
create index collection_collection_type_id_idx on forge.collection (collection_type_id);
create index collection_parent_collection_id_idx on forge.collection (parent_collection_id);
create index collection_created_by_idx on forge.collection (created_by);

create table forge.collection_trait (
  collection_id int not null references forge.collection (id) on delete cascade,
  trait_id int not null references forge.trait (id) on delete restrict,
  value_text text,
  value_num numeric,
  value_bool boolean,
  value_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (collection_id, trait_id),
  check (num_nonnulls(value_text, value_num, value_bool, value_date) = 1)
);
comment on table forge.collection_trait is 'A trait value on a collection.';
comment on constraint collection_trait_collection_id_fkey on forge.collection_trait is
  'cascade: a value means nothing without its collection.';
comment on constraint collection_trait_trait_id_fkey on forge.collection_trait is
  'block: a trait is shared vocabulary and must not vanish under the values using it.';
create index collection_trait_trait_id_idx on forge.collection_trait (trait_id);

create table forge.item_collection (
  item_id int not null references forge.item (id) on delete cascade,
  collection_id int not null references forge.collection (id) on delete cascade,
  sort_order int not null default 0,
  added_by uuid references public.profile (id) on delete set null,
  added_at timestamptz not null default now(),
  primary key (item_id, collection_id)
);
comment on table forge.item_collection is 'An item is in a collection.';
comment on constraint item_collection_item_id_fkey on forge.item_collection is
  'cascade: the link means nothing without its item.';
comment on constraint item_collection_collection_id_fkey on forge.item_collection is
  'cascade: the link means nothing without its collection; the item survives.';
comment on constraint item_collection_added_by_fkey on forge.item_collection is
  'set null: an audit column; deleting an account never deletes data.';
create index item_collection_collection_id_idx on forge.item_collection (collection_id);
create index item_collection_added_by_idx on forge.item_collection (added_by);

create table forge.collection_member (
  parent_collection_id int not null references forge.collection (id) on delete cascade,
  child_collection_id int not null references forge.collection (id) on delete cascade,
  sort_order int not null default 0,
  added_by uuid references public.profile (id) on delete set null,
  added_at timestamptz not null default now(),
  primary key (parent_collection_id, child_collection_id),
  check (parent_collection_id <> child_collection_id)
);
comment on table forge.collection_member is 'A collection is listed in another collection.';
comment on constraint collection_member_parent_collection_id_fkey on forge.collection_member is
  'cascade: the link means nothing without its parent; the child survives.';
comment on constraint collection_member_child_collection_id_fkey on forge.collection_member is
  'cascade: the link means nothing without its child.';
comment on constraint collection_member_added_by_fkey on forge.collection_member is
  'set null: an audit column; deleting an account never deletes data.';
create index collection_member_child_collection_id_idx on forge.collection_member (child_collection_id);
create index collection_member_added_by_idx on forge.collection_member (added_by);

create table forge.collection_share (
  collection_id int not null references forge.collection (id) on delete cascade,
  profile_id uuid not null references public.profile (id) on delete cascade,
  role text not null check (role in ('viewer', 'editor')),
  shared_by uuid references public.profile (id) on delete set null,
  shared_at timestamptz not null default now(),
  primary key (collection_id, profile_id)
);
comment on table forge.collection_share is 'A collection, and everything under it, shared with a person outside its household.';
comment on constraint collection_share_collection_id_fkey on forge.collection_share is
  'cascade: a share means nothing without its collection.';
comment on constraint collection_share_profile_id_fkey on forge.collection_share is
  'cascade: a share means nothing without the person it is for.';
comment on constraint collection_share_shared_by_fkey on forge.collection_share is
  'set null: an audit column; deleting an account never deletes data.';
create index collection_share_profile_id_idx on forge.collection_share (profile_id);
create index collection_share_shared_by_idx on forge.collection_share (shared_by);

create table forge.collection_check (
  collection_id int not null references forge.collection (id) on delete cascade,
  item_id int not null references forge.item (id) on delete cascade,
  checked_at timestamptz not null default now(),
  checked_by uuid references public.profile (id) on delete set null,
  primary key (collection_id, item_id)
);
comment on table forge.collection_check is
  'An item checked off while checking a root collection. A row means checked; no row means not checked.';
comment on constraint collection_check_collection_id_fkey on forge.collection_check is
  'cascade: a check means nothing without the root it was made from.';
comment on constraint collection_check_item_id_fkey on forge.collection_check is
  'cascade: a check means nothing without its item.';
comment on constraint collection_check_checked_by_fkey on forge.collection_check is
  'set null: an audit column; deleting an account never deletes data.';
create index collection_check_item_id_idx on forge.collection_check (item_id);
create index collection_check_checked_by_idx on forge.collection_check (checked_by);

-- Same household: a parent, a listed collection and a linked item must belong
-- to the same household as the collection they are linked to. security
-- definer, so it judges the real rows and not what the caller can see.
-- Trigger only: Postgres refuses a direct call.
create function forge_private.require_same_household()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent int;
  v_other int;
begin
  if tg_table_name = 'collection' then
    if new.parent_collection_id is null then
      return new;
    end if;
    v_parent := new.household_id;
    select c.household_id into v_other from forge.collection c where c.id = new.parent_collection_id;
  elsif tg_table_name = 'collection_member' then
    select c.household_id into v_parent from forge.collection c where c.id = new.parent_collection_id;
    select c.household_id into v_other from forge.collection c where c.id = new.child_collection_id;
  else  -- item_collection
    select c.household_id into v_parent from forge.collection c where c.id = new.collection_id;
    select i.household_id into v_other from forge.item i where i.id = new.item_id;
  end if;
  if v_parent is distinct from v_other then
    raise exception '% must link rows of one household', tg_table_name using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.require_same_household() from public, anon, authenticated;

-- No cycles across the combined graph. An edge parent -> child is rejected
-- when parent is already reachable from child by any mix of both edge types.
-- The household's graph is locked first, so two concurrent inserts can't
-- form a cycle together. security definer: it must see every edge.
create function forge_private.reject_collection_cycle()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_parent int;
  v_child int;
  v_household_id int;
begin
  if tg_table_name = 'collection' then
    v_parent := new.parent_collection_id;
    v_child := new.id;
    v_household_id := new.household_id;
  else
    v_parent := new.parent_collection_id;
    v_child := new.child_collection_id;
    select c.household_id into v_household_id from forge.collection c where c.id = new.parent_collection_id;
  end if;
  if v_parent is null then
    return new;
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('forge.collection_graph'), coalesce(v_household_id, 0));
  if exists (
    with recursive edge (parent_id, child_id) as (
      select c.parent_collection_id, c.id from forge.collection c
      where c.parent_collection_id is not null and c.household_id = v_household_id
      union all
      select m.parent_collection_id, m.child_collection_id from forge.collection_member m
      join forge.collection c on c.id = m.parent_collection_id and c.household_id = v_household_id
    ),
    down (id) as (
      select v_child
      union
      select e.child_id from down d join edge e on e.parent_id = d.id
    )
    select 1 from down where down.id = v_parent
  ) then
    raise exception 'collection % cannot contain collection %: that would make a cycle', v_parent, v_child
      using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.reject_collection_cycle() from public, anon, authenticated;

-- Deleting collections: children (by parent_collection_id) move up to the
-- nearest ancestor that survives the statement, or to the top. Done once per
-- statement from the deleted rows, so multi-row and cascaded deletes work.
create function forge_private.reparent_children()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  with recursive up (id, target) as (
    select d.id, d.parent_collection_id from deleted_collection d
    union
    select up.id, d.parent_collection_id from up join deleted_collection d on d.id = up.target
  ),
  resolved as (
    select up.id, up.target from up
    where up.target is null or not exists (select 1 from deleted_collection d where d.id = up.target)
  )
  update forge.collection c set parent_collection_id = r.target
  from resolved r
  where c.parent_collection_id = r.id;
  return null;
end;
$$;
revoke execute on function forge_private.reparent_children() from public, anon, authenticated;

create trigger collection_touch_updated_at
  before update on forge.collection
  for each row execute function forge_private.touch_updated_at();
create trigger collection_stamp_audit
  before insert or update on forge.collection
  for each row execute function forge_private.stamp_audit_columns('created_by');
create trigger collection_keep_household_id
  before update on forge.collection
  for each row execute function forge_private.keep_household_id();
create trigger collection_require_same_household
  before insert or update of parent_collection_id, household_id on forge.collection
  for each row execute function forge_private.require_same_household();
create trigger collection_reject_cycle
  before insert or update of parent_collection_id on forge.collection
  for each row execute function forge_private.reject_collection_cycle();
create trigger collection_reparent_children
  after delete on forge.collection
  referencing old table as deleted_collection
  for each statement execute function forge_private.reparent_children();

create trigger collection_trait_touch_updated_at
  before update on forge.collection_trait
  for each row execute function forge_private.touch_updated_at();
create trigger collection_trait_validate_value
  before insert or update on forge.collection_trait
  for each row execute function forge_private.validate_trait_value();

create trigger item_collection_stamp_audit
  before insert or update on forge.item_collection
  for each row execute function forge_private.stamp_audit_columns('added_by');
create trigger item_collection_require_same_household
  before insert or update on forge.item_collection
  for each row execute function forge_private.require_same_household();

create trigger collection_member_stamp_audit
  before insert or update on forge.collection_member
  for each row execute function forge_private.stamp_audit_columns('added_by');
create trigger collection_member_require_same_household
  before insert or update on forge.collection_member
  for each row execute function forge_private.require_same_household();
create trigger collection_member_reject_cycle
  before insert or update on forge.collection_member
  for each row execute function forge_private.reject_collection_cycle();

create trigger collection_share_stamp_audit
  before insert or update on forge.collection_share
  for each row execute function forge_private.stamp_audit_columns('shared_by');

create trigger collection_check_stamp_audit
  before insert or update on forge.collection_check
  for each row execute function forge_private.stamp_audit_columns('checked_by');

alter table forge.collection enable row level security;
alter table forge.collection_trait enable row level security;
alter table forge.item_collection enable row level security;
alter table forge.collection_member enable row level security;
alter table forge.collection_share enable row level security;
alter table forge.collection_check enable row level security;

-- Insert grants name their columns, so the *_at times are always the
-- server's. Audit columns are granted but the stamp trigger overwrites them.
-- No insert on collection_share in this phase (Shawn, 2026-11-08): sharing
-- needs an invite-and-accept step, which is later work.
grant select, delete on forge.collection, forge.collection_trait, forge.item_collection,
  forge.collection_member, forge.collection_share to authenticated;
grant insert (household_id, collection_type_id, parent_collection_id, name, description, is_active, created_by) on forge.collection to authenticated;
grant insert (collection_id, trait_id, value_text, value_num, value_bool, value_date) on forge.collection_trait to authenticated;
grant insert (item_id, collection_id, sort_order, added_by) on forge.item_collection to authenticated;
grant insert (parent_collection_id, child_collection_id, sort_order, added_by) on forge.collection_member to authenticated;
grant update (collection_type_id, parent_collection_id, name, description, is_active) on forge.collection to authenticated;
grant update (value_text, value_num, value_bool, value_date) on forge.collection_trait to authenticated;
grant update (sort_order) on forge.item_collection to authenticated;
grant update (sort_order) on forge.collection_member to authenticated;
grant update (role) on forge.collection_share to authenticated;
-- collection_check: read only. Every write goes through the check-off functions.
grant select on forge.collection_check to authenticated;
grant all on forge.collection, forge.collection_trait, forge.item_collection, forge.collection_member,
  forge.collection_share, forge.collection_check to service_role;
