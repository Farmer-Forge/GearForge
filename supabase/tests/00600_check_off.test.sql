-- Contents and check-off.
-- Fixture (household H, owner Olga): bin holds kit holds pouch (parent edges);
-- kit also holds spare, which is inactive. job1 and job2 both list kit
-- (collection_member). tape is directly in job1; saw is in kit AND in pouch
-- (two routes); drill is in pouch; glue is in spare; old (inactive) is in kit;
-- file is in bin, which no job reaches. Vic views job1, Ed edits job1, Una
-- has no access.
begin;
select plan(27);

select tests.create_user('k-olga@example.test') as olga \gset
select tests.create_user('k-vic@example.test') as vic \gset
select tests.create_user('k-ed@example.test') as ed \gset
select tests.create_user('k-una@example.test') as una \gset
insert into forge.household (name) values ('H') returning id as hh \gset
insert into forge.household_member (household_id, profile_id, role) values (:hh, :'olga', 'owner');
insert into forge.collection_type (key, name) values ('test_box', 'TEST box');
create temporary table ct as select id from forge.collection_type where key = 'test_box';
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST bin' from ct returning id as bin \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :hh, id, :bin, 'TEST kit' from ct returning id as kit \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :hh, id, :kit, 'TEST pouch' from ct returning id as pouch \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name, is_active) select :hh, id, :kit, 'TEST spare', false from ct returning id as spare \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST job1' from ct returning id as job1 \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST job2' from ct returning id as job2 \gset
insert into forge.collection_member (parent_collection_id, child_collection_id) values (:job1, :kit), (:job2, :kit);
insert into forge.item (household_id, name) values (:hh, 'TEST tape') returning id as tape \gset
insert into forge.item (household_id, name) values (:hh, 'TEST saw') returning id as saw \gset
insert into forge.item (household_id, name) values (:hh, 'TEST drill') returning id as drill \gset
insert into forge.item (household_id, name) values (:hh, 'TEST glue') returning id as glue \gset
insert into forge.item (household_id, name, is_active) values (:hh, 'TEST old', false) returning id as old \gset
insert into forge.item (household_id, name) values (:hh, 'TEST file') returning id as file \gset
insert into forge.item_collection (item_id, collection_id) values
  (:tape, :job1), (:saw, :kit), (:saw, :pouch), (:drill, :pouch), (:glue, :spare), (:old, :kit), (:file, :bin);
insert into forge.collection_share (collection_id, profile_id, role) values (:job1, :'vic', 'viewer'), (:job1, :'ed', 'editor');
-- A tie: job3 lists kit_a and kit_b (both at depth 1), and level is in both.
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST job3' from ct returning id as job3 \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST kit a' from ct returning id as kit_a \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST kit b' from ct returning id as kit_b \gset
insert into forge.collection_member (parent_collection_id, child_collection_id) values (:job3, :kit_b), (:job3, :kit_a);
insert into forge.item (household_id, name) values (:hh, 'TEST level') returning id as level \gset
insert into forge.item_collection (item_id, collection_id) values (:level, :kit_b), (:level, :kit_a);

select has_function('forge', 'collection_contents', array['integer'], 'forge.collection_contents(int) exists');

-- Contents: the exact flat list, via and path.
select tests.authenticate_as(:'olga'::uuid);
select results_eq(
  format($$select item_name, via_collection_id, path from forge.collection_contents(%s) order by item_name collate "C"$$, :job1),
  format($$values ('TEST drill'::text, %s, 'TEST pouch › TEST kit › TEST bin'::text), ('TEST saw', %s, 'TEST kit › TEST bin'), ('TEST tape', %s, '')$$, :pouch, :kit, :job1),
  'contents: the exact flat list with via and path; inactive items and collections left out');
select is((select count(*) from forge.collection_contents(:job1) where item_id = :saw), 1::bigint, 'an item reachable by two routes appears once');
select is((select count(*) from forge.collection_contents(:job1) where checked_at is not null or checked_by is not null), 0::bigint, 'nothing is checked yet');
select results_eq(
  format($$select item_name, path from forge.collection_contents(%s) order by item_name collate "C"$$, :kit),
  $$values ('TEST drill'::text, 'TEST pouch'::text), ('TEST saw', '')$$,
  'the path stops before the root');
