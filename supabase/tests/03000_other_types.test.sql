-- v1.13 (spec 2026-12-25, sections 4 and 8): gear with more than one type.
-- Pat has the gear and Sam is another household; Sue is suspended and Lee
-- never finished setup; Ada is an app admin.
begin;
select plan(39);

select tests.create_user('ot-pat@example.test') as pat \gset
select tests.create_user('ot-sam@example.test') as sam \gset
select tests.create_user('ot-sue@example.test') as sue \gset
select tests.create_user('ot-lee@example.test') as lee \gset
select tests.create_user('ot-ada@example.test') as ada \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'sue'::uuid), (:'ada'::uuid);
update public.profile set is_admin = true where id = :'ada'::uuid;
-- Each item's types, the main one first and in capitals, and its values.
create temporary view saved as
  select i.id, i.name,
         (select string_agg(case when it.is_primary then upper(ty.key) else ty.key end, ',' order by it.is_primary desc, ty.key collate "C")
          from forge.item_type it join forge.type ty on ty.id = it.type_id where it.item_id = i.id) as types,
         (select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_bool::text, v.value_date::text), ','
                            order by tr.key collate "C")
          from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = i.id) as traits
  from forge.item i;
grant select on saved to authenticated;
select id as rain_gear from forge.type where key = 'rain_gear' \gset
select id as tent_type from forge.type where key = 'tent' \gset

select is(
  (select string_agg(p.proname || '(' || pg_catalog.pg_get_function_identity_arguments(p.oid) || ')', '; ' order by p.proname collate "C")
   from pg_catalog.pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname in ('save_item', 'save_item_with_location')),
  'save_item(p_name text, p_type_key text, p_values jsonb, p_item_id integer, p_other_type_keys text[]); '
  || 'save_item_with_location(p_name text, p_type_key text, p_values jsonb, p_location_id integer, p_item_id integer, p_library_item text, p_other_type_keys text[])',
  'each save function has one signature, so the API can tell which one a call means');

-- Saving the set of types.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam shell', 'clothing', '{}', null, '{rain_gear}') as sam_shell \gset
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Tarp', 'other', '{"weight": 500, "length": 300}', null, '{tarp,food}') as tarp \gset
select is((select types || '|' || traits from saved where id = :tarp), 'OTHER,food,tarp|length=300,weight=500',
  'an item is saved with its main type and the others, and a value only another type offers');
select is((select count(*) from forge.item_type where item_id = :tarp and is_primary), 1::bigint, 'it has one main type');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500, "length": 300}', :tarp, '{other}');
select is((select types || '|' || traits from saved where id = :tarp), 'TARP,other|length=300,weight=500',
  'saving again replaces the whole set; the main type and another swapped keep a value only one of them offers');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp, '{tent,tarp,tent,other}');
select is((select types from saved where id = :tarp), 'TARP,other,tent', 'a repeated type, and the main type named again, count once');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp, null);
select is((select types from saved where id = :tarp), 'TARP', 'null means no other types');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp, '{tent}');
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500}', :tarp);
select is((select types from saved where id = :tarp), 'TARP', 'and so does leaving them out');

-- A trait two of its types offer is one value; one that none offers is refused.
select gear.save_item('TEST Tarp', 'tarp', '{"weight": 500, "material": "silnylon"}', :tarp, '{tent,food}');
select is((select types || '|' || traits from saved where id = :tarp), 'TARP,food,tent|material=silnylon,weight=500', 'a value two of its types offer is stored once');
select throws_ok(format($$select gear.save_item('TEST Changed', 'tarp', '{"worn": true}', %s, '{tent}')$$, :tarp), '22023', null,
  'a trait none of its types offers is refused');
select throws_ok(format($$select gear.save_item('TEST Changed', 'other', '{"length": 300}', %s, '{food}')$$, :tarp), '22023', null,
  'and so is one only a type it no longer has offers');
select throws_ok(format($$select gear.save_item('TEST Changed', 'tarp', '{}', %s, '{tent,no_such_type}')$$, :tarp), '22023', null, 'an unknown other type is refused');
select throws_ok(format($$select gear.save_item('TEST Changed', 'tarp', '{}', %s, array['tent', null])$$, :tarp), '22023', null, 'and so is a null one');
select is((select name || '|' || types || '|' || traits from saved where id = :tarp), 'TEST Tarp|TARP,food,tent|material=silnylon,weight=500',
  'and a refused save leaves the item as it was');

-- The function the app calls.
select gear.save_item_with_location('TEST Lamp', 'headlamp', '{}', null, null, 'headlamp', '{electronics}') as lamp \gset
select is((select types from saved where id = :lamp), 'HEADLAMP,electronics', 'the app''s save passes the other types on, with a library item too');
select gear.save_item_with_location('TEST Lamp', 'electronics', '{"expires_on": "2030-01-01"}', null, :lamp, null, '{headlamp}');
select is((select types || '|' || traits from saved where id = :lamp), 'ELECTRONICS,headlamp|expires_on=2030-01-01', 'and on an existing item');

