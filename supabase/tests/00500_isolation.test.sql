-- Isolation and the linking attack, as signed-in users through RLS.
-- Alice (household A) attacks Bob's household B. Plus anon, audit forgery,
-- and direct writes to collection_check.
begin;
select plan(37);

select tests.create_user('a-alice@example.test') as alice \gset
select tests.create_user('a-bob@example.test') as bob \gset
select tests.create_user('a-carl@example.test') as carl \gset
insert into forge.household (name) values ('A') returning id as hh_a \gset
insert into forge.household (name) values ('B') returning id as hh_b \gset
insert into forge.household_member (household_id, profile_id, role) values (:hh_a, :'alice', 'owner'), (:hh_b, :'bob', 'owner'), (:hh_a, :'carl', 'member');
insert into forge.profile_setting (profile_id, default_household_id) values (:'alice', :hh_a);
insert into forge.collection_type (key, name) values ('test_box', 'TEST box');
insert into forge.trait (key, label, data_type) values ('test_note', 'TEST note', 'text');
insert into forge.collection (household_id, collection_type_id, name) select :hh_a, id, 'TEST a box' from forge.collection_type where key = 'test_box' returning id as a_box \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh_b, id, 'TEST b box' from forge.collection_type where key = 'test_box' returning id as b_box \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh_b, id, 'TEST b box two' from forge.collection_type where key = 'test_box' returning id as b_box2 \gset
insert into forge.item (household_id, name) values (:hh_a, 'TEST a item') returning id as a_item \gset
insert into forge.item (household_id, name) values (:hh_b, 'TEST b item') returning id as b_item \gset
insert into forge.item_collection (item_id, collection_id) values (:a_item, :a_box), (:b_item, :b_box);
insert into forge.collection_member (parent_collection_id, child_collection_id) values (:b_box, :b_box2);
insert into forge.item_trait (item_id, trait_id, value_text) select :b_item, id, 'b secret' from forge.trait where key = 'test_note';
insert into forge.collection_trait (collection_id, trait_id, value_text) select :b_box, id, 'b secret' from forge.trait where key = 'test_note';
insert into forge.collection_check (collection_id, item_id) values (:b_box, :b_item);

select tests.authenticate_as(:'alice'::uuid);
-- Positive control: Alice sees her own household's rows.
select is((select count(*) from forge.item where household_id = :hh_a), 1::bigint, 'a member sees their household''s items');
select is((select count(*) from forge.collection where household_id = :hh_a), 1::bigint, 'a member sees their household''s collections');

-- She sees nothing of household B.
select is((select count(*) from forge.household where id = :hh_b), 0::bigint, 'another household is invisible');
select is((select count(*) from forge.household_member where household_id = :hh_b), 0::bigint, 'another household''s members are invisible');
select is((select count(*) from forge.item where household_id = :hh_b), 0::bigint, 'another household''s items are invisible');
select is((select count(*) from forge.collection where household_id = :hh_b), 0::bigint, 'another household''s collections are invisible');
select is((select count(*) from forge.item_trait where item_id = :b_item), 0::bigint, 'another household''s item traits are invisible');
select is((select count(*) from forge.collection_trait where collection_id = :b_box), 0::bigint, 'another household''s collection traits are invisible');
select is((select count(*) from forge.item_collection where collection_id = :b_box), 0::bigint, 'another household''s item links are invisible');
select is((select count(*) from forge.collection_member where parent_collection_id = :b_box), 0::bigint, 'another household''s collection links are invisible');
select is((select count(*) from forge.collection_check where collection_id = :b_box), 0::bigint, 'another household''s checks are invisible');

-- She can't change household B.
update forge.item set name = 'pwned' where id = :b_item;
update forge.collection set name = 'pwned' where id = :b_box;
update forge.household set name = 'pwned' where id = :hh_b;
delete from forge.item_collection where collection_id = :b_box;
delete from forge.collection_member where parent_collection_id = :b_box;
delete from forge.item where id = :b_item;
select throws_ok(format($$insert into forge.item (household_id, name) values (%s, 'TEST planted')$$, :hh_b), '42501', null, 'items cannot be added to another household');
select throws_ok(format($$insert into forge.collection (household_id, collection_type_id, name) select %s, id, 'TEST planted' from forge.collection_type where key = 'test_box'$$, :hh_b),
  '42501', null, 'collections cannot be added to another household');
select throws_ok(format($$insert into forge.item_trait (item_id, trait_id, value_text) select %s, id, 'x' from forge.trait where key = 'test_note'$$, :b_item),
  '42501', null, 'traits cannot be added to another household''s item');
select throws_ok(format($$insert into forge.household_member (household_id, profile_id, role) values (%s, %L, 'owner')$$, :hh_b, :'alice'),
  '42501', null, 'nobody can add themselves to another household');

