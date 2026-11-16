-- Sharing: an outsider reads a shared collection and everything under it
-- (both edge types), but nothing above it, and an editor can't change structure.
-- Fixture (household H, owner Hana): bin holds kit (parent_collection_id);
-- job lists kit (collection_member); kit holds pouch (parent); drill is in
-- pouch, saw is in kit, file is in bin. Vic views the job; Ed edits the job;
-- Kai views only the kit.
begin;
select plan(20);

select tests.create_user('s-hana@example.test') as hana \gset
select tests.create_user('s-vic@example.test') as vic \gset
select tests.create_user('s-ed@example.test') as ed \gset
select tests.create_user('s-kai@example.test') as kai \gset
insert into forge.household (name) values ('H') returning id as hh \gset
insert into forge.household_member (household_id, profile_id, role) values (:hh, :'hana', 'owner');
insert into forge.collection_type (key, name) values ('test_box', 'TEST box');
create temporary table ct as select id from forge.collection_type where key = 'test_box';
grant select on ct to authenticated;
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST bin' from ct returning id as bin \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :hh, id, :bin, 'TEST kit' from ct returning id as kit \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :hh, id, :kit, 'TEST pouch' from ct returning id as pouch \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST job' from ct returning id as job \gset
insert into forge.collection_member (parent_collection_id, child_collection_id) values (:job, :kit);
insert into forge.item (household_id, name) values (:hh, 'TEST drill') returning id as drill \gset
insert into forge.item (household_id, name) values (:hh, 'TEST saw') returning id as saw \gset
insert into forge.item (household_id, name) values (:hh, 'TEST file') returning id as file \gset
insert into forge.item_collection (item_id, collection_id) values (:drill, :pouch), (:saw, :kit), (:file, :bin);
insert into forge.collection_share (collection_id, profile_id, role) values
  (:job, :'vic', 'viewer'), (:job, :'ed', 'editor'), (:kit, :'kai', 'viewer');

select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from forge.collection where id in (:job, :kit, :pouch)), 3::bigint,
  'a viewer reads the shared collection and what is under it by both edge types');
select is((select array_agg(name order by name collate "C") from forge.item), array['TEST drill', 'TEST saw'],
  'a viewer reads the items under the shared collection, and only those');
select is((select count(*) from forge.collection where id = :bin), 0::bigint, 'sharing a collection does not share the bin its kit sits in');
select is((select count(*) from forge.item_collection where collection_id in (:kit, :pouch)), 2::bigint, 'a viewer reads the item links under the share');
select is((select count(*) from forge.household where id = :hh), 0::bigint, 'a viewer cannot read the household');
select is((select count(*) from forge.collection_share), 1::bigint, 'a viewer reads only their own share row');

select tests.authenticate_as(:'kai'::uuid);
select is((select count(*) from forge.collection where id = :kit), 1::bigint, 'a share on a child is readable');
select is((select count(*) from forge.collection where id in (:job, :bin)), 0::bigint, 'a share on a child does not expose its parents');

-- An editor can't change structure.
select tests.authenticate_as(:'ed'::uuid);
select throws_ok(format($$insert into forge.item_collection (item_id, collection_id) values (%s, %s)$$, :file, :kit), '42501', null, 'an editor cannot link items');
select throws_ok(format($$insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select %s, id, %s, 'TEST new' from ct$$, :hh, :kit),
  '42501', null, 'an editor cannot add collections');
select throws_ok(format($$insert into forge.item (household_id, name) values (%s, 'TEST new')$$, :hh), '42501', null, 'an editor cannot add items');
select throws_ok(format($$insert into forge.collection_share (collection_id, profile_id, role) values (%s, %L, 'editor')$$, :kit, :'kai'), '42501', null, 'an editor cannot share');
select throws_ok(format($$insert into forge.collection_check (collection_id, item_id) values (%s, %s)$$, :job, :saw), '42501', null, 'an editor cannot write collection_check directly');
update forge.collection set name = 'TEST renamed' where id = :kit;
update forge.item set name = 'TEST renamed' where id = :saw;
delete from forge.collection_member where parent_collection_id = :job;
delete from forge.item_collection where collection_id = :pouch;
select tests.clear_authentication();
select is((select name from forge.collection where id = :kit) || '/' || (select name from forge.item where id = :saw), 'TEST kit/TEST saw',
  'an editor cannot rename collections or items');
select is((select count(*) from forge.collection_member where parent_collection_id = :job) + (select count(*) from forge.item_collection where collection_id = :pouch),
  2::bigint, 'an editor cannot remove links');

-- A viewer can't upgrade their own share to editor.
select tests.authenticate_as(:'vic'::uuid);
update forge.collection_share set role = 'editor' where profile_id = auth.uid();
select tests.authenticate_as(:'hana'::uuid);
select is((select role from forge.collection_share where collection_id = :job and profile_id = :'vic'::uuid), 'viewer',
  'a viewer cannot upgrade their own share to editor');

-- A shared user may remove their own share, and only that.
select tests.authenticate_as(:'vic'::uuid);
delete from forge.collection_share where collection_id = :job;
select tests.authenticate_as(:'hana'::uuid);
select is((select count(*) from forge.collection_share where collection_id = :job), 1::bigint, 'a shared user removes only their own share');
select is((select count(*) from forge.collection_share where profile_id = :'vic'::uuid), 0::bigint, 'and theirs is gone');
select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from forge.collection), 0::bigint, 'without the share, nothing is readable');
select tests.authenticate_as(:'hana'::uuid);
select is((select count(*) from forge.collection_share), 2::bigint, 'household owners read every share on their collections');
select tests.clear_authentication();

select * from finish();
rollback;
