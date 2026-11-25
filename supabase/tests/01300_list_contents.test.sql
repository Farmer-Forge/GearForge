-- gear.list_contents and gear.list_weight (spec sections 6, 7 and 13).
-- Fixture, built by Pat through the API: Base kit B (tent; rain jacket x2;
-- stove), Cook kit C (stove x3; Fuel bag F nested inside it), Fuel bag F
-- (fuel canister x2, consumable; lighter with no weight). Trip T links B and
-- C and has trip-only entries: the rain jacket (x1, worn: it overrides B's
-- entry), food (consumable) and a snack (consumable and worn). Trip T2 links
-- B only. Sam is another household. B is made before C, so the stove's two
-- equally short routes go to B (lower collection id).
begin;
select plan(24);

select tests.create_user('lc-pat@example.test') as pat \gset
select tests.create_user('lc-sam@example.test') as sam \gset
-- v1.1: the gear functions serve only people who have finished setup (a
-- settings row), so both are set up here, by the owner, as setup would.
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid);
create temporary table k as
  select (select id from forge.collection_type where key = 'kit') as kit,
         (select id from forge.collection_type where key = 'trip') as trip,
         (select id from forge.trait where key = 'weight') as weight,
         (select id from forge.trait where key = 'consumable') as consumable,
         (select id from forge.trait where key = 'worn') as worn;
grant select on k to authenticated;

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
insert into forge.collection (collection_type_id, name) select kit, 'TEST Base kit' from k returning id as b \gset
insert into forge.collection (collection_type_id, name) select kit, 'TEST Cook kit' from k returning id as c \gset
insert into forge.collection (collection_type_id, name) select kit, 'TEST Fuel bag' from k returning id as f \gset
insert into forge.collection (collection_type_id, name) select trip, 'TEST Trip' from k returning id as t \gset
insert into forge.collection (collection_type_id, name) select trip, 'TEST Other trip' from k returning id as t2 \gset

insert into forge.item (name) values ('TEST tent') returning id as tent \gset
insert into forge.item (name) values ('TEST rain jacket') returning id as jacket \gset
insert into forge.item (name) values ('TEST stove') returning id as stove \gset
insert into forge.item (name) values ('TEST fuel canister') returning id as fuel \gset
insert into forge.item (name) values ('TEST lighter') returning id as lighter \gset
insert into forge.item (name) values ('TEST food') returning id as food \gset
insert into forge.item (name) values ('TEST snack') returning id as snack \gset

insert into forge.item_type (item_id, type_id, is_primary)
select v.item_id, ty.id, true
from (values (:tent, 'tent'), (:jacket, 'rain_gear'), (:stove, 'stove'), (:fuel, 'fuel'),
             (:lighter, 'other'), (:food, 'food'), (:snack, 'food')) as v (item_id, type_key)
join forge.type ty on ty.key = v.type_key;
insert into forge.item_trait (item_id, trait_id, value_num)
select v.item_id, k.weight, v.grams from k,
  (values (:tent, 1640), (:jacket, 310), (:stove, 85), (:fuel, 180), (:food, 900), (:snack, 100)) as v (item_id, grams);
insert into forge.item_trait (item_id, trait_id, value_bool)
select v.item_id, k.consumable, true from k, (values (:fuel), (:food), (:snack)) as v (item_id);

insert into forge.item_collection (item_id, collection_id, quantity) values
  (:tent, :b, 1), (:jacket, :b, 2), (:stove, :b, 1),
  (:stove, :c, 3),
  (:fuel, :f, 2), (:lighter, :f, 1),
  (:jacket, :t, 1), (:food, :t, 1), (:snack, :t, 1);
insert into forge.collection_member (parent_collection_id, child_collection_id) values
  (:c, :f), (:t, :b), (:t, :c), (:t2, :b);
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool)
select v.item_id, :t, k.worn, true from k, (values (:jacket), (:snack)) as v (item_id);

-- Contents: one row per item, with the entry it is reached by.
select results_eq(
  format($$select item_name, type_key, case via_collection_id when %s then 'trip' when %s then 'base' when %s then 'cook' when %s then 'fuel' end,
                  path, quantity, weight_g, line_weight_g, is_worn, is_consumable
           from gear.list_contents(%s) order by item_name collate "C"$$, :t, :b, :c, :f, :t),
  $$values
    ('TEST food'::text, 'food'::text, 'trip'::text, ''::text, 1, 900::numeric, 900::numeric, false, true),
    ('TEST fuel canister', 'fuel', 'fuel', 'TEST Fuel bag', 2, 180, 360, false, true),
    ('TEST lighter', 'other', 'fuel', 'TEST Fuel bag', 1, null, null, false, false),
    ('TEST rain jacket', 'rain_gear', 'trip', '', 1, 310, 310, true, false),
    ('TEST snack', 'food', 'trip', '', 1, 100, 100, true, true),
    ('TEST stove', 'stove', 'base', 'TEST Base kit', 1, 85, 85, false, false),
    ('TEST tent', 'tent', 'base', 'TEST Base kit', 1, 1640, 1640, false, false)$$,
  'a trip lists every item once, with its entry''s quantity, path and flags');
