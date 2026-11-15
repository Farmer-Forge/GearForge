-- Household roles through RLS: no client can add members or shares in this
-- phase, the member < admin < owner lines, leaving, settings, vocabulary.
-- Fixture (household Roles): Owen owner, Ada admin, Max member; one item,
-- one collection and one share (Sid). Root is an app admin.
begin;
select plan(30);

select tests.create_user('r-owen@example.test') as owen \gset
select tests.create_user('r-ada@example.test') as ada \gset
select tests.create_user('r-max@example.test') as max \gset
select tests.create_user('r-new@example.test') as newbie \gset
select tests.create_user('r-sid@example.test') as sid \gset
select tests.create_user('r-root@example.test') as root \gset
select tests.create_user('r-mo@example.test') as mo \gset
select tests.create_user('r-al@example.test') as al \gset
insert into forge.household (name, created_by) values ('Roles', :'owen') returning id as hh \gset
insert into forge.household_member (household_id, profile_id, role) values
  (:hh, :'owen', 'owner'), (:hh, :'ada', 'admin'), (:hh, :'max', 'member'), (:hh, :'mo', 'member'), (:hh, :'al', 'admin');
update public.profile set is_admin = true where id = :'root'::uuid;
insert into forge.collection_type (key, name) values ('test_box', 'TEST box');
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST box' from forge.collection_type where key = 'test_box' returning id as box \gset
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST spare box' from forge.collection_type where key = 'test_box' returning id as spare_box \gset
insert into forge.item (household_id, name) values (:hh, 'TEST item') returning id as item \gset
insert into forge.item (household_id, name) values (:hh, 'TEST spare item') returning id as spare_item \gset
insert into forge.collection_share (collection_id, profile_id, role) values (:box, :'sid', 'viewer');

-- No client inserts memberships or shares in this phase, not even an owner.
select tests.authenticate_as(:'owen'::uuid);
select throws_ok(format($$insert into forge.household_member (household_id, profile_id, role) values (%s, %L, 'member')$$, :hh, :'newbie'),
  '42501', null, 'an owner cannot add someone else''s membership');
select throws_ok(format($$insert into forge.collection_share (collection_id, profile_id, role) values (%s, %L, 'viewer')$$, :box, :'newbie'),
  '42501', null, 'an owner cannot add a share');
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format($$insert into forge.household_member (household_id, profile_id, role) values (%s, %L, 'owner')$$, :hh, :'newbie'),
  '42501', null, 'a household admin cannot add an owner');
select throws_ok(format($$insert into forge.household_member (household_id, profile_id, role) values (%s, %L, 'member')$$, :hh, :'newbie'),
  '42501', null, 'a household admin cannot add a member');

-- A household admin can't delete an owner or change a role, but can rename.
delete from forge.household_member where household_id = :hh and profile_id = :'owen'::uuid;
update forge.household_member set role = 'owner' where household_id = :hh and profile_id = :'ada'::uuid;
update forge.household_member set role = 'admin' where household_id = :hh and profile_id = :'max'::uuid;
update forge.household set name = 'TEST renamed' where id = :hh;
select is((select count(*) from forge.collection_share where collection_id = :box), 1::bigint, 'a household admin reads the household''s shares');
delete from forge.item where id = :spare_item;
delete from forge.collection where id = :spare_box;
-- Within the rules, an admin removes members and other admins, and changes a share's role.
delete from forge.household_member where household_id = :hh and profile_id in (:'mo'::uuid, :'al'::uuid);
update forge.collection_share set role = 'editor' where collection_id = :box and profile_id = :'sid'::uuid;
select tests.clear_authentication();
select is((select count(*) from forge.household_member where household_id = :hh and profile_id = :'mo'::uuid), 0::bigint, 'a household admin can remove a member');
select is((select count(*) from forge.household_member where household_id = :hh and profile_id = :'al'::uuid), 0::bigint, 'a household admin can remove another admin');
select is((select role from forge.collection_share where collection_id = :box and profile_id = :'sid'::uuid), 'editor', 'a household admin can change a share''s role');
select is((select name from forge.household where id = :hh), 'TEST renamed', 'a household admin can rename the household');
select is((select created_by from forge.household where id = :hh), :'owen'::uuid, 'a rename keeps created_by');
select is((select role from forge.household_member where household_id = :hh and profile_id = :'owen'::uuid), 'owner', 'a household admin cannot delete an owner');
select is((select role from forge.household_member where household_id = :hh and profile_id = :'ada'::uuid), 'admin', 'a household admin cannot promote themselves');
select is((select role from forge.household_member where household_id = :hh and profile_id = :'max'::uuid), 'member', 'a household admin cannot change another role');
select is((select count(*) from forge.item where id = :spare_item) + (select count(*) from forge.collection where id = :spare_box), 0::bigint,
  'a household admin can delete items and collections');

