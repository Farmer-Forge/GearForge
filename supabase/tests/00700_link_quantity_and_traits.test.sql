-- v0.2.0: quantity and trait values on item-in-collection links.
-- Fixture (household H, owner Hana): root R lists kit K (collection_member);
-- drill is in K; saw is in K and directly in R (so R's own link is the
-- shortest route). Household O (owner Omar) is the outsider. Vic views R,
-- Ed edits R.
begin;
select plan(37);

select tests.create_user('q-hana@example.test') as hana \gset
select tests.create_user('q-omar@example.test') as omar \gset
select tests.create_user('q-vic@example.test') as vic \gset
select tests.create_user('q-ed@example.test') as ed \gset
insert into forge.household (name) values ('H') returning id as hh \gset
insert into forge.household (name) values ('O') returning id as ho \gset
insert into forge.household_member (household_id, profile_id, role) values (:hh, :'hana', 'owner'), (:ho, :'omar', 'owner');
insert into forge.collection_type (key, name) values ('test_box', 'TEST box');
create temporary table ct as select id from forge.collection_type where key = 'test_box';
grant select on ct to authenticated;
insert into forge.trait (key, label, data_type) values
  ('test_flag', 'TEST flag', 'boolean'),
  ('test_size', 'TEST size', 'option'),
  ('test_link_only', 'TEST link only', 'number');
insert into forge.trait_option (trait_id, value) select id, v from forge.trait, unnest(array['small', 'large', 'unused']) v where key = 'test_size';
create temporary table tr as select key, id from forge.trait where key like 'test\_%';
grant select on tr to authenticated;
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST root' from ct returning id as r \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST kit' from ct returning id as k \gset
insert into forge.collection (household_id, collection_type_id, name) select :ho, id, 'TEST other' from ct returning id as other \gset
insert into forge.collection_member (parent_collection_id, child_collection_id) values (:r, :k);
insert into forge.item (household_id, name) values (:hh, 'TEST drill') returning id as drill \gset
insert into forge.item (household_id, name) values (:hh, 'TEST saw') returning id as saw \gset
insert into forge.item (household_id, name) values (:ho, 'TEST hammer') returning id as hammer \gset
insert into forge.collection_share (collection_id, profile_id, role) values (:r, :'vic', 'viewer'), (:r, :'ed', 'editor');

-- Quantity, as the household's owner through the API.
select tests.authenticate_as(:'hana'::uuid);
insert into forge.item_collection (item_id, collection_id) values (:drill, :k), (:saw, :k);
insert into forge.item_collection (item_id, collection_id, quantity) values (:saw, :r, 3);
select col_default_is('forge', 'item_collection', 'quantity', '1', 'quantity defaults to 1, so existing links get 1');
select col_not_null('forge', 'item_collection', 'quantity', 'quantity is never null');
select is((select quantity from forge.item_collection where item_id = :drill and collection_id = :k), 1, 'a link gets quantity 1 by default');
select throws_ok(format($$insert into forge.item_collection (item_id, collection_id, quantity) values (%s, %s, 0)$$, :drill, :r), '23514', null, 'quantity 0 is rejected');
select throws_ok(format($$update forge.item_collection set quantity = -2 where item_id = %s and collection_id = %s$$, :drill, :k), '23514', null, 'a negative quantity is rejected');
update forge.item_collection set quantity = 2 where item_id = :drill and collection_id = :k;
select is((select quantity from forge.item_collection where item_id = :drill and collection_id = :k), 2, 'a member changes a quantity');

-- Trait values on links.
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, created_by)
  select :drill, :k, id, true, :'omar'::uuid from tr where key = 'test_flag';
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool)
  select :saw, :k, id, true from tr where key = 'test_flag';
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool)
  select :saw, :r, id, false from tr where key = 'test_flag';
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_text)
  select :drill, :k, id, 'large' from tr where key = 'test_size';
select is((select created_by from forge.item_collection_trait v join tr on tr.id = v.trait_id where v.item_id = :drill and tr.key = 'test_flag'),
  :'hana'::uuid, 'a client-supplied created_by is overwritten with the caller');
select throws_ok(format($$insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_text) select %s, %s, id, 'yes' from tr where key = 'test_flag'$$, :saw, :r),
  '23514', null, 'a value of the wrong type is rejected');
select throws_ok(format($$update forge.item_collection_trait set value_text = 'x' where item_id = %s and collection_id = %s and trait_id = (select id from tr where key = 'test_flag')$$, :drill, :k),
  '23514', null, 'two values on one row are rejected');
select throws_ok(format($$insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_text) select %s, %s, id, 'huge' from tr where key = 'test_size'$$, :saw, :k),
  '23514', null, 'an option not in trait_option is rejected');
select throws_ok(format($$insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool) select %s, %s, id, true from tr where key = 'test_flag'$$, :drill, :r),
  '23503', null, 'a value needs an existing link (the drill is not directly in the root)');
update forge.item_collection_trait set value_text = 'small'
  where item_id = :drill and collection_id = :k and trait_id = (select id from tr where key = 'test_size');
select is((select value_text from forge.item_collection_trait where item_id = :drill and collection_id = :k and trait_id = (select id from tr where key = 'test_size')),
  'small', 'a member changes a link value');