-- The linking attack: guessed ids from household B, linked into A.
select throws_ok(format($$insert into forge.item_collection (item_id, collection_id) values (%s, %s)$$, :b_item, :a_box),
  '23514', null, 'linking another household''s item into your collection is rejected');
select throws_ok(format($$insert into forge.collection_member (parent_collection_id, child_collection_id) values (%s, %s)$$, :a_box, :b_box),
  '23514', null, 'listing another household''s collection in yours is rejected');
select throws_ok(format($$update forge.collection set parent_collection_id = %s where id = %s$$, :b_box, :a_box),
  '23514', null, 'putting your collection inside another household''s is rejected');
select throws_ok(format($$insert into forge.item_collection (item_id, collection_id) values (%s, %s)$$, :a_item, :b_box),
  '23514', null, 'linking into another household''s collection is rejected');

-- Audit forgery: client-supplied audit values are overwritten.
insert into forge.item (household_id, name, created_by, updated_by) values (:hh_a, 'TEST forged', :'bob', :'bob') returning id as forged \gset
select throws_ok(format($$update forge.item set updated_by = %L where id = %s$$, :'bob', :forged), '42501', null, 'updated_by cannot be set by a client');
update forge.item set name = 'TEST forged again' where id = :forged;
insert into forge.collection (household_id, collection_type_id, name, created_by) select :hh_a, id, 'TEST forged box', :'bob' from forge.collection_type where key = 'test_box' returning id as forged_box \gset
insert into forge.item_collection (item_id, collection_id, added_by) values (:forged, :forged_box, :'bob');

-- Direct writes to collection_check fail.
select throws_ok(format($$insert into forge.collection_check (collection_id, item_id) values (%s, %s)$$, :a_box, :a_item), '42501', null, 'members cannot insert collection_check rows directly');
select throws_ok(format($$update forge.collection_check set checked_by = auth.uid() where collection_id = %s$$, :a_box), '42501', null, 'members cannot update collection_check rows directly');
select throws_ok(format($$delete from forge.collection_check where collection_id = %s$$, :a_box), '42501', null, 'members cannot delete collection_check rows directly');

select tests.clear_authentication();
select is((select name from forge.item where id = :b_item), 'TEST b item', 'another household''s item was not changed or deleted');
select is((select name from forge.collection where id = :b_box) || '/' || (select name from forge.household where id = :hh_b), 'TEST b box/B',
  'another household''s collection and name were not changed');
select is((select count(*) from forge.item_collection where collection_id = :b_box) + (select count(*) from forge.collection_member where parent_collection_id = :b_box),
  2::bigint, 'another household''s links were not deleted');
select is((select created_by from forge.item where id = :forged), :'alice'::uuid, 'a forged created_by is overwritten with the caller');
select is((select updated_by from forge.item where id = :forged), :'alice'::uuid, 'a forged updated_by is overwritten with the caller');
select is((select added_by from forge.item_collection where item_id = :forged), :'alice'::uuid, 'a forged added_by is overwritten with the caller');

-- Times can't be supplied by a client either.
select tests.authenticate_as(:'alice'::uuid);
select throws_ok(format($$insert into forge.item (household_id, name, created_at) values (%s, 'TEST old', '2000-01-01')$$, :hh_a),
  '42501', null, 'item.created_at cannot be supplied by a client');
select throws_ok(format($$insert into forge.item_collection (item_id, collection_id, added_at) values (%s, %s, '2000-01-01')$$, :forged, :a_box),
  '42501', null, 'item_collection.added_at cannot be supplied by a client');

-- household_id defaults to the caller's default household.
insert into forge.item (name) values ('TEST defaulted') returning household_id as defaulted_h \gset
select is(:defaulted_h, :hh_a, 'an item without household_id goes to the caller''s default household');
select tests.authenticate_as(:'bob'::uuid);
select throws_ok($$insert into forge.item (name) values ('TEST nowhere')$$, '42501', null, 'with no default household, an API insert without household_id is refused');
select tests.clear_authentication();
select throws_ok($$insert into forge.item (name) values ('TEST nowhere')$$, '23502', null, 'and the null default fails the not-null constraint');

-- Another member's update stamps updated_by and keeps created_by.
select tests.authenticate_as(:'carl'::uuid);
update forge.item set name = 'TEST edited by carl' where id = :forged;
select tests.clear_authentication();
select is((select created_by::text || ',' || updated_by::text from forge.item where id = :forged), :'alice' || ',' || :'carl',
  'an update by another member sets updated_by to them and keeps created_by');

-- anon gets nothing.
select tests.authenticate_as_anon();
select throws_ok($$select count(*) from forge.item$$, '42501', null, 'anon cannot read items');
select throws_ok($$select count(*) from forge.collection_type$$, '42501', null, 'anon cannot read vocabulary');
select tests.clear_authentication();

select * from finish();
rollback;
