-- v1.1 (spec 2026-11-21, sections 3, 4, 6 and 7): the user list, the report,
-- the admin flag with its self and last-admin guards, suspend (never of an
-- admin: decisions file, D25), and the gear functions refusing anyone who
-- never finished setup (D26).
-- Fixture: Ada is an app admin. Pat uses GearForge (3 items, one archived;
-- a kit; a trip) and signed in yesterday. Sam uses GearForge with nothing in
-- it and signed in 20 days ago. Lee has a login but never set up GearForge.
-- The report is compared before and after the fixture, so the seed's rows
-- don't matter.
begin;
select plan(39);

select tests.create_user('au-ada@example.test') as ada \gset
update public.profile set is_admin = true, display_name = 'TEST Ada' where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);

select tests.authenticate_as(:'ada'::uuid);
create temporary table report_before as select * from gear.admin_report();
select tests.clear_authentication();

select tests.create_user('au-pat@example.test') as pat \gset
select tests.create_user('au-sam@example.test') as sam \gset
select tests.create_user('au-lee@example.test') as lee \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid);
update auth.users set last_sign_in_at = now() - interval '1 day' where id = :'pat'::uuid;
update auth.users set last_sign_in_at = now() - interval '20 days' where id = :'sam'::uuid;
insert into gear.invite (code, note) values ('TESTpendingAAAAAAAAAAA', 'TEST pending'), ('TESTusedAAAAAAAAAAAAAA', 'TEST used');
update gear.invite set used_by = :'sam'::uuid, used_at = now() where code = 'TESTusedAAAAAAAAAAAAAA';

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
insert into forge.item (name) values ('TEST a'), ('TEST b');
insert into forge.item (name, is_active) values ('TEST c', false);
insert into forge.collection (collection_type_id, name)
select t.id, 'TEST ' || t.key from forge.collection_type t where t.key in ('kit', 'trip');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();

-- The user list.
select tests.authenticate_as(:'ada'::uuid);
select results_eq(
  format($$select email, is_admin, is_suspended, item_count, kit_count, trip_count, last_change_at is not null
           from gear.admin_users() where profile_id in (%L, %L, %L, %L) order by email collate "C"$$,
         :'ada', :'pat', :'sam', :'lee'),
  $$values ('au-ada@example.test'::text, true, false, 0, 0, 0, false),
           ('au-pat@example.test', false, false, 3, 1, 1, true),
           ('au-sam@example.test', false, false, 0, 0, 0, false)$$,
  'everyone who uses GearForge is listed with their flags and counts (archived items count), and Lee, who never set up, isn''t');
select is((select display_name from gear.admin_users() where profile_id = :'ada'::uuid), 'TEST Ada',
  'the list shows the display name');
select is((select last_sign_in_at from gear.admin_users() where profile_id = :'sam'::uuid), now() - interval '20 days',
  'and the last sign-in from Auth');
-- The report: before and after the fixture.
select results_eq(
  $$select r.gear_user_count - b.gear_user_count, r.active_7_day_count - b.active_7_day_count,
           r.active_30_day_count - b.active_30_day_count, r.suspended_count - b.suspended_count,
           r.admin_count - b.admin_count,
           r.invite_pending_count - b.invite_pending_count, r.invite_used_count - b.invite_used_count,
           r.item_count - b.item_count, r.kit_count - b.kit_count, r.trip_count - b.trip_count
    from gear.admin_report() r, report_before b$$,
  $$values (2, 1, 2, 0, 0, 1, 1, 3, 1, 1)$$,
  'the report adds up the fixture: people, activity, invites, items, kits and trips');
select tests.clear_authentication();

-- Only admins.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'a non-admin cannot list users');
select throws_ok($$select * from gear.admin_report()$$, '42501', null, 'a non-admin cannot read the report');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), '42501', null, 'a non-admin cannot make themselves admin');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'sam'), '42501', null, 'a non-admin cannot suspend anyone');
select throws_ok(format($$update public.profile set is_admin = true where id = %L$$, :'pat'), '42501', null,
  'and the admin flag still cannot be set through the API');
select tests.clear_authentication();

-- Make admin, remove admin, and the guards.
select tests.authenticate_as(:'ada'::uuid);
select lives_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), 'an admin makes someone an admin');
select tests.clear_authentication();
select is((select is_admin from public.profile where id = :'pat'::uuid), true, 'and they are one');
select tests.authenticate_as(:'pat'::uuid);
select lives_ok($$select * from gear.admin_users()$$, 'a new admin can use the admin functions');
select throws_ok(format($$select gear.admin_set_admin(%L, false)$$, :'pat'), '42501', null,
  'an admin cannot remove their own admin flag');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, gen_random_uuid()), '22023', null,
  'making an unknown person admin is refused');