-- Who may save them.
select throws_ok(format($$select gear.save_item('TEST Stolen', 'tent', '{}', %s, '{tarp}')$$, :sam_shell), '42501', null, 'another household''s item is refused');
select throws_ok(format($$insert into forge.item_type (item_id, type_id) values (%s, %s)$$, :sam_shell, :tent_type), '42501', null,
  'and its types can''t be added to directly');
select tests.clear_authentication();
select is((select name || '|' || types from saved where id = :sam_shell), 'TEST Sam shell|CLOTHING,rain_gear', 'and it keeps its name and types');
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select gear.save_item('TEST Sue', 'tent', '{}', null, '{tarp}')$$, '42501', 'your access to Gear is paused', 'a suspended person can''t save gear');
select throws_ok($$select gear.save_item_with_location('TEST Sue', 'tent', '{}', null, null, null, '{tarp}')$$, '42501', 'your access to Gear is paused', 'by either function');
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select throws_ok($$select gear.save_item('TEST Lee', 'tent', '{}', null, '{tarp}')$$, '42501', 'finish setting up Gear first (during the beta it needs an invite)',
  'nor can someone never set up');
select tests.authenticate_as_anon();
select throws_ok($$select gear.save_item('TEST anon', 'tent', '{}', null, '{tarp}')$$, '42501', null, 'nor a visitor');
select throws_ok($$select gear.save_item_with_location('TEST anon', 'tent', '{}', null, null, null, '{tarp}')$$, '42501', null, 'by either function');

-- A type's care task covers an item of the type, main type or not.
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item('TEST Jacket', 'clothing', '{}', null, '{rain_gear,footwear}') as jacket \gset
insert into gear.care_task (type_id, title, interval_days) values (:rain_gear, 'TEST Re-apply DWR', 365) returning id as dwr \gset
select is((select string_agg(item_name, ',' order by item_name collate "C") from gear.care_due where care_task_id = :dwr), 'TEST Jacket',
  'a type task covers an item that has the type as another type, in one row, and no other household''s gear');
select tests.clear_authentication();
select is((select string_agg(item_name, ',' order by item_name collate "C") from gear.care_due where care_task_id = :dwr), 'TEST Jacket',
  'nor does the view itself, read with no row level security, reach another household''s gear of the type');
select tests.authenticate_as(:'pat'::uuid);
select lives_ok(format($$insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title) values (%s, %s, 'maintenance', current_date, 'TEST Sprayed')$$, :jacket, :dwr),
  'and doing it is logged');
select is((select last_done_on from gear.care_due where care_task_id = :dwr), current_date, 'which moves its date');
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title) values (%s, %s, 'maintenance', current_date, 'TEST Wrong')$$, :tarp, :dwr),
  '23514', null, 'an item of other types isn''t covered');
select gear.save_item('TEST Jacket', 'rain_gear', '{}', :jacket, '{clothing}');
select is((select count(*) from gear.care_due where care_task_id = :dwr and item_id = :jacket), 1::bigint, 'swapping the types keeps it covered, once');

-- The logbook and a list still give one row, with the main type.
select is((select string_agg(type_name, ',') from gear.logbook where item_id = :jacket), (select name from forge.type where key = 'rain_gear'),
  'the logbook has one row per event, with the main type');
insert into forge.collection (collection_type_id, name) select t.id, 'TEST Kit' from forge.collection_type t where t.key = 'kit' returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:jacket, :kit), (:tarp, :kit);
select is((select string_agg(item_name || ':' || type_key, ',' order by item_name collate "C") from gear.list_contents(:kit)), 'TEST Jacket:rain_gear,TEST Tarp:tarp',
  'a list has one row per entry, with the main type');

-- Taking the type off.
select gear.save_item('TEST Jacket', 'clothing', '{}', :jacket);
select is((select count(*) from gear.care_due where care_task_id = :dwr), 0::bigint, 'without the type, the task no longer covers it');
select throws_ok(format($$insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title) values (%s, %s, 'maintenance', current_date, 'TEST Late')$$, :jacket, :dwr),
  '23514', null, 'and can''t be logged on it');
select is((select count(*) from gear.item_event where item_id = :jacket and care_task_id = :dwr), 1::bigint, 'what was logged stays');
select lives_ok(format($$update gear.item_event set notes = 'TEST noted' where item_id = %s and care_task_id = %s$$, :jacket, :dwr), 'and can still be edited');
select is((select notes from gear.item_event where item_id = :jacket and care_task_id = :dwr), 'TEST noted', 'which is saved');

-- The admin's counts: an item counts once under each of its types.
select tests.authenticate_as(:'ada'::uuid);
select forge.ensure_profile();
select item_count as tents from gear.admin_list_types() where key = 'tent' \gset
select item_count as tarps from gear.admin_list_types() where key = 'tarp' \gset
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item('TEST Shelter', 'tent', '{}', null, '{tarp}');
select tests.authenticate_as(:'ada'::uuid);
select is((select item_count from gear.admin_list_types() where key = 'tent') - :tents, 1, 'the admin''s count goes up by one for the main type');
select is((select item_count from gear.admin_list_types() where key = 'tarp') - :tarps, 1, 'and by one for the other type');
select tests.clear_authentication();
select is((select count(*) from forge.item_type it join forge.item i on i.id = it.item_id where i.name = 'TEST Shelter'), 2::bigint, 'for one item with two types');

select * from finish();
rollback;
