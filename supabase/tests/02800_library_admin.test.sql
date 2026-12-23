-- v1.10 (spec 2026-12-20, sections 5, 6 and 8): an admin changes the
-- library and the ready-made kits, only through the admin functions. Ada is
-- the admin; Pat is signed in but not an admin; Sue is an admin whose access
-- is paused (set directly: an admin can't be suspended through the app). Pat
-- has gear that came from the item Ada adds, so a change to its typical
-- weight shows on Pat's kit.
begin;
select plan(108);

select tests.create_user('la-ada@example.test') as ada \gset
select tests.create_user('la-pat@example.test') as pat \gset
select tests.create_user('la-sue@example.test') as sue \gset
update public.profile set is_admin = true where id in (:'ada'::uuid, :'sue'::uuid);
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid), (:'sue'::uuid);
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;

-- The small kits inside kits, which no admin call may change.
create function pg_temp.small_kits() returns text language sql as $$
  select string_agg(p.key || '>' || c.key || ':' || m.copy_name || ':' || m.sort_order, ',' order by p.key collate "C", c.key collate "C")
  from gear.kit_template_member m
  join gear.kit_template p on p.id = m.parent_kit_template_id
  join gear.kit_template c on c.id = m.child_kit_template_id
$$;
select pg_temp.small_kits() as small_before \gset
-- A kit's entries in the wizard's order: sort order, then the item's id.
create function pg_temp.entries(p_kit text) returns text language sql as $$
  select string_agg(li.key || 'x' || e.quantity || case when e.is_worn then 'w' else '' end, ',' order by e.sort_order, e.library_item_id)
  from gear.kit_template_entry e
  join gear.kit_template k on k.id = e.kit_template_id
  join gear.library_item li on li.id = e.library_item_id
  where k.key = p_kit
$$;
-- The ready-made kits in the wizard's order.
create function pg_temp.kit_order() returns text[] language sql as $$
  select array_agg(k.key order by k.sort_order, k.id) from gear.kit_template k
$$;

-- 1 to 11: each refuses a signed-in person who isn't an admin.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select * from gear.admin_list_library_items()$$, '42501', null, 'non-admin: admin_list_library_items');
select throws_ok($$select gear.admin_add_library_item('TEST refused', 'tent', 100, false)$$, '42501', null, 'non-admin: admin_add_library_item');
select throws_ok($$select gear.admin_update_library_item('headlamp', 'TEST refused', 'lantern', 100, false)$$, '42501', null, 'non-admin: admin_update_library_item');
select throws_ok($$select gear.admin_set_library_item_active('headlamp', false)$$, '42501', null, 'non-admin: admin_set_library_item_active');
select throws_ok($$select gear.admin_add_kit_template('TEST refused', 'TEST', 'Hiking', false)$$, '42501', null, 'non-admin: admin_add_kit_template');
select throws_ok($$select gear.admin_update_kit_template('day_hike', 'TEST refused', 'TEST', 'Hiking', false)$$, '42501', null, 'non-admin: admin_update_kit_template');
select throws_ok($$select gear.admin_set_kit_template_active('day_hike', false)$$, '42501', null, 'non-admin: admin_set_kit_template_active');
select throws_ok($$select gear.admin_add_kit_entry('day_hike', 'whistle', 1, false)$$, '42501', null, 'non-admin: admin_add_kit_entry');
select throws_ok($$select gear.admin_update_kit_entry('day_hike', 'headlamp', 2, false)$$, '42501', null, 'non-admin: admin_update_kit_entry');
select throws_ok($$select gear.admin_remove_kit_entry('day_hike', 'headlamp')$$, '42501', null, 'non-admin: admin_remove_kit_entry');
select throws_ok($$select gear.admin_move_kit_entry('day_hike', 'headlamp', true)$$, '42501', null, 'non-admin: admin_move_kit_entry');
select tests.clear_authentication();