select lives_ok(format($$select gear.admin_set_admin(%L, false)$$, :'pat'), 'an admin removes another admin');
select tests.clear_authentication();
select is((select is_admin from public.profile where id = :'pat'::uuid), false, 'and they are no longer one');
-- Ada becomes the only admin in the project (rolled back with the test).
update public.profile set is_admin = false where is_admin and id <> :'ada'::uuid;
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$select gear.admin_set_admin(%L, false)$$, :'ada'), '23514', null, 'the last admin cannot be removed');
select tests.clear_authentication();
select is((select is_admin from public.profile where id = :'ada'::uuid), true, 'and stays an admin');

-- Suspend.
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'ada'), '42501', null, 'an admin cannot suspend themselves');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'lee'), '22023', null,
  'someone who doesn''t use GearForge cannot be suspended');
select lives_ok(format($$select gear.admin_set_admin(%L, true)$$, :'pat'), 'an admin makes Pat an admin again');
select throws_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'pat'), '23514', null,
  'an admin can''t be suspended (remove their admin flag first)');
select lives_ok(format($$select gear.admin_set_admin(%L, false)$$, :'pat'), 'and with the flag removed');
select lives_ok(format($$select gear.admin_set_suspended(%L, true)$$, :'sam'), 'an admin suspends someone');
select throws_ok(format($$select gear.admin_set_admin(%L, true)$$, :'sam'), '23514', null,
  'a suspended person can''t be made an admin');
select is((select is_suspended from gear.admin_users() where profile_id = :'sam'::uuid), true, 'the list shows them suspended');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select is(gear.is_caller_suspended(), true, 'a suspended person can see that they are');
select throws_ok($$select gear.save_item('TEST blocked', 'tent')$$, '42501', null, 'a suspended person cannot save an item');
select throws_ok($$select * from gear.list_contents(1)$$, '42501', null, 'or read a list');
select throws_ok($$select * from gear.list_weight(1)$$, '42501', null, 'or a list''s weights');
select throws_ok($$update gear.profile_setting set is_suspended = false$$, '42501', null, 'and cannot unsuspend themselves');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select lives_ok(format($$select gear.admin_set_suspended(%L, false)$$, :'sam'), 'an admin unsuspends them');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select lives_ok($$select gear.save_item('TEST unblocked', 'tent')$$, 'and they can save items again');
select tests.clear_authentication();

-- Someone both suspended and admin (only the owner can make that, by hand)
-- is still refused by the admin functions.
update public.profile set is_admin = true where id = :'sam'::uuid;
update gear.profile_setting set is_suspended = true where profile_id = :'sam'::uuid;
select tests.authenticate_as(:'sam'::uuid);
select throws_ok($$select * from gear.admin_users()$$, '42501', null, 'a suspended admin cannot use the admin functions');
select tests.clear_authentication();

-- Never set up (no settings row, so never invited): refused too (D26).
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select is(gear.is_caller_set_up(), false, 'Lee has not finished setup');
select throws_ok($$select gear.save_item('TEST uninvited', 'tent')$$, '42501', null, 'someone never set up cannot save an item');
select throws_ok($$select * from gear.list_contents(1)$$, '42501', null, 'or read a list');
select throws_ok($$select * from gear.list_weight(1)$$, '42501', null, 'or a list''s weights');
select tests.clear_authentication();

-- A household two GearForge users share is counted once in the totals.
-- Mo and Jo share Mo's household (the owner adds Jo, as sharing will).
select tests.create_user('au-mo@example.test') as mo \gset
select tests.create_user('au-jo@example.test') as jo \gset
insert into gear.profile_setting (profile_id) values (:'mo'::uuid);
select tests.authenticate_as(:'ada'::uuid);
create temporary table shared_before as select * from gear.admin_report();
select tests.clear_authentication();
insert into gear.profile_setting (profile_id) values (:'jo'::uuid);
select tests.authenticate_as(:'mo'::uuid);
select forge.ensure_profile() as mo_household \gset
insert into forge.item (name) values ('TEST shared a'), ('TEST shared b');
insert into forge.collection (collection_type_id, name)
select t.id, 'TEST shared ' || t.key from forge.collection_type t where t.key in ('kit', 'trip');
select tests.clear_authentication();
insert into forge.household_member (household_id, profile_id, role) values (:mo_household, :'jo'::uuid, 'member');
select tests.authenticate_as(:'ada'::uuid);
select results_eq(
  $$select r.gear_user_count - b.gear_user_count, r.item_count - b.item_count, r.kit_count - b.kit_count,
           r.trip_count - b.trip_count
    from gear.admin_report() r, shared_before b$$,
  $$values (1, 2, 1, 1)$$,
  'a household two people share counts its items, kits and trips once in the totals');
select tests.clear_authentication();

select * from finish();
rollback;