-- What an app reads: contents joined back to the link the item is reached by.
select results_eq(
  format($$select cc.item_id, ic.quantity, v.value_bool
           from forge.collection_contents(%s) cc
           join forge.item_collection ic on ic.item_id = cc.item_id and ic.collection_id = cc.via_collection_id
           left join forge.item_collection_trait v on v.item_id = ic.item_id and v.collection_id = ic.collection_id
             and v.trait_id = (select id from tr where key = 'test_flag')
           order by cc.item_id$$, :r),
  format($$values (%s, 2, true), (%s, 3, false)$$, :drill, :saw),
  'joining contents to the link gives each item its quantity and value, and the shortest route wins (the saw uses the root''s own link)');

-- Outsiders.
select tests.authenticate_as(:'omar'::uuid);
select is((select count(*) from forge.item_collection_trait), 0::bigint, 'another household reads no link values');
select is((select count(*) from forge.item_collection), 0::bigint, 'another household reads no links or quantities');
select throws_ok(format($$insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_num) select %s, %s, id, 1 from tr where key = 'test_link_only'$$, :drill, :k),
  '42501', null, 'linking attack: a value on a guessed link of another household is refused');
select throws_ok(format($$insert into forge.item_collection (item_id, collection_id, quantity) values (%s, %s, 5)$$, :hammer, :k),
  '23514', null, 'another household cannot link its item into the collection (the same-household rule fires first)');
update forge.item_collection set quantity = 99 where collection_id = :k;
update forge.item_collection_trait set value_bool = false where collection_id = :k and trait_id = (select id from tr where key = 'test_flag');
delete from forge.item_collection_trait where collection_id = :k and trait_id = (select id from tr where key = 'test_flag');
select tests.authenticate_as_anon();
select throws_ok('select count(*) from forge.item_collection_trait', '42501', null, 'anon cannot read link values');
select tests.authenticate_as(:'hana'::uuid);
select is((select sum(quantity) from forge.item_collection where collection_id = :k), 3::bigint, 'another household cannot change quantities');
select is((select count(*) from forge.item_collection_trait where collection_id = :k and value_bool), 2::bigint, 'another household cannot change or delete link values');

-- Shares.
select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from forge.item_collection_trait), 4::bigint, 'a viewer reads the link values under the share');
select throws_ok(format($$insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_num) select %s, %s, id, 1 from tr where key = 'test_link_only'$$, :drill, :k),
  '42501', null, 'a viewer cannot add link values');
delete from forge.item_collection_trait where collection_id = :k;
select tests.authenticate_as(:'ed'::uuid);
update forge.item_collection set quantity = 7 where collection_id = :k;
update forge.item_collection_trait set value_bool = false where collection_id = :k and trait_id = (select id from tr where key = 'test_flag');
delete from forge.item_collection_trait where collection_id = :k;
select throws_ok(format($$insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_num) select %s, %s, id, 1 from tr where key = 'test_link_only'$$, :drill, :k),
  '42501', null, 'an editor cannot add link values');
select lives_ok(format($$select forge.set_item_checked(%s, %s, true)$$, :r, :drill), 'an editor can still check items off');
select tests.authenticate_as(:'hana'::uuid);
select is((select sum(quantity) from forge.item_collection where collection_id = :k), 3::bigint, 'an editor cannot change quantities');
select is((select count(*) from forge.item_collection_trait where collection_id = :k and value_bool), 2::bigint, 'an editor cannot change link values');
select is((select count(*) from forge.item_collection_trait where collection_id = :k), 3::bigint, 'neither a viewer nor an editor can delete link values');

-- Vocabulary guards count link values too (as the table owner, who may edit vocabulary).
select tests.authenticate_as(:'hana'::uuid);
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_num)
  select :drill, :k, id, 4 from tr where key = 'test_link_only';
select tests.clear_authentication();
select throws_ok($$update forge.trait set data_type = 'text' where key = 'test_link_only'$$, '23514', null,
  'a trait''s data_type cannot change while only link values use it');
select throws_ok($$delete from forge.trait_option where value = 'small' and trait_id = (select id from forge.trait where key = 'test_size')$$, '23503', null,
  'an option used only by a link value cannot be deleted');
select lives_ok($$delete from forge.trait_option where value = 'unused' and trait_id = (select id from forge.trait where key = 'test_size')$$,
  'an unused option can still be deleted');
select throws_ok($$delete from forge.trait where key = 'test_link_only'$$, '23503', null, 'a trait used by link values cannot be deleted');

-- Cascades. Deletes run as the owner through the API; counts run as the
-- table owner, so row security can't hide a row that is still there.
select tests.authenticate_as(:'hana'::uuid);
delete from forge.item_collection where item_id = :saw and collection_id = :k;
select tests.clear_authentication();
select is((select count(*) from forge.item_collection_trait where item_id = :saw and collection_id = :k), 0::bigint,
  'removing an item from a collection removes its link values');
select is((select count(*) from forge.item_collection_trait where item_id = :saw and collection_id = :r), 1::bigint,
  'and leaves the same item''s values in other collections');
select tests.authenticate_as(:'hana'::uuid);
delete from forge.item where id = :saw;
select tests.clear_authentication();
select is((select count(*) from forge.item_collection_trait where item_id = :saw), 0::bigint, 'deleting the item removes its link values');
select is((select count(*) from forge.item_collection_trait where collection_id = :k), 3::bigint, 'the kit''s other link values are still there before it is deleted');
select tests.authenticate_as(:'hana'::uuid);
delete from forge.collection where id = :k;
select tests.clear_authentication();
select is((select count(*) from forge.item_collection_trait where collection_id = :k), 0::bigint, 'deleting the collection removes its link values');
select is((select count(*) from forge.item where id = :drill), 1::bigint, 'and the item survives');

select * from finish();
rollback;