-- A plain member: no deletes of items or collections, no shares, no rename, no members.
select tests.authenticate_as(:'max'::uuid);
select is((select count(*) from forge.collection_share), 0::bigint, 'a member cannot read the household''s shares');
delete from forge.item where id = :item;
delete from forge.collection where id = :box;
update forge.household set name = 'TEST member rename' where id = :hh;
delete from forge.collection_share where collection_id = :box;
delete from forge.household_member where household_id = :hh and profile_id = :'ada'::uuid;
delete from forge.household where id = :hh;
select tests.clear_authentication();
select is((select count(*) from forge.item where id = :item), 1::bigint, 'a member cannot delete items');
select is((select count(*) from forge.collection where id = :box), 1::bigint, 'a member cannot delete collections');
select is((select name from forge.household where id = :hh), 'TEST renamed', 'a member cannot rename the household');
select is((select count(*) from forge.collection_share where collection_id = :box), 1::bigint, 'a member cannot remove a share');
select is((select count(*) from forge.household_member where household_id = :hh and profile_id = :'ada'::uuid), 1::bigint, 'a member cannot remove another member');
select is((select count(*) from forge.household where id = :hh), 1::bigint, 'a member cannot delete the household');

-- Anyone can leave.
select tests.authenticate_as(:'max'::uuid);
select lives_ok(format($$delete from forge.household_member where household_id = %s and profile_id = auth.uid()$$, :hh), 'a member can leave');
select tests.clear_authentication();
select is((select count(*) from forge.household_member where household_id = :hh and profile_id = :'max'::uuid), 0::bigint, 'and leaving removed them');

-- The last owner can't leave or be demoted through the API either.
select tests.authenticate_as(:'owen'::uuid);
select throws_ok(format($$delete from forge.household_member where household_id = %s and profile_id = auth.uid()$$, :hh), '23514', null, 'the last owner cannot leave');
select throws_ok(format($$update forge.household_member set role = 'member' where household_id = %s and profile_id = auth.uid()$$, :hh), '23514', null, 'the last owner cannot demote themselves');

-- profile_setting: own row; the default must be a household you belong to.
select forge.ensure_profile() as owen_default \gset
select tests.clear_authentication();
insert into forge.household (name) values ('Not Owen''s') returning id as foreign_hh \gset
select tests.authenticate_as(:'owen'::uuid);
select throws_ok(format($$update forge.profile_setting set default_household_id = %s where profile_id = auth.uid()$$, :foreign_hh),
  '42501', null, 'the default cannot point at a household you are not in');
select is((select count(*) from forge.profile_setting), 1::bigint, 'people read only their own settings');

-- Vocabulary: only app admins write it; everyone signed in reads it.
select throws_ok($$insert into forge.type (key, name) values ('test_widget', 'TEST widget')$$, '42501', null, 'a normal user cannot write vocabulary');
select tests.authenticate_as(:'root'::uuid);
select lives_ok($$insert into forge.type (key, name) values ('test_widget', 'TEST widget')$$, 'an app admin can write vocabulary');
select tests.authenticate_as(:'max'::uuid);
select is((select count(*) from forge.type where key = 'test_widget'), 1::bigint, 'any signed-in user reads vocabulary');
select tests.clear_authentication();

select * from finish();
rollback;
