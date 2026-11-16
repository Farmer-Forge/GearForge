-- Items: primary type, trait values, vocabulary that values use, immutable
-- household_id, and the default household. Run as the connecting role, so
-- this tests the rules themselves; API-level attacks are in the access tests.
begin;
select plan(27);

select has_table('forge', 'item', 'forge.item exists');
select has_table('forge', 'item_type', 'forge.item_type exists');
select has_table('forge', 'item_trait', 'forge.item_trait exists');

select tests.create_user('i-ivy@example.test') as ivy \gset
select tests.authenticate_as(:'ivy'::uuid);
select forge.ensure_profile() as ivy_h \gset
select is(forge_private.get_default_household_id(), :ivy_h, 'the default household id is the caller''s default');
select tests.clear_authentication();
insert into forge.household (name) values ('Other') returning id as other_h \gset

insert into forge.type (key, name) values ('test_drill', 'TEST drill'), ('test_saw', 'TEST saw');
insert into forge.trait (key, label, data_type) values
  ('test_note', 'TEST note', 'text'), ('test_volts', 'TEST volts', 'number'),
  ('test_cordless', 'TEST cordless', 'boolean'), ('test_bought', 'TEST bought', 'date'),
  ('test_grade', 'TEST grade', 'option'), ('test_spare', 'TEST spare', 'number');
insert into forge.trait_option (trait_id, value)
  select id, v from forge.trait, unnest(array['good', 'worn']) v where key = 'test_grade';
insert into forge.item (household_id, name) values (:ivy_h, 'TEST drill one') returning id as drill \gset

-- Primary type.
insert into forge.item_type (item_id, type_id, is_primary) select :drill, id, true from forge.type where key = 'test_drill';
select throws_ok(format($$insert into forge.item_type (item_id, type_id, is_primary) select %s, id, true from forge.type where key = 'test_saw'$$, :drill),
  '23505', null, 'an item has at most one primary type');
select lives_ok(format($$insert into forge.item_type (item_id, type_id, is_primary) select %s, id, false from forge.type where key = 'test_saw'$$, :drill),
  'an item can have other, non-primary types');

-- Trait values.
select lives_ok(format($$insert into forge.item_trait (item_id, trait_id, value_num) select %s, id, 18 from forge.trait where key = 'test_volts'$$, :drill),
  'a number value is accepted for a number trait');
select throws_ok(format($$insert into forge.item_trait (item_id, trait_id, value_text) select %s, id, '18' from forge.trait where key = 'test_cordless'$$, :drill),
  '23514', null, 'a value of the wrong type is rejected');
select throws_ok(format($$insert into forge.item_trait (item_id, trait_id, value_text, value_date) select %s, id, 'x', current_date from forge.trait where key = 'test_bought'$$, :drill),
  '23514', null, 'two values are rejected');
select throws_ok(format($$insert into forge.item_trait (item_id, trait_id) select %s, id from forge.trait where key = 'test_note'$$, :drill),
  '23514', null, 'no value is rejected');
select throws_ok(format($$insert into forge.item_trait (item_id, trait_id, value_text) select %s, id, 'mint' from forge.trait where key = 'test_grade'$$, :drill),
  '23514', null, 'an option not in trait_option is rejected');
select lives_ok(format($$insert into forge.item_trait (item_id, trait_id, value_text) select %s, id, 'worn' from forge.trait where key = 'test_grade'$$, :drill),
  'a listed option is accepted');
select throws_ok(format($$update forge.item_trait set value_text = 'mint' where item_id = %s and trait_id = (select id from forge.trait where key = 'test_grade')$$, :drill),
  '23514', null, 'an update to an unlisted option is rejected');

-- The same rules on collection_trait.
insert into forge.collection_type (key, name) values ('test_box', 'TEST box');
insert into forge.collection (household_id, collection_type_id, name) select :ivy_h, id, 'TEST box' from forge.collection_type where key = 'test_box' returning id as box \gset
insert into forge.trait (key, label, data_type) values ('test_depth', 'TEST depth', 'number');
insert into forge.trait_option (trait_id, value) select id, 'fair' from forge.trait where key = 'test_grade';
select throws_ok(format($$insert into forge.collection_trait (collection_id, trait_id, value_text) select %s, id, 'yes' from forge.trait where key = 'test_cordless'$$, :box),
  '23514', null, 'a collection value of the wrong type is rejected');
select throws_ok(format($$insert into forge.collection_trait (collection_id, trait_id, value_text) select %s, id, 'mint' from forge.trait where key = 'test_grade'$$, :box),
  '23514', null, 'a collection option not in trait_option is rejected');
select lives_ok(format($$insert into forge.collection_trait (collection_id, trait_id, value_text) select %s, id, 'fair' from forge.trait where key = 'test_grade'$$, :box),
  'a listed option is accepted on a collection');
select lives_ok(format($$insert into forge.collection_trait (collection_id, trait_id, value_num) select %s, id, 3 from forge.trait where key = 'test_depth'$$, :box),
  'a number value is accepted on a collection');

-- Vocabulary in use.
select throws_ok($$delete from forge.trait_option where value = 'worn' and trait_id = (select id from forge.trait where key = 'test_grade')$$,
  '23503', null, 'a trait_option in use cannot be deleted');
select lives_ok($$delete from forge.trait_option where value = 'good' and trait_id = (select id from forge.trait where key = 'test_grade')$$,
  'an unused trait_option can be deleted');
select throws_ok($$update forge.trait set data_type = 'text' where key = 'test_volts'$$,
  '23514', null, 'data_type cannot change while values exist');
select lives_ok($$update forge.trait set data_type = 'text' where key = 'test_spare'$$,
  'data_type can change while no values exist');
select throws_ok($$delete from forge.type where key = 'test_drill'$$, '23503', null, 'a type in use cannot be deleted');
select throws_ok($$delete from forge.trait where key = 'test_volts'$$, '23503', null, 'a trait in use cannot be deleted');
select throws_ok($$delete from forge.trait_option where value = 'fair' and trait_id = (select id from forge.trait where key = 'test_grade')$$,
  '23503', null, 'a trait_option a collection uses cannot be deleted');
select throws_ok($$update forge.trait set data_type = 'text' where key = 'test_depth'$$,
  '23514', null, 'data_type cannot change while a collection holds values');

-- household_id can't change.
select throws_ok(format($$update forge.item set household_id = %s where id = %s$$, :other_h, :drill),
  '23514', null, 'item.household_id cannot change');

-- Deleting the item takes its links and values with it.
delete from forge.item where id = :drill;
select is((select count(*) from forge.item_trait where item_id = :drill) + (select count(*) from forge.item_type where item_id = :drill),
  0::bigint, 'deleting an item deletes its types and trait values');

select * from finish();
rollback;
