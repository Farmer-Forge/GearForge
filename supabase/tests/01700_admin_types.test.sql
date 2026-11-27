-- v1.1 (spec 2026-11-21, sections 3, 4 and 7): an admin adds and renames
-- gear types. Ada is an app admin; Pat is not. v1.3 (spec 2026-11-27): a new
-- type also gets the purchase and condition fields.
begin;
select plan(17);

select tests.create_user('at-ada@example.test') as ada \gset
select tests.create_user('at-pat@example.test') as pat \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid);

select tests.authenticate_as(:'ada'::uuid);
select is(gear.admin_add_type('  Test Bear canister '), 'test_bear_canister', 'the key comes from the name');
select tests.clear_authentication();
select is((select name from forge.type where key = 'test_bear_canister'), 'Test Bear canister', 'the name is kept, trimmed');
select is(
  (select string_agg(tr.key || ':' || tt.is_required, ',' order by tt.sort_order)
   from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id
   where ty.key = 'test_bear_canister'),
  'weight:false,brand:false,model:false,consumable:false,purchase_date:false,purchase_price:false,vendor:false,serial_number:false,warranty_until:false,condition:false,manual_url:false',
  'a new type offers the standard four fields, then the purchase and condition fields, in order, none required');

select tests.authenticate_as(:'ada'::uuid);
select is(gear.admin_add_type('Test Bear-Canister 2!'), 'test_bear_canister_2', 'other characters become one underscore');
select throws_ok($$select gear.admin_add_type('test bear canister')$$, '23505', null, 'a name that gives a key already taken is refused');
select throws_ok($$select gear.admin_add_type('   ')$$, '22023', null, 'a blank name is refused');
select throws_ok($$select gear.admin_add_type('2 Test')$$, '22023', null, 'a name must start with a letter');
select lives_ok($$select gear.admin_rename_type('test_bear_canister', 'Test Bear can')$$, 'an admin renames a type');
select tests.clear_authentication();
select is((select key || ',' || name from forge.type where name = 'Test Bear can'), 'test_bear_canister,Test Bear can',
  'rename changes the name and keeps the key');

-- Items keep their type through a rename, and the list counts them.
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST canister', 'test_bear_canister', '{"weight": 700}');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_rename_type('test_bear_canister', 'Test Bear canister');
select is((select name || ',' || item_count from gear.admin_list_types() where key = 'test_bear_canister'),
  'Test Bear canister,1', 'the type list shows each type''s name and how many items have it');
select is((select count(*) from gear.admin_list_types()), (select count(*) from forge.type),
  'and lists every type');
select throws_ok($$select gear.admin_rename_type('test_no_such_type', 'Nothing')$$, '22023', null, 'renaming an unknown type is refused');
select throws_ok($$select gear.admin_rename_type('test_bear_canister', '')$$, '22023', null, 'renaming to a blank name is refused');
select tests.clear_authentication();

-- Only admins.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_add_type('Test sneaky')$$, '42501', null, 'a non-admin cannot add a type');
select throws_ok($$select gear.admin_rename_type('tent', 'Test sneaky')$$, '42501', null, 'a non-admin cannot rename a type');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'a non-admin cannot list type counts');
select tests.clear_authentication();
select is((select name from forge.type where key = 'tent'), 'Tent', 'and the type is unchanged');

select * from finish();
rollback;
