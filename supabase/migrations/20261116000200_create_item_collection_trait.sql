-- v0.2.0: trait values on an item-in-collection link: a property of the item
-- where it sits in this collection, not of the item everywhere. Same shape,
-- value rules and access as item_trait. The row hangs off its link, which is
-- already same-household, so no same-household trigger is needed here.
-- Which traits a link may carry is the app's choice, as it is for items.

create table forge.item_collection_trait (
  item_id int not null,
  collection_id int not null,
  trait_id int not null references forge.trait (id) on delete restrict,
  value_text text,
  value_num numeric,
  value_bool boolean,
  value_date date,
  created_by uuid references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (item_id, collection_id, trait_id),
  foreign key (item_id, collection_id) references forge.item_collection (item_id, collection_id) on delete cascade,
  check (num_nonnulls(value_text, value_num, value_bool, value_date) = 1)
);
comment on table forge.item_collection_trait is 'A trait value on an item-in-collection link.';
comment on constraint item_collection_trait_item_id_collection_id_fkey on forge.item_collection_trait is
  'cascade: a value means nothing without its link; removing the item from the collection removes it.';
comment on constraint item_collection_trait_trait_id_fkey on forge.item_collection_trait is
  'block: a trait is shared vocabulary and must not vanish under the values using it.';
comment on constraint item_collection_trait_created_by_fkey on forge.item_collection_trait is
  'set null: an audit column; deleting an account never deletes data.';
create index item_collection_trait_trait_id_idx on forge.item_collection_trait (trait_id);
create index item_collection_trait_created_by_idx on forge.item_collection_trait (created_by);

create trigger item_collection_trait_touch_updated_at
  before update on forge.item_collection_trait
  for each row execute function forge_private.touch_updated_at();
create trigger item_collection_trait_stamp_audit
  before insert or update on forge.item_collection_trait
  for each row execute function forge_private.stamp_audit_columns('created_by');
create trigger item_collection_trait_validate_value
  before insert or update on forge.item_collection_trait
  for each row execute function forge_private.validate_trait_value();

alter table forge.item_collection_trait enable row level security;

-- Rows are judged by the collection's household, like item_collection.
create policy "people read link traits in collections they can reach" on forge.item_collection_trait
  for select to authenticated
  using (forge_private.can_read_collection(collection_id));
create policy "members write link traits in their household's collections" on forge.item_collection_trait
  for all to authenticated
  using (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = item_collection_trait.collection_id)))
  with check (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = item_collection_trait.collection_id)));

-- Insert grants name their columns, so created_at and updated_at are always
-- the server's time. created_by is granted but the stamp trigger overwrites it.
grant select, delete on forge.item_collection_trait to authenticated;
grant insert (item_id, collection_id, trait_id, value_text, value_num, value_bool, value_date, created_by)
  on forge.item_collection_trait to authenticated;
grant update (value_text, value_num, value_bool, value_date) on forge.item_collection_trait to authenticated;
grant all on forge.item_collection_trait to service_role;
