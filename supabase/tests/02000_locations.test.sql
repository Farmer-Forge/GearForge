-- v1.4 (spec 2026-11-28, sections 4 and 5): storage locations. Pat builds
-- Garage > Shelf 2 > Blue bin and keeps gear in them; Sam is in another
-- household; Lee never finished setup; Sue is suspended.
begin;
select plan(38);

select is((select name from forge.collection_type where key = 'location'), 'Location', 'the location collection type exists');

select tests.create_user('loc-pat@example.test') as pat \gset
select tests.create_user('loc-sam@example.test') as sam \gset
select tests.create_user('loc-lee@example.test') as lee \gset
select tests.create_user('loc-sue@example.test') as sue \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'sue'::uuid);
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;

-- Pat's locations.
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_location('  TEST Garage ') as garage \gset
select gear.save_location('TEST Shelf 2', :garage) as shelf \gset
select gear.save_location('TEST Blue bin', :shelf) as bin \gset
select gear.save_location('TEST Attic') as attic \gset
select tests.clear_authentication();

select is((select name || ':' || coalesce(parent_collection_id::text, 'top') from forge.collection where id = :garage),
  'TEST Garage:top', 'a location is added at the top level, its name trimmed');
select is((select parent_collection_id from forge.collection where id = :bin), :shelf, 'and inside another location');
select is((select t.key from forge.collection c join forge.collection_type t on t.id = c.collection_type_id where c.id = :bin),
  'location', 'as a collection of type location');
select is((select household_id from forge.collection where id = :bin),
  (select default_household_id from forge.profile_setting where profile_id = :'pat'::uuid), 'in Pat''s household');

select tests.authenticate_as(:'pat'::uuid);
select is(gear.save_location('TEST Blue tub', :shelf, :bin), :bin, 'a rename returns the same id');
select is((select name from forge.collection where id = :bin), 'TEST Blue tub', 'and changes the name');
select lives_ok(format($$select gear.save_location('TEST Shelf 2', %s, %s)$$, :attic, :shelf), 'a move puts it inside another location');
select is((select parent_collection_id from forge.collection where id = :shelf), :attic, 'with its new parent');
select is((select parent_collection_id from forge.collection where id = :bin), :shelf, 'and what is inside it moves with it');
select lives_ok(format($$select gear.save_location('TEST Shelf 2', null, %s)$$, :shelf), 'a move to the top level');
select is((select parent_collection_id from forge.collection where id = :shelf), null, 'clears the parent');
select throws_ok(format($$select gear.save_location('TEST Shelf 2', %s, %s)$$, :bin, :shelf), '23514', null,
  'a location cannot go inside a location inside it');
select throws_ok(format($$select gear.save_location('TEST Shelf 2', %s, %s)$$, :shelf, :shelf), '23514', null,
  'or inside itself');
select throws_ok($$select gear.save_location('   ')$$, '22023', null, 'a blank name is refused');
select throws_ok(format($$select gear.save_location(%L)$$, repeat('x', 61)), '22023', null, 'and one over 60 characters');
select throws_ok(format($$select gear.save_location('TEST In a kit', %s)$$, :garage + 100000), '22023', null,
  'a parent that is no location is refused');
select tests.clear_authentication();

-- Gear in a location.
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item_with_location('TEST Rain jacket', 'rain_gear', '{"weight": 310}', :bin) as jacket \gset
select tests.clear_authentication();
select is(
  (select string_agg(c.name, ',') from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where ic.item_id = :jacket),
  'TEST Blue tub', 'saving gear with a location puts it there');
select is((select string_agg(tr.key || '=' || v.value_num, ',') from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = :jacket),
  'weight=310', 'and saves it exactly as gear.save_item does');

select tests.authenticate_as(:'pat'::uuid);
select is(gear.save_item_with_location('TEST Rain jacket', 'rain_gear', '{"weight": 310}', :garage, :jacket), :jacket,
  'saving it again with another location');
select tests.clear_authentication();
select is(
  (select string_agg(c.name, ',') from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where ic.item_id = :jacket),
  'TEST Garage', 'moves it: it is never in two locations');

