-- Collections: same household, cycles, immutable household_id, deletion,
-- and account deletion with data. Run as the connecting role, so this tests
-- the rules themselves; API-level attacks are in the access tests.
begin;
select plan(28);

select has_table('forge', 'collection', 'forge.collection exists');
select has_table('forge', 'item_collection', 'forge.item_collection exists');
select has_table('forge', 'collection_member', 'forge.collection_member exists');
select has_table('forge', 'collection_share', 'forge.collection_share exists');
select has_table('forge', 'collection_check', 'forge.collection_check exists');
select has_table('forge', 'collection_trait', 'forge.collection_trait exists');

insert into forge.collection_type (key, name) values ('test_bin', 'TEST bin');
insert into forge.household (name) values ('Mine') returning id as mine \gset
insert into forge.household (name) values ('Theirs') returning id as theirs \gset
create temporary table ct as select id from forge.collection_type where key = 'test_bin';

insert into forge.collection (household_id, collection_type_id, name) select :mine, id, 'TEST shelf' from ct returning id as shelf \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :mine, id, :shelf, 'TEST bin' from ct returning id as bin \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :mine, id, :bin, 'TEST kit' from ct returning id as kit \gset
insert into forge.collection (household_id, collection_type_id, name) select :mine, id, 'TEST job' from ct returning id as job \gset
insert into forge.collection (household_id, collection_type_id, name) select :theirs, id, 'TEST their bin' from ct returning id as their_bin \gset
insert into forge.item (household_id, name) values (:mine, 'TEST hammer') returning id as hammer \gset
insert into forge.item (household_id, name) values (:theirs, 'TEST their saw') returning id as their_saw \gset

-- Same household.
select throws_ok(format($$insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select %s, id, %s, 'TEST x' from ct$$, :mine, :their_bin),
  '23514', null, 'a parent from another household is rejected');
select throws_ok(format($$update forge.collection set parent_collection_id = %s where id = %s$$, :their_bin, :kit),
  '23514', null, 'moving under another household''s collection is rejected');
select throws_ok(format($$insert into forge.collection_member (parent_collection_id, child_collection_id) values (%s, %s)$$, :job, :their_bin),
  '23514', null, 'listing another household''s collection is rejected');
select throws_ok(format($$insert into forge.item_collection (item_id, collection_id) values (%s, %s)$$, :their_saw, :kit),
  '23514', null, 'linking another household''s item is rejected');
select throws_ok(format($$update forge.collection set household_id = %s where id = %s$$, :theirs, :job),
  '23514', null, 'collection.household_id cannot change');

-- Cycles: parent only, member only, and a mix of both. Self-links too.
select throws_ok(format($$update forge.collection set parent_collection_id = %s where id = %s$$, :kit, :shelf),
  '23514', null, 'a cycle through parent_collection_id alone is rejected');
insert into forge.collection_member (parent_collection_id, child_collection_id) values (:job, :kit);
select throws_ok(format($$insert into forge.collection_member (parent_collection_id, child_collection_id) values (%s, %s)$$, :kit, :job),
  '23514', null, 'a cycle through collection_member alone is rejected');
select throws_ok(format($$update forge.collection set parent_collection_id = %s where id = %s$$, :kit, :job),
  '23514', null, 'a cycle mixing both edge types is rejected (job lists kit, kit holds job)');
select throws_ok(format($$insert into forge.collection_member (parent_collection_id, child_collection_id) values (%s, %s)$$, :kit, :shelf),
  '23514', null, 'a cycle mixing both edge types is rejected (shelf holds bin holds kit, kit lists shelf)');
select throws_ok(format($$update forge.collection set parent_collection_id = id where id = %s$$, :kit),
  '23514', null, 'a collection cannot be its own parent');
select throws_ok(format($$insert into forge.collection_member (parent_collection_id, child_collection_id) values (%s, %s)$$, :kit, :kit),
  '23514', null, 'a collection cannot list itself');

-- Deleting a collection: children move up, links go, items survive.
insert into forge.item_collection (item_id, collection_id) values (:hammer, :bin);
delete from forge.collection where id = :bin;
select is((select parent_collection_id from forge.collection where id = :kit), :shelf, 'deleting a collection moves its children up to its parent');
select is((select count(*) from forge.item where id = :hammer), 1::bigint, 'items survive their collection');
select is((select count(*) from forge.item_collection where item_id = :hammer), 0::bigint, 'the item''s link to the deleted collection is gone');

-- A parent and child deleted in one statement.
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :mine, id, :kit, 'TEST pouch' from ct returning id as pouch \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :mine, id, :pouch, 'TEST tin' from ct returning id as tin \gset
select lives_ok(format($$delete from forge.collection where id in (%s, %s)$$, :kit, :pouch), 'a parent and child deleted in one statement works');
select is((select parent_collection_id from forge.collection where id = :tin), :shelf, 'the grandchild moves up past both deleted collections');
select is((select count(*) from forge.collection_member where child_collection_id = :kit), 0::bigint, 'collection_member rows of a deleted collection cascade away');

-- Account deletion with created data, and a household deleted with nested collections.
select tests.create_user('c-sam@example.test') as sam \gset
select tests.create_user('c-pat@example.test') as pat \gset
insert into forge.household_member (household_id, profile_id, role) values (:mine, :'sam', 'owner'), (:mine, :'pat', 'member');
insert into forge.household (name) values ('Sam solo') returning id as sam_solo \gset
insert into forge.household_member (household_id, profile_id, role) values (:sam_solo, :'sam', 'owner');
insert into forge.collection (household_id, collection_type_id, name, created_by) select :sam_solo, id, 'TEST top', :'sam' from ct returning id as top \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :sam_solo, id, :top, 'TEST middle' from ct returning id as middle \gset
insert into forge.collection (household_id, collection_type_id, parent_collection_id, name) select :sam_solo, id, :middle, 'TEST bottom' from ct returning id as bottom \gset
insert into forge.item (household_id, name, created_by) values (:sam_solo, 'TEST solo item', :'sam') returning id as solo_item \gset
insert into forge.item_collection (item_id, collection_id) values (:solo_item, :bottom);
update forge.item set created_by = :'sam', updated_by = :'sam' where id = :hammer;
select lives_ok(format($$delete from auth.users where id = %L$$, :'sam'), 'deleting a user who has created data works');
select is((select coalesce(created_by, updated_by) from forge.item where id = :hammer), null, 'their audit columns go null');
select is((select count(*) from forge.household where id = :sam_solo), 0::bigint, 'their solo household is deleted');
select is((select count(*) from forge.collection where household_id = :sam_solo) + (select count(*) from forge.item where id = :solo_item),
  0::bigint, 'with its nested collections and its items');
select is((select role from forge.household_member where household_id = :mine and profile_id = :'pat'::uuid), 'owner',
  'their shared household promotes the next member');

select * from finish();
rollback;
