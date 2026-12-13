-- v1.6 (spec 2026-12-12, sections 4 and 7): the logbook. Pat logs events on
-- a tent, an archived rain shell and an item with no type; Sam is in another
-- household; Vic is shared a kit of Pat's.
begin;
select plan(24);

select tests.create_user('lb-pat@example.test') as pat \gset
select tests.create_user('lb-sam@example.test') as sam \gset
select tests.create_user('lb-vic@example.test') as vic \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'vic'::uuid);

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Zip Tent', 'tent') as tent \gset
select gear.save_item('TEST Old shell', 'rain_gear') as shell \gset
update forge.item set is_active = false where id = :shell;
select default_household_id as pat_hh from forge.profile_setting where profile_id = :'pat'::uuid \gset
select tests.clear_authentication();
insert into forge.item (household_id, name) values (:pat_hh, 'TEST Bare') returning id as bare \gset
insert into forge.item (household_id, name) values (:pat_hh, 'TEST Shared pack') returning id as pack \gset
select name as rain_gear_name from forge.type where key = 'rain_gear' \gset

select tests.authenticate_as(:'pat'::uuid);
insert into gear.item_event (item_id, kind, occurred_on, title, notes, cost, performed_by)
  values (:tent, 'repair', '2026-03-01', 'TEST Fixed the zipper', 'Sewed the slider', 12.50, 'TEST Pat') returning id as e1 \gset
insert into gear.item_event (item_id, kind, occurred_on, title, notes)
  values (:tent, 'inspection', '2026-04-01', 'TEST Pitched in the yard', '100% dry, 50_50 chance of rain') returning id as e2 \gset
insert into gear.item_event (item_id, kind, occurred_on, title, notes)
  values (:shell, 'maintenance', '2025-06-01', 'TEST Re-proofed', 'C:\gear\notes *wet*') returning id as e3 \gset
insert into gear.item_event (item_id, kind, title) values (:bare, 'note', 'TEST Plain note') returning id as e4 \gset
insert into gear.item_event (item_id, title) values (:pack, 'TEST Pack sealed') returning id as e5 \gset

-- 1 to 8: Pat's own logbook.
select is((select array_agg(id order by id) from gear.logbook), array[:e1, :e2, :e3, :e4, :e5],
  'Pat''s logbook holds every event on the household''s gear, archived gear''s included');
select is((select array_agg(id order by id) from gear.logbook_entries()), array[:e1, :e2, :e3, :e4, :e5],
  'and so does gear.logbook_entries with no query');
select is((select count(*) from gear.logbook_entries(null)) + (select count(*) from gear.logbook_entries('')) + (select count(*) from gear.logbook_entries('   ')),
  15::bigint, 'a null, empty or blank query returns everything');
select is((select (item_id, item_name, item_is_active, type_name)::text from gear.logbook where id = :e3),
  format('(%s,"TEST Old shell",f,"%s")', :shell, :'rain_gear_name'), 'an entry carries its item''s name, archived flag and primary type name');
select is((select type_name from gear.logbook where id = :e4), null, 'an item with no type has no type name');
select is((select (kind, occurred_on, title, notes, cost, performed_by)::text from gear.logbook where id = :e1),
  '(repair,2026-03-01,"TEST Fixed the zipper","Sewed the slider",12.50,"TEST Pat")', 'and the event''s own fields');
select is((select (care_task_id is null and created_at is not null) from gear.logbook where id = :e1), true, 'its care task and when it was logged');
select is((select search_text from gear.logbook where id = :e2), e'test zip tent\ntest pitched in the yard\n100% dry, 50_50 chance of rain',
  'its search text is the lower-case gear name, title and notes, one per line');

-- 9 to 17: the search.
select is((select array_agg(id order by id) from gear.logbook_entries('zIP tENT')), array[:e1, :e2], 'a search matches the gear name, whatever the case');
select is((select array_agg(id order by id) from gear.logbook_entries('FIXED THE')) || (select array_agg(id order by id) from gear.logbook_entries('plain NOTE')),
  array[:e1, :e4], 'and the title, on an entry without notes too');
select is((select array_agg(id order by id) from gear.logbook_entries('  sewed  ')), array[:e1], 'and the notes, trimmed');
select is((select array_agg(id order by id) from gear.logbook_entries('%')), array[:e2], 'a % matches only a %');
select is((select array_agg(id order by id) from gear.logbook_entries('_')), array[:e2], 'a _ matches only a _');
select is((select array_agg(id order by id) from gear.logbook_entries('\')), array[:e3], 'a \ matches only a \');
select is((select array_agg(id order by id) from gear.logbook_entries('*')), array[:e3], 'a * matches only a *');
select is((select count(*) from gear.logbook_entries('tent test fixed')), 0::bigint, 'a search never runs from one field into the next');
select is((select count(*) from gear.logbook_entries('nothing like this')), 0::bigint, 'a search that matches nothing returns nothing');
select tests.clear_authentication();

-- 18 to 19: another household.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam tent', 'tent') as sam_tent \gset
insert into gear.item_event (item_id, title, notes) values (:sam_tent, 'TEST Sam repair', 'zipper') returning id as e6 \gset
select is((select array_agg(id order by id) from gear.logbook), array[:e6], 'Sam''s logbook holds only Sam''s household''s events');
select is((select array_agg(id order by id) from gear.logbook_entries('zip')), array[:e6], 'and Sam''s search finds none of Pat''s');
select tests.clear_authentication();

-- 20 to 21: a collection share shows Vic Pat's pack, but none of its events.
insert into forge.collection (household_id, collection_type_id, name)
  select :pat_hh, id, 'TEST Shared kit' from forge.collection_type where key = 'kit' returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:pack, :kit);
insert into forge.collection_share (collection_id, profile_id, role) values (:kit, :'vic', 'viewer');
select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from forge.item where id = :pack), 1::bigint, 'Vic, shared a kit of Pat''s, sees the pack in it');
select is((select count(*) from gear.logbook) + (select count(*) from gear.logbook_entries('pack')), 0::bigint,
  'but no entry in the logbook, through the view or the function');
select tests.clear_authentication();

-- 22 to 24: who may read it, and how it runs.
select ok(not has_table_privilege('anon', 'gear.logbook', 'select') and not has_function_privilege('anon', 'gear.logbook_entries(text)', 'execute'),
  'anon can neither read the logbook nor execute its function');
select ok(has_table_privilege('authenticated', 'gear.logbook', 'select') and has_function_privilege('authenticated', 'gear.logbook_entries(text)', 'execute'),
  'a signed-in person can do both');
select is((select ('security_invoker=true' = any (c.reloptions)) and not p.prosecdef and p.provolatile = 's'
           from pg_class c, pg_proc p where c.oid = 'gear.logbook'::regclass and p.oid = 'gear.logbook_entries(text)'::regprocedure),
  true, 'the view and the function both run as the caller, and the function is stable');

select * from finish();
rollback;