-- 12 to 22: and anon, which can't execute them at all.
select tests.authenticate_as_anon();
select throws_ok($$select * from gear.admin_list_library_items()$$, '42501', null, 'anon: admin_list_library_items');
select throws_ok($$select gear.admin_add_library_item('TEST refused', 'tent', 100, false)$$, '42501', null, 'anon: admin_add_library_item');
select throws_ok($$select gear.admin_update_library_item('headlamp', 'TEST refused', 'lantern', 100, false)$$, '42501', null, 'anon: admin_update_library_item');
select throws_ok($$select gear.admin_set_library_item_active('headlamp', false)$$, '42501', null, 'anon: admin_set_library_item_active');
select throws_ok($$select gear.admin_add_kit_template('TEST refused', 'TEST', 'Hiking', false)$$, '42501', null, 'anon: admin_add_kit_template');
select throws_ok($$select gear.admin_update_kit_template('day_hike', 'TEST refused', 'TEST', 'Hiking', false)$$, '42501', null, 'anon: admin_update_kit_template');
select throws_ok($$select gear.admin_set_kit_template_active('day_hike', false)$$, '42501', null, 'anon: admin_set_kit_template_active');
select throws_ok($$select gear.admin_add_kit_entry('day_hike', 'whistle', 1, false)$$, '42501', null, 'anon: admin_add_kit_entry');
select throws_ok($$select gear.admin_update_kit_entry('day_hike', 'headlamp', 2, false)$$, '42501', null, 'anon: admin_update_kit_entry');
select throws_ok($$select gear.admin_remove_kit_entry('day_hike', 'headlamp')$$, '42501', null, 'anon: admin_remove_kit_entry');
select throws_ok($$select gear.admin_move_kit_entry('day_hike', 'headlamp', true)$$, '42501', null, 'anon: admin_move_kit_entry');
select tests.clear_authentication();

-- 23 and 24: an admin whose access is paused is refused too.
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select * from gear.admin_list_library_items()$$, '42501', null, 'a paused admin can''t list the library');
select throws_ok($$select gear.admin_add_kit_entry('day_hike', 'whistle', 1, false)$$, '42501', null, 'a paused admin can''t change a kit');
select tests.clear_authentication();

-- 25: an admin still can't write the library tables directly.
select tests.authenticate_as(:'ada'::uuid);
select throws_ok($$insert into gear.library_item (key, name, type_id, weight_g) select 'test_direct', 'TEST direct', id, 1 from forge.type where key = 'tent'$$,
  '42501', null, 'an admin writes the library only through the functions');

-- 26 to 30: adding a library item.
select is(gear.admin_add_library_item('  TEST Lantern  ', 'lantern', 310, false), 'test_lantern', 'adding an item returns the key made from its name');
select is((select li.name || '|' || t.key || '|' || li.weight_g || '|' || li.is_consumable || '|' || li.is_active
           from gear.library_item li join forge.type t on t.id = li.type_id where li.key = 'test_lantern'),
  'TEST Lantern|lantern|310|false|true', 'it is saved trimmed, with its type, weight and consumable, and active');
select is(gear.admin_add_library_item('TEST fuel', 'stove', 230.5, true), 'test_fuel', 'a consumable with a weight that isn''t whole');
select tests.clear_authentication();
select tests.authenticate_as(:'pat'::uuid);
select is((select name from gear.library_item where key = 'test_lantern'), 'TEST Lantern', 'anyone signed in reads the new item');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select is((select array_agg(key order by key collate "C") from gear.admin_list_library_items() where key like 'test\_%'),
  array['test_fuel', 'test_lantern'], 'the admin list has the new items');

-- 31 to 41: what adding refuses.
select throws_ok($$select gear.admin_add_library_item('test LANTERN', 'lantern', 300, false)$$, '23505', 'there is already a library item named test LANTERN',
  'a name taken in another case');
select throws_ok($$select gear.admin_add_library_item('TEST lantern!', 'lantern', 300, false)$$, '23505', 'there is already a library item with the key test_lantern: TEST Lantern',
  'a key taken by another name');
select throws_ok($$select gear.admin_add_library_item('   ', 'lantern', 300, false)$$, '22023', null, 'a blank name');
select throws_ok(format($$select gear.admin_add_library_item(%L, 'lantern', 300, false)$$, 'TEST ' || repeat('x', 56)), '22023', null,
  'a name of 61 characters');
