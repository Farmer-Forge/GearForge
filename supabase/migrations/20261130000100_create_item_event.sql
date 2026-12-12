-- v1.5 (spec 2026-11-30, sections 4 and 5): the event log. One row per thing
-- that happened to an item: maintenance, an inspection, a repair, a
-- modification, its purchase, a loan, a milestone, or a note. GearForge's own
-- table, in gear (no ForgeDB change); access is built on ForgeDB's helpers.
--
-- Who may do what: a person reads the events of items they can reach
-- (forge_private.can_read_item, as ForgeDB does for items); members of the
-- item's household add, change and delete them. Every write also needs the
-- caller to be set up and not suspended, like GearForge's functions.

create table gear.item_event (
  id int generated always as identity primary key,
  item_id int not null references forge.item (id) on delete cascade,
  kind text not null default 'maintenance' check (kind in (
    'maintenance', 'inspection', 'repair', 'modification', 'purchase', 'loan', 'milestone', 'note')),
  occurred_on date not null default current_date,
  title text not null check (pg_catalog.btrim(title) <> '' and char_length(title) <= 120),
  notes text check (char_length(notes) <= 4000),
  cost numeric(10, 2) check (cost >= 0),
  performed_by text check (char_length(performed_by) <= 120),
  created_by uuid default auth.uid() references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table gear.item_event is 'Something that happened to an item, on a date: the event log.';
comment on constraint item_event_item_id_fkey on gear.item_event is
  'cascade: an event means nothing without its item.';
comment on constraint item_event_created_by_fkey on gear.item_event is
  'set null: an audit column; deleting an account never deletes data.';
create index item_event_item_id_idx on gear.item_event (item_id, occurred_on desc, id desc);
create index item_event_created_by_idx on gear.item_event (created_by);

create trigger item_event_touch_updated_at
  before update on gear.item_event
  for each row execute function forge_private.touch_updated_at();

alter table gear.item_event enable row level security;

create policy "people read the events of items they can reach" on gear.item_event
  for select to authenticated
  using (forge_private.can_read_item(item_id));
create policy "members log events on their household's items" on gear.item_event
  for insert to authenticated
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended()
              and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));
create policy "members change events on their household's items" on gear.item_event
  for update to authenticated
  using (forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)))
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended()
              and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));
create policy "members delete events on their household's items" on gear.item_event
  for delete to authenticated
  using (gear.is_caller_set_up() and not gear.is_caller_suspended()
         and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));

-- Grants name their columns, so the times and the author are always the
-- server's. item_id is set once: an event never moves to another item.
grant select, delete on gear.item_event to authenticated;
grant insert (item_id, kind, occurred_on, title, notes, cost, performed_by) on gear.item_event to authenticated;
grant update (kind, occurred_on, title, notes, cost, performed_by) on gear.item_event to authenticated;
grant all on gear.item_event to service_role;
