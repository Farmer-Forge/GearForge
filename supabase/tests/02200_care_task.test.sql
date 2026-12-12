-- v1.5 (spec 2026-11-30, sections 4 and 5): care tasks and what's due. Pat
-- keeps rain jackets and a tent; Sam is in another household (and, later,
-- Pat joins it too); Sue is suspended; Lee never finished setup.
begin;
select plan(43);

select tests.create_user('ct-pat@example.test') as pat \gset
select tests.create_user('ct-sam@example.test') as sam \gset
select tests.create_user('ct-sue@example.test') as sue \gset
select tests.create_user('ct-lee@example.test') as lee \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'sue'::uuid);

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Shell A', 'rain_gear', '{"purchase_date": "2026-01-10"}') as shell_a \gset
select gear.save_item('TEST Shell B', 'rain_gear') as shell_b \gset
select gear.save_item('TEST Old shell', 'rain_gear') as shell_old \gset
select gear.save_item('TEST Tent', 'tent') as tent \gset
update forge.item set is_active = false where id = :shell_old;
select default_household_id as pat_hh from forge.profile_setting where profile_id = :'pat'::uuid \gset
select tests.clear_authentication();
select id as rain_gear from forge.type where key = 'rain_gear' \gset
select id as tent_type from forge.type where key = 'tent' \gset

-- Pat's tasks: a default for all rain gear, one for the tent, one as needed.
select tests.authenticate_as(:'pat'::uuid);
insert into gear.care_task (type_id, title, interval_days) values (:rain_gear, 'TEST Re-apply DWR', 365) returning id as dwr \gset
insert into gear.care_task (item_id, title, instructions, interval_days) values (:tent, 'TEST Seal seams', 'Seam grip on the fly', 180) returning id as seams \gset
insert into gear.care_task (item_id, title) values (:tent, 'TEST Wash') returning id as wash \gset
select is((select household_id from gear.care_task where id = :dwr), :pat_hh, 'a task is kept by the caller''s household');
select is((select created_by from gear.care_task where id = :seams), :'pat'::uuid, 'its author is the caller');
select throws_ok(format($$insert into gear.care_task (item_id, type_id, title) values (%s, %s, 'TEST Both')$$, :tent, :tent_type), '23514', null,
  'a task is for an item or a type, not both');
select throws_ok($$insert into gear.care_task (title) values ('TEST Neither')$$, '23514', null, 'and not neither');
select throws_ok(format($$insert into gear.care_task (item_id, title, interval_days) values (%s, 'TEST x', 0)$$, :tent), '23514', null,
  'an interval is at least one day');
select throws_ok(format($$insert into gear.care_task (item_id, title) values (%s, '  ')$$, :tent), '23514', null, 'a blank title is refused');
select throws_ok(format($$update gear.care_task set item_id = %s where id = %s$$, :shell_a, :seams), '42501', null,
  'a task never moves to another item');

-- What's due.
select results_eq(
  format($$select item_name::text, title::text, coalesce(last_done_on::text, '-'), coalesce(next_due_on::text, '-')
           from gear.care_due where care_task_id in (%s, %s, %s) order by item_name collate "C", title collate "C"$$, :dwr, :seams, :wash),
  format($$values ('TEST Old shell'::text, 'TEST Re-apply DWR'::text, '-'::text, %L::text),
                  ('TEST Shell A', 'TEST Re-apply DWR', '-', '2027-01-10'),
                  ('TEST Shell B', 'TEST Re-apply DWR', '-', %L),
                  ('TEST Tent', 'TEST Seal seams', '-', %L),
                  ('TEST Tent', 'TEST Wash', '-', '-')$$,
         ((select starts_on from gear.care_task where id = :dwr) + 365)::text,
         ((select starts_on from gear.care_task where id = :dwr) + 365)::text,
         ((select starts_on from gear.care_task where id = :seams) + 180)::text),
  'a type task covers each item of the type, archived too; never done, it counts from the purchase date, else the day it starts; as needed is never due');

select tests.authenticate_as(:'pat'::uuid);
insert into gear.care_task (item_id, title, interval_days, starts_on) values (:tent, 'TEST Check pegs', 30, '2026-06-01') returning id as pegs \gset
select tests.clear_authentication();
select is((select next_due_on::text from gear.care_due where care_task_id = :pegs), '2026-07-01',
  'the app sends the person''s own date as the day it starts, and the first interval counts from it');

