-- Vocabulary: item types, traits, trait options and collection types.
-- Global to the project: any signed-in user reads them, only an app admin
-- writes them (policies come with the access helpers). Referred to by key,
-- which never changes once created: key is left out of every update grant.

create table forge.type (
  id int generated always as identity primary key,
  key text not null unique check (key ~ '^[a-z][a-z0-9_]*$'),
  name text not null check (pg_catalog.btrim(name) <> ''),
  short_name text,
  created_at timestamptz not null default now()
);
comment on table forge.type is 'An item type: a class of item, saying which traits an item can carry.';

create table forge.trait (
  id int generated always as identity primary key,
  key text not null unique check (key ~ '^[a-z][a-z0-9_]*$'),
  label text not null check (pg_catalog.btrim(label) <> ''),
  data_type text not null check (data_type in ('text', 'number', 'boolean', 'date', 'option')),
  unit text,
  created_at timestamptz not null default now()
);
comment on table forge.trait is 'A property an item or collection can carry. unit is display text; values are stored as entered.';

create table forge.trait_option (
  trait_id int not null references forge.trait (id) on delete restrict,
  value text not null check (pg_catalog.btrim(value) <> ''),
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  primary key (trait_id, value)
);
comment on table forge.trait_option is 'The allowed values of an option trait.';
comment on constraint trait_option_trait_id_fkey on forge.trait_option is
  'block: a trait with options must have its options removed first, so vocabulary never vanishes silently.';

create table forge.type_trait (
  type_id int not null references forge.type (id) on delete restrict,
  trait_id int not null references forge.trait (id) on delete restrict,
  is_required boolean not null default false,
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  primary key (type_id, trait_id)
);
comment on table forge.type_trait is 'Which traits a type offers. is_required is enforced by the app, not here.';
comment on constraint type_trait_type_id_fkey on forge.type_trait is
  'block: a type that still offers traits must have them unlinked first, so vocabulary never vanishes silently.';
comment on constraint type_trait_trait_id_fkey on forge.type_trait is
  'block: a trait still offered by a type must be unlinked first, so vocabulary never vanishes silently.';
create index type_trait_trait_id_idx on forge.type_trait (trait_id);

create table forge.collection_type (
  id int generated always as identity primary key,
  key text not null unique check (key ~ '^[a-z][a-z0-9_]*$'),
  name text not null check (pg_catalog.btrim(name) <> ''),
  short_name text,
  created_at timestamptz not null default now()
);
comment on table forge.collection_type is 'A collection type: a class of collection.';

alter table forge.type enable row level security;
alter table forge.trait enable row level security;
alter table forge.trait_option enable row level security;
alter table forge.type_trait enable row level security;
alter table forge.collection_type enable row level security;

-- Insert grants name their columns, so created_at is always the server's time.
grant select, delete on forge.type, forge.trait, forge.trait_option, forge.type_trait, forge.collection_type to authenticated;
grant insert (key, name, short_name) on forge.type to authenticated;
grant insert (key, label, data_type, unit) on forge.trait to authenticated;
grant insert (trait_id, value, sort_order) on forge.trait_option to authenticated;
grant insert (type_id, trait_id, is_required, sort_order) on forge.type_trait to authenticated;
grant insert (key, name, short_name) on forge.collection_type to authenticated;
grant update (name, short_name) on forge.type to authenticated;
grant update (label, data_type, unit) on forge.trait to authenticated;
grant update (sort_order) on forge.trait_option to authenticated;
grant update (is_required, sort_order) on forge.type_trait to authenticated;
grant update (name, short_name) on forge.collection_type to authenticated;
grant all on forge.type, forge.trait, forge.trait_option, forge.type_trait, forge.collection_type to service_role;
