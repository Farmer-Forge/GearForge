-- v1.9 (spec 2026-12-15, section 4): the gear library and the kit templates.
-- Product data that Farmer-Forge keeps for everyone: what a piece of gear
-- generally is and weighs, and which gear makes a kit for one use. Nobody
-- owns these rows, so they are GearForge's own tables and not items and
-- lists in forge, which always belong to a household (ADR 0004).
--
-- Who may do what: any signed-in person reads every row. They hold no
-- personal data, which is why these four policies, and no others in gear,
-- are using (true). Nobody writes them through the API: the rows come from
-- migrations, and a correction is a new migration. Nothing is ever deleted:
-- is_active = false retires a row, and gear that came from it keeps it.

create table gear.library_item (
  id int generated always as identity primary key,
  key text not null unique check (key ~ '^[a-z][a-z0-9_]*$'),
  name text not null unique check (pg_catalog.btrim(name) <> ''),
  type_id int not null references forge.type (id) on delete restrict,
  weight_g numeric not null check (weight_g > 0),
  is_consumable boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table gear.library_item is 'A generic piece of gear, with its type and typical weight in grams.';
comment on constraint library_item_type_id_fkey on gear.library_item is
  'block: a type is shared vocabulary and must not vanish under the library.';
create index library_item_type_id_idx on gear.library_item (type_id);
create trigger library_item_touch_updated_at
  before update on gear.library_item
  for each row execute function forge_private.touch_updated_at();

create table gear.kit_template (
  id int generated always as identity primary key,
  key text not null unique check (key ~ '^[a-z][a-z0-9_]*$'),
  name text not null unique check (pg_catalog.btrim(name) <> ''),
  description text not null,
  group_name text not null,
  sort_order int not null default 0,
  -- The copy always gets gear of its own (a first aid kit's bandages), never
  -- gear another kit has too.
  is_always_separate boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table gear.kit_template is 'A ready-made kit for one use, which a person copies and changes.';
create trigger kit_template_touch_updated_at
  before update on gear.kit_template
  for each row execute function forge_private.touch_updated_at();

create table gear.kit_template_entry (
  kit_template_id int not null references gear.kit_template (id) on delete cascade,
  library_item_id int not null references gear.library_item (id) on delete restrict,
  quantity int not null default 1 check (quantity >= 1),
  is_worn boolean not null default false,
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  primary key (kit_template_id, library_item_id)
);
comment on table gear.kit_template_entry is 'A library item in a kit template, with how many and whether it is worn.';
comment on constraint kit_template_entry_kit_template_id_fkey on gear.kit_template_entry is
  'cascade: an entry means nothing without its template.';
comment on constraint kit_template_entry_library_item_id_fkey on gear.kit_template_entry is
  'block: a library item is retired, never deleted under a template using it.';
create index kit_template_entry_library_item_id_idx on gear.kit_template_entry (library_item_id);

create table gear.kit_template_member (
  parent_kit_template_id int not null references gear.kit_template (id) on delete cascade,
  child_kit_template_id int not null references gear.kit_template (id) on delete cascade,
  copy_name text not null check (pg_catalog.btrim(copy_name) <> ''),
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  primary key (parent_kit_template_id, child_kit_template_id),
  check (parent_kit_template_id <> child_kit_template_id)
);
comment on table gear.kit_template_member is 'A small kit inside a kit template, with the name its copy gets.';
comment on constraint kit_template_member_parent_kit_template_id_fkey on gear.kit_template_member is
  'cascade: the link means nothing without its parent template.';
comment on constraint kit_template_member_child_kit_template_id_fkey on gear.kit_template_member is
  'cascade: the link means nothing without its child template.';
create index kit_template_member_child_kit_template_id_idx on gear.kit_template_member (child_kit_template_id);

alter table gear.library_item enable row level security;
alter table gear.kit_template enable row level security;
alter table gear.kit_template_entry enable row level security;
alter table gear.kit_template_member enable row level security;

create policy "any signed-in person reads the library" on gear.library_item
  for select to authenticated using (true);
create policy "any signed-in person reads the kit templates" on gear.kit_template
  for select to authenticated using (true);
create policy "any signed-in person reads what kit templates hold" on gear.kit_template_entry
  for select to authenticated using (true);
create policy "any signed-in person reads the small kits in kit templates" on gear.kit_template_member
  for select to authenticated using (true);

grant select on gear.library_item, gear.kit_template, gear.kit_template_entry, gear.kit_template_member to authenticated;
grant all on gear.library_item, gear.kit_template, gear.kit_template_entry, gear.kit_template_member to service_role;