insert into gear.item_event (item_id, care_task_id, occurred_on, title) values (:shell_b, :dwr, '2026-03-01', 'TEST Re-applied DWR');
insert into gear.item_event (item_id, care_task_id, occurred_on, title) values (:shell_b, :dwr, '2025-03-01', 'TEST Older');
select is((select last_done_on::text || ' ' || next_due_on::text from gear.care_due where care_task_id = :dwr and item_id = :shell_b),
  '2026-03-01 2027-03-01', 'doing it counts the interval from the last time');
select is((select next_due_on::text from gear.care_due where care_task_id = :dwr and item_id = :shell_a), '2027-01-10',
  'and only for the item it was done on');
select is((select string_agg(item_is_active::text, ',') from gear.care_due where item_id = :shell_old), 'false',
  'archived gear keeps its dates, marked archived (the Maintenance page and the due badge leave it out)');
select is((select count(*) from gear.care_due where care_task_id = :dwr and item_id = :tent), 0::bigint, 'nor gear of another type');

-- An event tied to a task is for an item the task covers.
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, title) values (%s, %s, 'TEST Wrong item')$$, :tent, :dwr), '23514', null,
  'a rain gear task cannot be logged on the tent');
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, title) values (%s, %s, 'TEST Wrong item')$$, :shell_a, :seams), '23514', null,
  'nor the tent''s own task on a jacket');
select lives_ok(format($$insert into gear.item_event (item_id, care_task_id, title) values (%s, %s, 'TEST Sealed')$$, :tent, :seams),
  'the tent''s task is logged on the tent');
select tests.clear_authentication();

-- Changing and deleting.
select tests.authenticate_as(:'pat'::uuid);
select lives_ok(format($$update gear.care_task set interval_days = 90, title = 'TEST Seal the seams' where id = %s$$, :seams), 'Pat changes a task');
select is((select next_due_on - last_done_on from gear.care_due where care_task_id = :seams), 90, 'and its due date follows the new interval');
select lives_ok(format($$delete from gear.care_task where id = %s$$, :seams), 'Pat deletes a task');
select is((select count(*)::text || ':' || coalesce(max(care_task_id)::text, 'none') from gear.item_event where item_id = :tent and title = 'TEST Sealed'),
  '1:none', 'and its events stay in the history, no longer tied to it');
select tests.clear_authentication();

-- Another household.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam shell', 'rain_gear') as sam_shell \gset
select is((select count(*) from gear.care_task where household_id = :pat_hh), 0::bigint, 'another household sees none of Pat''s tasks');
select is((select count(*) from gear.care_due where care_task_id = :dwr), 0::bigint, 'nor what is due for them');
select is((select count(*) from gear.care_due where item_id = :sam_shell), 0::bigint, 'and Pat''s rain gear default doesn''t cover Sam''s rain gear');
select throws_ok(format($$insert into gear.care_task (household_id, type_id, title) values (%s, %s, 'TEST Sneaky')$$, :pat_hh, :rain_gear), '42501', null,
  'Sam cannot add a task to Pat''s household');
select throws_ok(format($$insert into gear.care_task (item_id, title) values (%s, 'TEST Sneaky')$$, :tent), '23514', null,
  'nor a task for Pat''s item');
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, title) values (%s, %s, 'TEST Sneaky')$$, :sam_shell, :dwr), '23514', null,
  'nor log Pat''s task on his own gear');
update gear.care_task set title = 'TEST Sneaky' where id = :dwr;
delete from gear.care_task where id = :dwr;
select tests.clear_authentication();
select is((select title from gear.care_task where id = :dwr), 'TEST Re-apply DWR', 'nor change or delete one');

-- Someone in two households: Pat joins Sam's. Pat's rain gear default
-- still covers only gear in Pat's household, and can't be logged on Sam's.
select default_household_id as sam_hh from forge.profile_setting where profile_id = :'sam'::uuid \gset
insert into forge.household_member (household_id, profile_id, role) values (:sam_hh, :'pat'::uuid, 'member');
select tests.authenticate_as(:'pat'::uuid);
select is((select count(*) from forge.item where id = :sam_shell), 1::bigint, 'Pat, now in Sam''s household too, sees Sam''s rain gear');
select is((select count(*) from gear.care_due where care_task_id = :dwr and item_id = :sam_shell), 0::bigint,
  'but his own household''s default doesn''t cover it');
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, title) values (%s, %s, 'TEST Wrong household')$$, :sam_shell, :dwr), '23514', null,
  'and can''t be logged on it');
select tests.clear_authentication();