select throws_ok($$select gear.admin_add_library_item('2 person tent', 'tent', 300, false)$$, '22023', null, 'a name that doesn''t start with a letter');
select throws_ok($$select gear.admin_add_library_item('TEST thing', 'no_such_type', 300, false)$$, '22023', null, 'an unknown type');
select throws_ok($$select gear.admin_add_library_item('TEST thing', 'tent', 0, false)$$, '22023', null, 'a weight of 0');
select throws_ok($$select gear.admin_add_library_item('TEST thing', 'tent', 1000000.1, false)$$, '22023', null, 'a weight over 1,000,000 g');
select throws_ok($$select gear.admin_add_library_item('TEST thing', 'tent', null, false)$$, '22023', null, 'no weight');
select throws_ok($$select gear.admin_add_library_item('TEST thing', 'tent', 300, null)$$, '22023', null, 'no consumable');
select is((select count(*)::int from gear.library_item where name like 'TEST thing%' or key like '%person_tent'), 0, 'and nothing refused was saved');

-- 42 to 44: Pat's gear from the new item, in a kit, shows its typical weight.
select tests.clear_authentication();
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item_with_location('TEST Pat lantern', 'lantern', '{}', null, null, 'test_lantern') as pat_lantern \gset
insert into forge.collection (collection_type_id, name) select id, 'TEST Pat kit' from forge.collection_type where key = 'kit' returning id as pat_kit \gset
insert into forge.item_collection (item_id, collection_id, quantity) values (:pat_lantern, :pat_kit, 1);
select is((select weight_g || '|' || is_typical_weight from gear.list_contents(:pat_kit)), '310|true', 'Pat''s lantern counts the typical weight');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select is((select gear_count || ',' || kit_count from gear.admin_list_library_items() where key = 'test_lantern'), '1,0',
  'the admin list counts Pat''s gear, without saying whose');
select is((select count(*)::int from gear.admin_list_library_items()), (select count(*)::int from gear.library_item), 'the admin list has every item');

-- 45 to 52: changing an item.
select lives_ok($$select gear.admin_update_library_item('test_lantern', 'TEST Camp lantern', 'lantern', 280, false)$$, 'an admin changes the name and weight');
select is((select key || '|' || name || '|' || weight_g from gear.library_item where name = 'TEST Camp lantern'), 'test_lantern|TEST Camp lantern|280',
  'the key stays when the name changes');
select tests.clear_authentication();
select tests.authenticate_as(:'pat'::uuid);
select is((select weight_g::text || '|' || item_name from gear.list_contents(:pat_kit)), '280|TEST Pat lantern',
  'Pat''s gear shows the new typical weight, and keeps its own name');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select lives_ok($$select gear.admin_update_library_item('test_lantern', 'TEST camp lantern', 'lantern', 1000000, false)$$,
  'the same name in another case is no clash with itself, and 1,000,000 g is allowed');
select throws_ok($$select gear.admin_update_library_item('test_lantern', 'headlamp', 'lantern', 280, false)$$, '23505', null, 'a name another item has');
select throws_ok($$select gear.admin_update_library_item('no_such_item', 'TEST x', 'lantern', 280, false)$$, '22023', null, 'an unknown item');
select throws_ok($$select gear.admin_update_library_item('test_lantern', 'TEST x', 'lantern', -1, false)$$, '22023', null, 'a weight under 0');
select lives_ok($$select gear.admin_update_library_item('test_lantern', 'TEST Lantern', 'lantern', 310, false)$$, 'and back');

-- 53 to 59: retiring and restoring an item.
select lives_ok($$select gear.admin_set_library_item_active('test_lantern', false)$$, 'an admin retires an item');
select is((select is_active from gear.library_item where key = 'test_lantern'), false, 'it is retired');
select tests.clear_authentication();
select tests.authenticate_as(:'pat'::uuid);
select is((select weight_g::text from gear.list_contents(:pat_kit)), '310', 'gear that came from it keeps its typical weight');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select throws_ok($$select gear.admin_add_library_item('TEST lantern?', 'lantern', 300, false)$$, '23505',
  'there is already a retired library item with the key test_lantern: TEST Lantern (restore it instead)', 'a key a retired item has says to restore it');
select throws_ok($$select gear.admin_set_library_item_active('no_such_item', false)$$, '22023', null, 'an unknown item can''t be retired');
select throws_ok($$select gear.admin_set_library_item_active('test_lantern', null)$$, '22023', null, 'nor set to null');
select lives_ok($$select gear.admin_set_library_item_active('test_lantern', true)$$, 'and restored');

