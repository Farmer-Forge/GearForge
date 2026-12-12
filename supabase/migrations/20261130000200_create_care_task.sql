-- v1.5 (spec 2026-11-30, sections 4 and 5): care tasks and what's due. A
-- care task is what gear needs, with an optional interval in days: for one
-- item, or a default for every item of a type in the household. An event
-- tied to a task records that it was done. gear.care_due works out, for each
-- task and each active item it covers, when it was last done and when it is
-- next due. GearForge's own table and view, in gear (no ForgeDB change).
--
-- Who may do what: members of the task's household read, add, change and
-- delete its tasks; every write needs the caller set up and not suspended.
-- Care tasks and events are the household's own record: nobody outside it
-- reads them, a person one of its collections is shared with included (the
-- spec's anti-goal), so this also narrows Task 17's read rule for events.

create table gear.care_task (
  id int generated always as identity primary key,
  household_id int not null default forge_private.get_default_household_id()
    references forge.household (id) on delete cascade,
  item_id int references forge.item (id) on delete cascade,
  type_id int references forge.type (id) on delete restrict,
  title text not null check (pg_catalog.btrim(title) <> '' and char_length(title) <= 120),
  instructions text check (char_length(instructions) <= 4000),
  interval_days int check (interval_days between 1 and 3650),
  -- The day the task starts, in the person's own calendar (the app sends
  -- their local date): a task never done counts its first interval from here.
  starts_on date not null default current_date,
  created_by uuid default auth.uid() references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- One item, or one type, never both and never neither.
  check ((item_id is null) <> (type_id is null))
);
comment on table gear.care_task is 'What gear needs, with an optional interval: for one item, or for every item of a type in the household.';
comment on constraint care_task_household_id_fkey on gear.care_task is
  'cascade: a care task means nothing without the household that keeps it.';
comment on constraint care_task_item_id_fkey on gear.care_task is
  'cascade: an item''s own care task means nothing without the item.';
comment on constraint care_task_type_id_fkey on gear.care_task is
  'block: a type is shared vocabulary and must not vanish under the care tasks using it.';
comment on constraint care_task_created_by_fkey on gear.care_task is
  'set null: an audit column; deleting an account never deletes data.';
create index care_task_household_id_idx on gear.care_task (household_id);
create index care_task_item_id_idx on gear.care_task (item_id);
create index care_task_type_id_idx on gear.care_task (type_id);
create index care_task_created_by_idx on gear.care_task (created_by);

create trigger care_task_touch_updated_at
  before update on gear.care_task
  for each row execute function forge_private.touch_updated_at();

-- An item's own task is kept by the item's household (23514 otherwise).
-- security invoker: an item the caller can't see reads as no household.
create function gear.check_care_task_household()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.item_id is not null
     and new.household_id is distinct from (select i.household_id from forge.item i where i.id = new.item_id) then
    raise exception 'a care task for an item belongs to the item''s household' using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function gear.check_care_task_household() from public, anon;
-- Only when what the task is for changes (never, through the API: no update
-- grant), so a cascade that touches another column always goes through.
create trigger care_task_check_household
  before insert or update of household_id, item_id on gear.care_task
  for each row execute function gear.check_care_task_household();

alter table gear.care_task enable row level security;

create policy "members read their household's care tasks" on gear.care_task
  for select to authenticated
  using (forge_private.is_household_member(household_id));
create policy "members add care tasks to their household" on gear.care_task
  for insert to authenticated
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended() and forge_private.is_household_member(household_id));
create policy "members change their household's care tasks" on gear.care_task
  for update to authenticated
  using (forge_private.is_household_member(household_id))
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended() and forge_private.is_household_member(household_id));
create policy "members delete their household's care tasks" on gear.care_task
  for delete to authenticated
  using (gear.is_caller_set_up() and not gear.is_caller_suspended() and forge_private.is_household_member(household_id));

-- What a task is for (its item or type, and household) is set once.
grant select, delete on gear.care_task to authenticated;
grant insert (household_id, item_id, type_id, title, instructions, interval_days, starts_on) on gear.care_task to authenticated;
grant update (title, instructions, interval_days) on gear.care_task to authenticated;
grant all on gear.care_task to service_role;

-- An event can record that a care task was done. Deleting the task keeps
-- the history.
alter table gear.item_event add column care_task_id int references gear.care_task (id) on delete set null;
comment on constraint item_event_care_task_id_fkey on gear.item_event is
  'set null: deleting a care task keeps the history of what was done.';
create index item_event_care_task_id_idx on gear.item_event (care_task_id, item_id, occurred_on desc);
grant insert (care_task_id) on gear.item_event to authenticated;

-- Events are read by the item's household only (Task 17 let anyone who can
-- reach the item read them, a collection share included).
drop policy "people read the events of items they can reach" on gear.item_event;
create policy "members read their household's events" on gear.item_event
  for select to authenticated
  using (forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));

-- An event tied to a task is for an item the task covers: the task's own
-- item, or an item of the task's type in the task's household (23514).
create function gear.check_item_event_care_task()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.care_task_id is not null and not exists (
       select 1
       from gear.care_task t
       join forge.item i on i.id = new.item_id
       where t.id = new.care_task_id
         and (t.item_id = i.id
              or (t.type_id is not null and i.household_id = t.household_id
                  and exists (select 1 from forge.item_type it
                              where it.item_id = i.id and it.is_primary and it.type_id = t.type_id)))) then
    raise exception 'care task % does not cover item %', new.care_task_id, new.item_id using errcode = '23514';
  end if;
  return new;
end;
$$;
revoke execute on function gear.check_item_event_care_task() from public, anon;
-- Only when the link is made (or, by hand, the item or task changes): an
-- event logged before its item changed type stays editable, and a cascade
-- (such as an account's deletion clearing created_by) always goes through.
create trigger item_event_check_care_task
  before insert or update of care_task_id, item_id on gear.item_event
  for each row execute function gear.check_item_event_care_task();

-- One row per care task and each item it covers (item_is_active says
-- whether the item is archived: the Maintenance page and the due badge leave
-- archived gear out; its own page still shows its dates). next_due_on counts
-- the interval from the last time it was done, else the item's purchase
-- date, else the day the task starts; null for an "as needed" task.
-- security_invoker: the caller's row level security decides what it shows.
create view gear.care_due with (security_invoker = true) as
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
) bought on true;
comment on view gear.care_due is 'Each care task and item it covers: when it was last done and when it is next due.';
revoke all on gear.care_due from public, anon;
grant select on gear.care_due to authenticated, service_role;