-- Suspended, never set up, and anon.
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
insert into gear.care_task (type_id, title) values (:rain_gear, 'TEST Sue task') returning id as sue_task \gset
select tests.clear_authentication();
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;
select tests.authenticate_as(:'sue'::uuid);
select throws_ok(format($$insert into gear.care_task (type_id, title) values (%s, 'TEST Blocked')$$, :rain_gear), '42501', null,
  'a suspended person cannot add a care task');
select throws_ok(format($$update gear.care_task set title = 'TEST Blocked' where id = %s$$, :sue_task), '42501', null,
  'nor change one');
delete from gear.care_task where id = :sue_task;
select tests.clear_authentication();
select is((select title from gear.care_task where id = :sue_task), 'TEST Sue task', 'nor delete one');
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select throws_ok(format($$insert into gear.care_task (type_id, title) values (%s, 'TEST Uninvited')$$, :rain_gear), '42501', null,
  'someone never set up cannot add a care task');
select tests.clear_authentication();

-- An event logged before its item changed type stays editable, and a cascade
-- that touches it (an account deleted: created_by set null) goes through.
update forge.item_type set type_id = :tent_type where item_id = :shell_b and is_primary;
select tests.authenticate_as(:'pat'::uuid);
select lives_ok(format($$update gear.item_event set notes = 'TEST noted later' where item_id = %s and title = 'TEST Re-applied DWR'$$, :shell_b),
  'an event tied to a type task stays editable after its item changes type');
select tests.clear_authentication();
select lives_ok(format($$update gear.item_event set created_by = null where item_id = %s$$, :shell_b),
  'and clearing its author (as deleting an account does) goes through');

-- Deleting an item deletes its own tasks and its events.
select tests.authenticate_as(:'pat'::uuid);
insert into gear.item_event (item_id, care_task_id, title) values (:tent, :wash, 'TEST Washed');
delete from forge.item where id = :tent;
select tests.clear_authentication();
select is((select count(*) from gear.care_task where item_id = :tent) + (select count(*) from gear.item_event where item_id = :tent), 0::bigint,
  'deleting an item deletes its own care tasks and its events');

-- Deleting a household deletes its care tasks, and its items' events with them.
insert into forge.household (name) values ('TEST Doomed') returning id as doomed_hh \gset
insert into forge.item (household_id, name) values (:doomed_hh, 'TEST Doomed pack') returning id as doomed_item \gset
insert into gear.care_task (household_id, item_id, title) values (:doomed_hh, :doomed_item, 'TEST Doomed own') returning id as doomed_own \gset
insert into gear.care_task (household_id, type_id, title) values (:doomed_hh, :rain_gear, 'TEST Doomed default');
insert into gear.item_event (item_id, care_task_id, title) values (:doomed_item, :doomed_own, 'TEST Doomed event');
delete from forge.household where id = :doomed_hh;
select is((select count(*) from gear.care_task where household_id = :doomed_hh) + (select count(*) from gear.item_event where item_id = :doomed_item), 0::bigint,
  'deleting a household deletes its care tasks and its items'' events');

-- A collection share lets Vic, outside Pat's household, see Pat's pack, but
-- not its care tasks, its events or what's due on it.
select tests.create_user('ct-vic@example.test') as vic \gset
insert into forge.item (household_id, name) values (:pat_hh, 'TEST Shared pack') returning id as pack \gset
insert into forge.collection (household_id, collection_type_id, name)
  select :pat_hh, id, 'TEST Shared kit' from forge.collection_type where key = 'kit' returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:pack, :kit);
insert into forge.collection_share (collection_id, profile_id, role) values (:kit, :'vic', 'viewer');
insert into gear.care_task (household_id, item_id, title, interval_days) values (:pat_hh, :pack, 'TEST Seam-seal', 30) returning id as seal \gset
insert into gear.item_event (item_id, care_task_id, title, occurred_on) values (:pack, :seal, 'TEST Sealed', '2026-01-01');
select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from forge.item where id = :pack), 1::bigint, 'Vic, shared a kit of Pat''s, sees the pack in it');
select is((select count(*) from gear.care_task where item_id = :pack), 0::bigint, 'but not its care tasks');
select is((select count(*) from gear.item_event where item_id = :pack), 0::bigint, 'nor its events');
select is((select count(*) from gear.care_due where item_id = :pack), 0::bigint, 'nor anything due on it');
select tests.clear_authentication();
select ok(not has_table_privilege('anon', 'gear.care_task', 'select') and not has_table_privilege('anon', 'gear.care_due', 'select'),
  'anon reads neither tasks nor what is due');

select * from finish();
rollback;