-- 60 to 65: adding a ready-made kit.
select is(gear.admin_add_kit_template(' TEST Lake kit ', ' For the lake. ', 'Camping', false), 'test_lake_kit', 'adding a kit returns its key');
select is((select name || '|' || description || '|' || group_name || '|' || is_always_separate || '|' || is_active from gear.kit_template where key = 'test_lake_kit'),
  'TEST Lake kit|For the lake.|Camping|false|true', 'it is saved trimmed and active');
select is((pg_temp.kit_order())[1:6], array['backpacking', 'day_hike', 'car_camping', 'rv', 'test_lake_kit', 'kayak_float'],
  'it goes last in its group, before the next group');
select is(gear.admin_add_kit_template('TEST Ice kit', 'For the ice.', 'TEST Winter', true), 'test_ice_kit', 'a kit in a new group');
select is((pg_temp.kit_order())[array_length(pg_temp.kit_order(), 1)], 'test_ice_kit', 'a new group goes last of all');
select is(pg_temp.entries('test_lake_kit'), null, 'a new kit holds nothing');

-- 66 to 73: what adding a kit refuses.
select throws_ok($$select gear.admin_add_kit_template('test LAKE KIT', 'x', 'Camping', false)$$, '23505', null, 'a kit name taken in another case');
select throws_ok($$select gear.admin_add_kit_template('TEST lake-kit', 'x', 'Camping', false)$$, '23505', 'there is already a ready-made kit with the key test_lake_kit: TEST Lake kit',
  'a kit key taken by another name');
select throws_ok($$select gear.admin_add_kit_template('TEST kit', ' ', 'Camping', false)$$, '22023', null, 'a blank description');
select throws_ok(format($$select gear.admin_add_kit_template('TEST kit', %L, 'Camping', false)$$, repeat('x', 301)), '22023', null,
  'a description of 301 characters');
select throws_ok($$select gear.admin_add_kit_template('TEST kit', 'x', '', false)$$, '22023', null, 'a blank group');
select throws_ok(format($$select gear.admin_add_kit_template('TEST kit', 'x', %L, false)$$, repeat('g', 41)), '22023', null, 'a group of 41 characters');
select throws_ok($$select gear.admin_add_kit_template('TEST kit', 'x', 'Camping', null)$$, '22023', null, 'no always-separate');
select is((select count(*)::int from gear.kit_template where key = 'test_kit'), 0, 'and nothing refused was saved');

-- 74 to 83: changing, moving and retiring a kit.
select lives_ok($$select gear.admin_update_kit_template('test_lake_kit', 'TEST Pond kit', 'For the pond.', 'Hiking', true)$$, 'an admin changes a kit');
select is((select key || '|' || name || '|' || description || '|' || is_always_separate from gear.kit_template where name = 'TEST Pond kit'),
  'test_lake_kit|TEST Pond kit|For the pond.|true', 'the key stays');
select is((select (array_agg(k.key order by k.sort_order, k.id))[count(*)::int] from gear.kit_template k where k.group_name = 'Hiking'), 'test_lake_kit',
  'moved to another group, it goes last there');
select throws_ok($$select gear.admin_update_kit_template('test_lake_kit', 'day HIKE kit', 'x', 'Hiking', false)$$, '23505', null, 'a name another kit has');
select lives_ok($$select gear.admin_update_kit_template(k.key, k.name, k.description, 'Camping', k.is_always_separate) from gear.kit_template k where k.key = 'backpacking'$$,
  'an admin moves an older kit to another group');
select is((select (array_agg(k.key order by k.sort_order, k.id))[count(*)::int] from gear.kit_template k where k.group_name = 'Camping'), 'backpacking',
  'it goes last there too, whatever its id');
select sort_order as car_sort from gear.kit_template where key = 'car_camping' \gset
select lives_ok($$select gear.admin_update_kit_template(k.key, k.name, 'TEST changed.', k.group_name, k.is_always_separate) from gear.kit_template k where k.key = 'car_camping'$$,
  'an admin changes a kit that isn''t last in its group, and keeps the group');
select is((select sort_order from gear.kit_template where key = 'car_camping'), :car_sort, 'it keeps its place');
select lives_ok($$select gear.admin_set_kit_template_active('test_ice_kit', false)$$, 'an admin retires a kit');
select throws_ok($$select gear.admin_add_kit_template('TEST ice-kit', 'x', 'Hiking', false)$$, '23505',
  'there is already a retired ready-made kit with the key test_ice_kit: TEST Ice kit (restore it instead)', 'a key a retired kit has says to restore it');

