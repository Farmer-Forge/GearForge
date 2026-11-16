-- Households: last owner, account deletion, default household.
-- Rules are exercised as the connecting role (no RLS), so this file tests the
-- triggers themselves; the API-level attacks are in the access tests.
begin;
select plan(25);

select has_table('forge', 'household', 'forge.household exists');
select has_table('forge', 'household_member', 'forge.household_member exists');
select has_table('forge', 'profile_setting', 'forge.profile_setting exists');

select tests.create_user('h-olive@example.test') as olive \gset
select tests.create_user('h-adam@example.test') as adam \gset
select tests.create_user('h-mia@example.test') as mia \gset
select tests.create_user('h-solo@example.test') as solo \gset
select tests.create_user('h-ann@example.test') as ann \gset
select tests.create_user('h-neo@example.test') as neo \gset

insert into forge.household (name) values ('Shared') returning id as shared \gset
insert into forge.household_member (household_id, profile_id, role, joined_at) values
  (:shared, :'olive', 'owner', now() - interval '3 days'),
  (:shared, :'mia', 'member', now() - interval '2 days'),
  (:shared, :'adam', 'admin', now() - interval '1 day'),
  (:shared, :'ann', 'admin', now() - interval '12 hours'),
  (:shared, :'neo', 'member', now() - interval '1 hour');

-- Last owner.
select throws_ok(format($$delete from forge.household_member where household_id = %s and profile_id = %L$$, :shared, :'olive'),
  '23514', null, 'the last owner cannot be removed');
select throws_ok(format($$update forge.household_member set role = 'admin' where household_id = %s and profile_id = %L$$, :shared, :'olive'),
  '23514', null, 'the last owner cannot be demoted');
update forge.household_member set role = 'owner' where household_id = :shared and profile_id = :'adam'::uuid;
select throws_ok(format($$delete from forge.household_member where household_id = %s and role = 'owner'$$, :shared),
  '23514', null, 'removing every owner in one statement is rejected');
select lives_ok(format($$update forge.household_member set role = 'admin' where household_id = %s and profile_id = %L$$, :shared, :'adam'),
  'an owner can be demoted while another owner remains');
select lives_ok(format($$delete from forge.household_member where household_id = %s and profile_id = %L$$, :shared, :'mia'),
  'a member who is not an owner can be removed');
insert into forge.household_member (household_id, profile_id, role, joined_at)
  values (:shared, :'mia', 'member', now() - interval '2 days');

-- Deleting a household succeeds, even though it removes its last owner.
insert into forge.household (name) values ('Doomed') returning id as doomed \gset
insert into forge.household_member (household_id, profile_id, role) values (:doomed, :'olive', 'owner'), (:doomed, :'mia', 'member');
select lives_ok(format($$delete from forge.household where id = %s$$, :doomed), 'deleting a household succeeds');
select is((select count(*) from forge.household_member where household_id = :doomed), 0::bigint, 'its memberships go with it');

-- Account deletion: the shared household promotes its oldest admin.
select tests.authenticate_as(:'olive'::uuid);
select forge.create_household('Olive solo') as olive_solo \gset
select tests.clear_authentication();
select is((select created_by from forge.household where id = :shared), null, 'created_by is null when no user made the row');
update forge.household set created_by = :'olive' where id = :shared;
update forge.household_member set invited_by = :'olive' where household_id = :shared and profile_id = :'mia'::uuid;
delete from auth.users where id = :'olive'::uuid;
select is((select count(*) from forge.household where id = :shared), 1::bigint, 'a shared household survives its owner''s account deletion');
select is((select created_by from forge.household where id = :shared), null, 'the deleted account''s created_by goes null');
select is((select invited_by from forge.household_member where household_id = :shared and profile_id = :'mia'::uuid), null,
  'the deleted account''s invited_by goes null');
select is((select role from forge.household_member where household_id = :shared and profile_id = :'adam'::uuid), 'owner',
  'deleting the last owner''s account promotes the oldest admin');
select is((select role from forge.household_member where household_id = :shared and profile_id = :'mia'::uuid), 'member',
  'other members keep their role');
select is((select count(*) from forge.household where id = :olive_solo), 0::bigint, 'deleting the account deletes their solo household');

select is((select role from forge.household_member where household_id = :shared and profile_id = :'ann'::uuid), 'admin',
  'a later admin is not the one promoted');

-- Next, the remaining admin is promoted before any member.
delete from auth.users where id = :'adam'::uuid;
select is((select role from forge.household_member where household_id = :shared and profile_id = :'ann'::uuid), 'owner',
  'an admin is promoted before an older member');

-- With no admin left, the oldest member is promoted.
delete from auth.users where id = :'ann'::uuid;
select is((select role from forge.household_member where household_id = :shared and profile_id = :'mia'::uuid), 'owner',
  'with no admin, the oldest member is promoted');
select is((select role from forge.household_member where household_id = :shared and profile_id = :'neo'::uuid), 'member',
  'a later member is not the one promoted');

-- Default household. solo is in three households, joined in order First,
-- Second, Third, and in Shared (joined last).
insert into forge.household (name) values ('First') returning id as first_h \gset
insert into forge.household (name) values ('Second') returning id as second_h \gset
insert into forge.household (name) values ('Third') returning id as third_h \gset
insert into forge.household_member (household_id, profile_id, role, joined_at) values
  (:first_h, :'mia', 'owner', now() - interval '9 days'),
  (:second_h, :'mia', 'owner', now() - interval '9 days'),
  (:third_h, :'mia', 'owner', now() - interval '9 days'),
  (:first_h, :'solo', 'member', now() - interval '5 days'),
  (:second_h, :'solo', 'member', now() - interval '4 days'),
  (:third_h, :'solo', 'member', now() - interval '3 days'),
  (:shared, :'solo', 'member', now() - interval '2 days');
insert into forge.profile_setting (profile_id, default_household_id) values (:'solo', :second_h);
delete from forge.household_member where household_id = :second_h and profile_id = :'solo'::uuid;
select is((select default_household_id from forge.profile_setting where profile_id = :'solo'::uuid), :first_h,
  'leaving the default household repoints it to the oldest remaining membership, not the newest');
update forge.profile_setting set default_household_id = :third_h where profile_id = :'solo'::uuid;
delete from forge.household_member where household_id = :shared and profile_id = :'solo'::uuid;
select is((select default_household_id from forge.profile_setting where profile_id = :'solo'::uuid), :third_h,
  'leaving another household leaves the default alone');

-- Deleting the default household moves the default too.
delete from forge.household where id = :third_h;
select is((select default_household_id from forge.profile_setting where profile_id = :'solo'::uuid), :first_h,
  'deleting the default household repoints the default');
delete from forge.household where id = :first_h;
select is((select default_household_id from forge.profile_setting where profile_id = :'solo'::uuid), null,
  'with no memberships left, the default goes null');

select * from finish();
rollback;
