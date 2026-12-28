-- Error messages call the app Gear, not GearForge (20261228000100). Ada is the
-- admin; Sue is an admin whose access is paused (set directly: an admin can't
-- be suspended through the app); Pat hasn't set up Gear; Nia never opened it.
begin;
select plan(15);

select tests.create_user('ge-ada@example.test') as ada \gset
select tests.create_user('ge-sue@example.test') as sue \gset
select tests.create_user('ge-pat@example.test') as pat \gset
select tests.create_user('ge-nia@example.test') as nia \gset
update public.profile set is_admin = true where id in (:'ada'::uuid, :'sue'::uuid);
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'sue'::uuid);
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;

-- 1: no function in Gear's schemas says GearForge.
select is_empty($$
  select p.oid::regprocedure from pg_catalog.pg_proc p
  where p.pronamespace in ('gear'::regnamespace, 'forge'::regnamespace, 'forge_private'::regnamespace) and p.prosrc like '%GearForge%'
$$, 'no function says GearForge');

-- 2 to 4: somebody who hasn't set up Gear.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.redeem_invite('')$$, '42501', 'Gear is invite-only during the beta', 'setup without an invite');
select throws_ok($$select gear.redeem_invite('AAAAAAAAAAAAAAAAAAAAAA')$$, '42501', 'Gear is invite-only during the beta', 'setup with a bad invite');
select throws_ok($$select gear.save_location('TEST Shed')$$, '42501', 'finish setting up Gear first (during the beta it needs an invite)', 'save_location before setup');
select tests.clear_authentication();

-- 5 to 14: somebody whose access is paused.
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select gear.save_location('TEST Shed')$$, '42501', 'your access to Gear is paused', 'paused: save_location');
select throws_ok($$select gear.admin_create_invite('TEST note')$$, '42501', 'your access to Gear is paused', 'paused: admin_create_invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', 'your access to Gear is paused', 'paused: admin_list_invites');
select throws_ok($$select gear.admin_revoke_invite(1)$$, '42501', 'your access to Gear is paused', 'paused: admin_revoke_invite');
select throws_ok($$select * from gear.admin_users()$$, '42501', 'your access to Gear is paused', 'paused: admin_users');
select throws_ok($$select * from gear.admin_report()$$, '42501', 'your access to Gear is paused', 'paused: admin_report');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', 'your access to Gear is paused', 'paused: admin_set_admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'pat'), '42501', 'your access to Gear is paused', 'paused: admin_set_suspended');
select throws_ok($$select gear.admin_add_type('TEST Type')$$, '42501', 'your access to Gear is paused', 'paused: admin_add_type');
select throws_ok($$select gear.admin_rename_type('tent', 'TEST Tent')$$, '42501', 'your access to Gear is paused', 'paused: admin_rename_type');
select tests.clear_authentication();

-- 15: suspending somebody who never opened Gear.
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'nia'), '22023', format('person %s doesn''t use Gear', :'nia'), 'suspending somebody who doesn''t use Gear');
select tests.clear_authentication();

select * from finish();
rollback;
