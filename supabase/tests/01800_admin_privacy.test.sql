-- v1.1 (spec 2026-11-21, sections 2, 3 and 7): every admin function refuses
-- non-admins and anon, and no admin function returns any item, kit or trip
-- name. The privacy check is made twice: on the result columns each function
-- declares (an added column fails it), and on the rows themselves, with
-- names planted in Pat's gear, kit and trip.
-- v1.10 (spec 2026-12-20): thirteen more admin functions, for the library and
-- Start over. Tests 1 and 24 list them too; 02800 and 02900 test their
-- refusals. They return library rows (product data that names nobody's
-- gear), counts, keys, the caller's own household id and nothing.
-- v1.16 (spec 2026-12-28): admin_waiting_people, the people who stopped at
-- the invite. It returns who they are and three dates.
begin;
select plan(28);

select tests.create_user('ap-ada@example.test') as ada \gset
select tests.create_user('ap-pat@example.test') as pat \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid);

-- The admin functions this file covers are exactly the ones that exist.
select is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'gear'::regnamespace and p.proname like 'admin\_%'),
  array['admin_add_kit_entry', 'admin_add_kit_template', 'admin_add_library_item', 'admin_add_type',
        'admin_check_start_over', 'admin_create_invite', 'admin_list_invites', 'admin_list_library_items', 'admin_list_types',
        'admin_move_kit_entry', 'admin_remove_kit_entry', 'admin_rename_type', 'admin_report', 'admin_revoke_invite',
        'admin_set_admin', 'admin_set_kit_template_active', 'admin_set_library_item_active', 'admin_set_suspended',
        'admin_start_over', 'admin_update_kit_entry', 'admin_update_kit_template', 'admin_update_library_item',
        'admin_users', 'admin_waiting_people'],
  'the admin functions are the eleven this file tests and the thirteen 02800 and 02900 test');

-- Each refuses a signed-in non-admin.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_add_type('Test refused')$$, '42501', null, 'non-admin: admin_add_type');
select throws_ok($$select gear.admin_create_invite('TEST refused')$$, '42501', null, 'non-admin: admin_create_invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'non-admin: admin_list_invites');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'non-admin: admin_list_types');
select throws_ok($$select gear.admin_rename_type('tent', 'Test refused')$$, '42501', null, 'non-admin: admin_rename_type');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'non-admin: admin_report');
select throws_ok($$select gear.admin_revoke_invite(1)$$, '42501', null, 'non-admin: admin_revoke_invite');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'non-admin: admin_set_admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'ada'), '42501', null, 'non-admin: admin_set_suspended');
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'non-admin: admin_users');
select throws_ok($$select * from gear.admin_waiting_people()$$, '42501', null, 'non-admin: admin_waiting_people');
select tests.clear_authentication();

-- And anon.
select tests.authenticate_as_anon();
select throws_ok($$select gear.admin_add_type('Test refused')$$, '42501', null, 'anon: admin_add_type');
select throws_ok($$select gear.admin_create_invite('TEST refused')$$, '42501', null, 'anon: admin_create_invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'anon: admin_list_invites');
select throws_ok($$select * from gear.admin_list_types()$$, '42501', null, 'anon: admin_list_types');
select throws_ok($$select gear.admin_rename_type('tent', 'Test refused')$$, '42501', null, 'anon: admin_rename_type');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'anon: admin_report');
select throws_ok($$select gear.admin_revoke_invite(1)$$, '42501', null, 'anon: admin_revoke_invite');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'anon: admin_set_admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'pat'), '42501', null, 'anon: admin_set_suspended');
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'anon: admin_users');
select throws_ok($$select * from gear.admin_waiting_people()$$, '42501', null, 'anon: admin_waiting_people');
select tests.clear_authentication();

-- Privacy, on the declared result columns: only these, for every admin function.
select is(
  (select array_agg(p.proname || ': ' || pg_catalog.pg_get_function_result(p.oid) order by p.proname collate "C")
   from pg_catalog.pg_proc p where p.pronamespace = 'gear'::regnamespace and p.proname like 'admin\_%'),
  array[
    'admin_add_kit_entry: void',
    'admin_add_kit_template: text',
    'admin_add_library_item: text',
    'admin_add_type: text',
    'admin_check_start_over: integer',
    'admin_create_invite: text',
    'admin_list_invites: TABLE(invite_id integer, code text, note text, status text, created_at timestamp with time zone, created_by_name text, used_at timestamp with time zone, used_by_email text, revoked_at timestamp with time zone)',
    'admin_list_library_items: TABLE(key text, name text, type_key text, weight_g numeric, is_consumable boolean, is_active boolean, kit_count integer, gear_count integer)',
    'admin_list_types: TABLE(key text, name text, item_count integer)',
    'admin_move_kit_entry: void',
    'admin_remove_kit_entry: void',
    'admin_rename_type: void',
    'admin_report: TABLE(gear_user_count integer, active_7_day_count integer, active_30_day_count integer, suspended_count integer, admin_count integer, invite_pending_count integer, invite_used_count integer, item_count integer, kit_count integer, trip_count integer)',
    'admin_revoke_invite: void',
    'admin_set_admin: void',
    'admin_set_kit_template_active: void',
    'admin_set_library_item_active: void',
    'admin_set_suspended: void',
    'admin_start_over: void',
    'admin_update_kit_entry: void',
    'admin_update_kit_template: void',
    'admin_update_library_item: void',
    'admin_users: TABLE(profile_id uuid, email text, display_name text, is_admin boolean, is_suspended boolean, created_at timestamp with time zone, last_sign_in_at timestamp with time zone, item_count integer, kit_count integer, trip_count integer, last_change_at timestamp with time zone)',
    'admin_waiting_people: TABLE(profile_id uuid, email text, display_name text, signed_up_at timestamp with time zone, first_opened_at timestamp with time zone, last_sign_in_at timestamp with time zone)'
  ],
  'admin functions return only counts, dates, flags, emails, display names, invites, type names and library rows: no item, kit or trip name');

-- Privacy, on the rows: Pat's names never come back.
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
insert into forge.item (name) values ('TEST secret-item-name');
insert into forge.collection (collection_type_id, name)
select t.id, 'TEST secret-' || t.key || '-name' from forge.collection_type t where t.key in ('kit', 'trip');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_create_invite('TEST note');
select is((select count(*) from gear.admin_users() a where pg_catalog.row_to_json(a)::text like '%secret-%'), 0::bigint,
  'the user list holds no item, kit or trip name');
select is((select count(*) from gear.admin_report() a where pg_catalog.row_to_json(a)::text like '%secret-%'), 0::bigint,
  'nor does the report');
select is(
  (select count(*) from gear.admin_list_invites() a where pg_catalog.row_to_json(a)::text like '%secret-%')
  + (select count(*) from gear.admin_list_types() a where pg_catalog.row_to_json(a)::text like '%secret-%'),
  0::bigint, 'nor do the invite and type lists');
select is((select item_count || ',' || kit_count || ',' || trip_count from gear.admin_users() where profile_id = :'pat'::uuid),
  '1,1,1', 'while the counts do see Pat''s rows');
select tests.clear_authentication();

select * from finish();
rollback;