-- 84 to 95: what a kit holds.
select lives_ok($$select gear.admin_add_kit_entry('test_lake_kit', 'test_lantern', 1, false)$$, 'an admin adds an item to a kit');
select lives_ok($$select gear.admin_add_kit_entry('test_lake_kit', 'headlamp', 2, true)$$, 'and another, worn');
select lives_ok($$select gear.admin_add_kit_entry('test_lake_kit', 'test_fuel', 3, false)$$, 'and a third');
select is(pg_temp.entries('test_lake_kit'), 'test_lanternx1,headlampx2w,test_fuelx3', 'they go in in order, with their quantity and worn');
select throws_ok($$select gear.admin_add_kit_entry('test_lake_kit', 'headlamp', 1, false)$$, '23505', null, 'an item already in the kit');
select throws_ok($$select gear.admin_add_kit_entry('test_lake_kit', 'whistle', 0, false)$$, '22023', null, 'a quantity of 0');
select throws_ok($$select gear.admin_add_kit_entry('test_lake_kit', 'whistle', 100, false)$$, '22023', null, 'a quantity of 100');
select throws_ok($$select gear.admin_add_kit_entry('test_lake_kit', 'whistle', 1, null)$$, '22023', null, 'no worn');
select throws_ok($$select gear.admin_add_kit_entry('no_such_kit', 'whistle', 1, false)$$, '22023', null, 'an unknown kit');
select lives_ok($$select gear.admin_set_library_item_active('test_fuel', false)$$, '(the fuel is retired)');
select throws_ok($$select gear.admin_add_kit_entry('day_hike', 'test_fuel', 1, false)$$, '22023', 'TEST fuel is retired, so it can''t go into a kit',
  'a retired item');
select lives_ok($$select gear.admin_update_kit_entry('test_lake_kit', 'test_fuel', 4, true)$$, 'a retired item''s entry can still be changed');

-- 96 to 105: changing, moving and removing entries.
select lives_ok($$select gear.admin_move_kit_entry('test_lake_kit', 'test_fuel', true)$$, 'an admin moves an entry up');
select is(pg_temp.entries('test_lake_kit'), 'test_lanternx1,test_fuelx4w,headlampx2w', 'it swaps with the one above');
select lives_ok($$select gear.admin_move_kit_entry('test_lake_kit', 'test_lantern', true); select gear.admin_move_kit_entry('test_lake_kit', 'headlamp', false)$$,
  'moving the first up or the last down');
select is(pg_temp.entries('test_lake_kit'), 'test_lanternx1,test_fuelx4w,headlampx2w', 'changes nothing');
select lives_ok($$select gear.admin_remove_kit_entry('test_lake_kit', 'test_fuel')$$, 'an admin removes an entry');
select is(pg_temp.entries('test_lake_kit') || '|' || (select count(*) from gear.library_item where key = 'test_fuel'), 'test_lanternx1,headlampx2w|1',
  'the entry goes, and the item stays in the library');
select throws_ok($$select gear.admin_remove_kit_entry('test_lake_kit', 'test_fuel')$$, '22023', null, 'an item not in the kit');
select throws_ok($$select gear.admin_update_kit_entry('test_lake_kit', 'test_fuel', 1, false)$$, '22023', 'that library item is not in this kit',
  'nor changed');
select lives_ok($$select gear.admin_move_kit_entry('test_lake_kit', 'headlamp', true)$$, 'an admin moves an entry up after one was removed');
select is(pg_temp.entries('test_lake_kit'), 'headlampx2w,test_lanternx1', 'it swaps with the one above, across the gap');

-- 106: no admin call changed the small kits inside kits.
select is(pg_temp.small_kits(), :'small_before', 'the small kits inside kits are as they were');
select tests.clear_authentication();

-- 107 and 108: two admins racing for one name: the indexes refuse the second, whatever its case.
select throws_ok($$insert into gear.library_item (key, name, type_id, weight_g) select 'test_other_key', '  test lantern ', id, 1 from forge.type where key = 'tent'$$,
  '23505', null, 'the unique index refuses a name another item has in any case');
select throws_ok($$insert into gear.kit_template (key, name, description, group_name) values ('test_other_kit', '  DAY hike KIT ', 'x', 'Hiking')$$,
  '23505', null, 'and one another ready-made kit has');

select * from finish();
rollback;
