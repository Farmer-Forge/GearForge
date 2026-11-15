-- Items: the things a household owns, their types and their trait values.
-- RLS is enabled on every table; policies come with the access helpers.

-- The caller's default household, used as the default household_id of new
-- items and collections. Null when there is none, so the insert fails the
-- not-null constraint and the app recovers by calling forge.ensure_profile().
create function forge_private.get_default_household_id()
returns int
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Authorization: answers only about the caller; no signed-in user means null.
  if auth.uid() is null then
    return null;
  end if;
  return (select s.default_household_id from forge.profile_setting s where s.profile_id = auth.uid());
end;
$$;
revoke execute on function forge_private.get_default_household_id() from public, anon;
grant execute on function forge_private.get_default_household_id() to authenticated, service_role;

-- household_id can never change on item or collection: a moved row would break
-- the same-household rule or vanish from other collections.
create function forge_private.keep_household_id()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.household_id is distinct from old.household_id then
    raise exception '%.household_id cannot change', tg_table_name using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.keep_household_id() from public, anon, authenticated;

-- A trait value: exactly one value_* is set (a check constraint), and it is
-- the one the trait's data_type says. An option is stored in value_text and
-- must be one of the trait's options. security definer so it judges the real
-- vocabulary rows. Trigger only: Postgres refuses a direct call.
create function forge_private.validate_trait_value()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_data_type text;
begin
  select t.data_type into v_data_type from forge.trait t where t.id = new.trait_id;
  if v_data_type is null then
    return new;  -- the foreign key reports the missing trait
  end if;
  if (v_data_type in ('text', 'option') and new.value_text is null)
     or (v_data_type = 'number' and new.value_num is null)
     or (v_data_type = 'boolean' and new.value_bool is null)
     or (v_data_type = 'date' and new.value_date is null) then
    raise exception 'trait % holds % values', new.trait_id, v_data_type using errcode = '23514';
  end if;
  if v_data_type = 'option' and not exists (
       select 1 from forge.trait_option o where o.trait_id = new.trait_id and o.value = new.value_text) then
    raise exception '% is not an option of trait %', new.value_text, new.trait_id using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function forge_private.validate_trait_value() from public, anon, authenticated;

create table forge.item (
  id int generated always as identity primary key,
  household_id int not null default forge_private.get_default_household_id()
    references forge.household (id) on delete cascade,
  name text not null check (pg_catalog.btrim(name) <> ''),
  description text,
  is_active boolean not null default true,
  created_by uuid references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_by uuid references public.profile (id) on delete set null,
  updated_at timestamptz not null default now()
);
comment on table forge.item is 'A physical thing owned by a household.';
comment on constraint item_household_id_fkey on forge.item is
  'cascade: an item means nothing without the household that owns it.';
comment on constraint item_created_by_fkey on forge.item is
  'set null: an audit column; deleting an account never deletes data.';
comment on constraint item_updated_by_fkey on forge.item is
  'set null: an audit column; deleting an account never deletes data.';
create index item_household_id_idx on forge.item (household_id);
create index item_created_by_idx on forge.item (created_by);
create index item_updated_by_idx on forge.item (updated_by);

create trigger item_touch_updated_at
  before update on forge.item
  for each row execute function forge_private.touch_updated_at();
create trigger item_stamp_audit
  before insert or update on forge.item
  for each row execute function forge_private.stamp_audit_columns('created_by', 'updated_by');
create trigger item_keep_household_id
  before update on forge.item
  for each row execute function forge_private.keep_household_id();

create table forge.item_type (
  item_id int not null references forge.item (id) on delete cascade,
  type_id int not null references forge.type (id) on delete restrict,
  is_primary boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (item_id, type_id)
);
comment on table forge.item_type is 'Which types an item has; at most one is primary.';
comment on constraint item_type_item_id_fkey on forge.item_type is
  'cascade: the link means nothing without its item.';
comment on constraint item_type_type_id_fkey on forge.item_type is
  'block: a type is shared vocabulary and must not vanish under the items using it.';
create index item_type_type_id_idx on forge.item_type (type_id);
create unique index item_type_item_id_is_primary_idx on forge.item_type (item_id) where is_primary;

create table forge.item_trait (
  item_id int not null references forge.item (id) on delete cascade,
  trait_id int not null references forge.trait (id) on delete restrict,
  value_text text,
  value_num numeric,
  value_bool boolean,
  value_date date,
  created_by uuid references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (item_id, trait_id),
  check (num_nonnulls(value_text, value_num, value_bool, value_date) = 1)
);
comment on table forge.item_trait is 'A trait value on an item.';
comment on constraint item_trait_item_id_fkey on forge.item_trait is
  'cascade: a value means nothing without its item.';
comment on constraint item_trait_trait_id_fkey on forge.item_trait is
  'block: a trait is shared vocabulary and must not vanish under the values using it.';
comment on constraint item_trait_created_by_fkey on forge.item_trait is
  'set null: an audit column; deleting an account never deletes data.';
create index item_trait_trait_id_idx on forge.item_trait (trait_id);
create index item_trait_created_by_idx on forge.item_trait (created_by);

create trigger item_trait_touch_updated_at
  before update on forge.item_trait
  for each row execute function forge_private.touch_updated_at();
create trigger item_trait_stamp_audit
  before insert or update on forge.item_trait
  for each row execute function forge_private.stamp_audit_columns('created_by');
create trigger item_trait_validate_value
  before insert or update on forge.item_trait
  for each row execute function forge_private.validate_trait_value();

alter table forge.item enable row level security;
alter table forge.item_type enable row level security;
alter table forge.item_trait enable row level security;

-- Insert grants name their columns, so created_at and updated_at are always
-- the server's time. Audit columns are granted but the stamp trigger
-- overwrites them with the caller.
grant select, delete on forge.item, forge.item_type, forge.item_trait to authenticated;
grant insert (household_id, name, description, is_active, created_by, updated_by) on forge.item to authenticated;
grant insert (item_id, type_id, is_primary) on forge.item_type to authenticated;
grant insert (item_id, trait_id, value_text, value_num, value_bool, value_date, created_by) on forge.item_trait to authenticated;
grant update (name, description, is_active) on forge.item to authenticated;
grant update (is_primary) on forge.item_type to authenticated;
grant update (value_text, value_num, value_bool, value_date) on forge.item_trait to authenticated;
grant all on forge.item, forge.item_type, forge.item_trait to service_role;