-- Kits and trips are left alone: put the jacket in a kit, then save it with no location.
insert into forge.collection (household_id, collection_type_id, name)
select (select default_household_id from forge.profile_setting where profile_id = :'pat'::uuid), t.id, 'TEST Day kit'
from forge.collection_type t where t.key = 'kit'
returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:jacket, :kit);
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item_with_location('TEST Rain jacket', 'rain_gear', '{"weight": 310}', null, :jacket);
select tests.clear_authentication();
select is(
  (select string_agg(c.name, ',') from forge.item_collection ic join forge.collection c on c.id = ic.collection_id where ic.item_id = :jacket),
  'TEST Day kit', 'no location clears it, and its kit stays');

select tests.authenticate_as(:'pat'::uuid);
select throws_ok(format($$select gear.save_item_with_location('TEST Renamed', 'rain_gear', '{}', %s, %s)$$, :kit, :jacket), '22023', null,
  'a kit is not a location');
select throws_ok(format($$select gear.save_item_with_location('TEST Renamed', 'rain_gear', '{"color": 1}', %s, %s)$$, :garage, :jacket), '22023', null,
  'gear.save_item''s own refusals still apply');
select tests.clear_authentication();
select is((select name from forge.item where id = :jacket), 'TEST Rain jacket', 'and a refused save keeps nothing');

-- Sam's household sees none of it and can use none of it.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select is((select count(*) from forge.collection c join forge.collection_type t on t.id = c.collection_type_id where t.key = 'location'),
  0::bigint, 'another household sees none of Pat''s locations');
select throws_ok(format($$select gear.save_location('TEST Sneaky', %s)$$, :garage), '22023', null,
  'cannot put a location inside one of Pat''s');
select throws_ok(format($$select gear.save_location('TEST Sneaky', null, %s)$$, :garage), '22023', null,
  'cannot rename one of Pat''s');
select throws_ok(format($$select gear.save_item_with_location('TEST Sneaky', 'tent', '{}', %s)$$, :garage), '22023', null,
  'cannot keep gear in one of Pat''s');
select tests.clear_authentication();
select is((select name from forge.collection where id = :garage), 'TEST Garage', 'and Pat''s location is unchanged');

-- The usual refusals.
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
select throws_ok($$select gear.save_location('TEST Shed')$$, '42501', null, 'a suspended person cannot add a location');
select throws_ok($$select gear.save_item_with_location('TEST Shed', 'tent', '{}', null)$$, '42501', null, 'or save gear');
select tests.clear_authentication();
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select throws_ok($$select gear.save_location('TEST Shed')$$, '42501', null, 'someone never set up cannot add a location');
select tests.clear_authentication();

-- Deleting a location: its gear keeps no location, and what is inside it moves up.
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item_with_location('TEST Headlamp', 'headlamp', '{}', :shelf) as lamp \gset
select gear.save_location('TEST Shelf 2', :garage, :shelf);
delete from forge.collection where id = :shelf;
select tests.clear_authentication();
select is((select count(*) from forge.item_collection where item_id = :lamp), 0::bigint,
  'deleting a location leaves its gear with no location');
select is((select parent_collection_id from forge.collection where id = :bin), :garage, 'and moves the location inside it up a level');

-- A kit is never treated as a location (Pat can see his own kit).
select tests.authenticate_as(:'pat'::uuid);
select throws_ok(format($$select gear.save_location('TEST In a kit', %s)$$, :kit), '22023', null,
  'a location cannot go inside one of Pat''s own kits');
select throws_ok(format($$select gear.save_location('TEST Renamed kit', null, %s)$$, :kit), '22023', null,
  'and a kit cannot be renamed or moved as a location');
select tests.clear_authentication();
select tests.authenticate_as(:'lee'::uuid);
select throws_ok($$select gear.save_item_with_location('TEST uninvited', 'tent', '{}', null)$$, '42501', null,
  'someone never set up cannot save gear with a location');
select tests.clear_authentication();

select * from finish();
rollback;