select is((select type_name from gear.list_contents(:t) where item_id = :jacket), 'Rain gear', 'type_name is the primary type''s name');
select is((select count(*) from gear.list_contents(:t) where item_id = :jacket), 1::bigint,
  'override: an item in a kit and on the trip appears once');
select is((select quantity::text || ',' || is_worn::text from gear.list_contents(:t) where item_id = :jacket), '1,true',
  'override: the trip''s own quantity and worn setting win over the kit''s');
select is((select quantity::text || ',' || is_worn::text from gear.list_contents(:b) where item_id = :jacket), '2,false',
  'and the kit itself keeps its own entry');
select is((select via_collection_id from gear.list_contents(:t) where item_id = :stove), :b,
  'an item in two kits on one trip shows once, under the kit with the lower id');
select is((select string_agg(item_name, ',' order by item_name collate "C") || '|' || string_agg(quantity::text, ',' order by item_name collate "C")
           from gear.list_contents(:c)), 'TEST fuel canister,TEST lighter,TEST stove|2,1,3',
  'a kit lists its own items and its nested kit''s, with their quantities');
select is((select count(*) from gear.list_contents(:t) where checked_at is not null), 0::bigint, 'nothing is ticked yet');

-- Totals, by hand: total 1640 + 310 + 85 + 360 + 900 + 100 = 3395; worn 310 + 100 = 410;
-- consumable 360 + 900 = 1260 (the worn snack counts as worn only); base 3395 - 410 - 1260 = 1725.
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :t),
  $$values (3395::numeric, 1725::numeric, 410::numeric, 1260::numeric, 7, 0, 1)$$,
  'the trip''s totals match the hand-computed ones, with a worn consumable counted as worn only');
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :c),
  $$values (615::numeric, 255::numeric, 0::numeric, 360::numeric, 3, 0, 1)$$,
  'a kit''s totals: 85 x 3 + 180 x 2, with the canisters consumable');
select is((select total_g from gear.list_weight(:t)), (select sum(line_weight_g) from gear.list_contents(:t)),
  'the total always matches the list');
insert into forge.collection (collection_type_id, name) select kit, 'TEST Empty kit' from k returning id as e \gset
select results_eq(
  format('select total_g, base_g, worn_g, consumable_g, item_count, checked_count, unweighed_count from gear.list_weight(%s)', :e),
  $$values (0::numeric, 0::numeric, 0::numeric, 0::numeric, 0, 0, 0)$$,
  'an empty kit has one row of zeros');

-- Check-off is per trip: both trips use the base kit.
select forge.set_item_checked(:t, :tent, true);
select forge.set_item_checked(:t, :jacket, true);
select is((select checked_count from gear.list_weight(:t)), 2, 'ticking on a trip counts on that trip');
select is((select checked_count from gear.list_weight(:t2)), 0, 'and not on another trip that uses the same kit');
select ok((select checked_at is not null from gear.list_contents(:t) where item_id = :tent), 'list_contents shows the tick time');
select is((select count(*) from gear.list_contents(:b) where checked_at is not null), 0::bigint, 'the kit itself shows no ticks');

-- Isolation: another household gets nothing, even with the right ids.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.list_contents(:t)), 0::bigint, 'another household gets no rows from list_contents');
select is((select count(*) from gear.list_weight(:t)), 0::bigint, 'and no row from list_weight');
select is((select count(*) from gear.list_weight(:e)), 0::bigint, 'not even for an empty kit');
select tests.authenticate_as_anon();
select throws_ok(format('select * from gear.list_contents(%s)', :t), '42501', null, 'anon cannot call list_contents');
select throws_ok(format('select * from gear.list_weight(%s)', :t), '42501', null, 'anon cannot call list_weight');

-- Archiving drops an item or a kit from every trip's contents and totals.
select tests.authenticate_as(:'pat'::uuid);
update forge.item set is_active = false where id = :lighter;
select is((select item_count::text || ',' || unweighed_count::text from gear.list_weight(:t)), '6,0',
  'an archived item drops out of the trip and its counts');
update forge.collection set is_active = false where id = :c;
select is((select string_agg(item_name, ',' order by item_name collate "C") from gear.list_contents(:t)),
  'TEST food,TEST rain jacket,TEST snack,TEST stove,TEST tent',
  'an archived kit drops out with its nested kit (the stove stays, through the base kit)');
select is((select total_g from gear.list_weight(:t)), 3035::numeric, 'and the totals follow (3395 - 360)');
select tests.clear_authentication();

select * from finish();
rollback;