select is((select via_collection_id from forge.collection_contents(:job3) where item_id = :level), least(:kit_a, :kit_b),
  'two routes of equal length: the lowest collection id wins');

-- Check-off is per root.
select lives_ok(format($$select forge.set_item_checked(%s, %s, true)$$, :job1, :saw), 'a member ticks an item');
select is((select checked_by from forge.collection_contents(:job1) where item_id = :saw), :'olga'::uuid, 'the tick shows in the contents, by the caller');
select is((select checked_at from forge.collection_contents(:job2) where item_id = :saw), null, 'ticking an item on one root does not mark it on another root using the same kit');
select is(forge.set_collection_checked(:job1, :kit, true), 1, 'ticking the kit changes the one item not already ticked');
select is((select array_agg(item_name order by item_name collate "C") from forge.collection_contents(:job1) where checked_at is not null),
  array['TEST drill', 'TEST saw'], 'ticking a kit checks its items, and only its items');
select lives_ok(format($$select forge.set_item_checked(%s, %s, false)$$, :job1, :drill), 'a member unticks an item');
select is((select array_agg(item_name order by item_name collate "C") from forge.collection_contents(:job1) where checked_at is not null),
  array['TEST saw'], 'unticking one item leaves the others checked');
select tests.clear_authentication();
update forge.collection_check set checked_at = now() - interval '1 day' where collection_id = :job1 and item_id = :saw;
select tests.authenticate_as(:'olga'::uuid);
select forge.set_item_checked(:job1, :saw, true);
select ok((select checked_at < now() - interval '1 hour' from forge.collection_contents(:job1) where item_id = :saw), 'ticking a ticked item keeps the original time');
select is(forge.set_collection_checked(:job1, :kit, false), 1, 'unticking the kit returns how many changed');
select throws_ok(format($$select forge.set_item_checked(%s, %s, true)$$, :job1, :file), '22023', null, 'an item not under the root cannot be ticked');
select throws_ok(format($$select forge.set_collection_checked(%s, %s, true)$$, :job1, :bin), '22023', null, 'a collection not under the root cannot be ticked');

-- Roles.
select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from forge.collection_contents(:job1)), 3::bigint, 'a viewer reads the contents');
select is((select path from forge.collection_contents(:job1) where item_id = :saw), 'TEST kit › TEST bin', 'including physical ancestors they cannot read');
select throws_ok(format($$select forge.set_item_checked(%s, %s, true)$$, :job1, :saw), '42501', null, 'a viewer cannot tick an item');
select throws_ok(format($$select forge.set_collection_checked(%s, %s, true)$$, :job1, :kit), '42501', null, 'a viewer cannot tick a kit');
select tests.authenticate_as(:'ed'::uuid);
select lives_ok(format($$select forge.set_item_checked(%s, %s, true)$$, :job1, :tape), 'an editor can tick an item');
select is((select checked_by from forge.collection_contents(:job1) where item_id = :tape), :'ed'::uuid, 'checked_by is the editor, set by the database');
select throws_ok(format($$insert into forge.collection_check (collection_id, item_id, checked_by) values (%s, %s, %L)$$, :job1, :saw, :'olga'),
  '42501', null, 'nobody writes collection_check directly, so checked_by cannot be forged');

-- No access: no rows, and no ticks.
select tests.authenticate_as(:'una'::uuid);
select is((select count(*) from forge.collection_contents(:job1)), 0::bigint, 'no access returns no rows');
select throws_ok(format($$select forge.set_item_checked(%s, %s, true)$$, :job1, :tape), '42501', null, 'no access cannot tick');
select tests.authenticate_as_anon();
select throws_ok(format($$select * from forge.collection_contents(%s)$$, :job1), '42501', null, 'anon cannot call collection_contents');
select tests.clear_authentication();

select * from finish();
rollback;
