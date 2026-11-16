-- Who can see a profile: yourself; people in a household with you; for a
-- share on collection C, C's holders with each other and a holder with C's
-- household members. Nobody reads another user's is_admin.
-- Fixture: household H has Hal and Mo; collection C (of H) is shared with
-- Sue and Tim; Una is unconnected; Ann is an app admin in H.
begin;
select plan(11);

select tests.create_user('v-hal@example.test') as hal \gset
select tests.create_user('v-mo@example.test') as mo \gset
select tests.create_user('v-sue@example.test') as sue \gset
select tests.create_user('v-tim@example.test') as tim \gset
select tests.create_user('v-una@example.test') as una \gset
select tests.create_user('v-ann@example.test') as ann \gset
update public.profile set is_admin = true where id = :'ann'::uuid;
insert into forge.household (name) values ('H') returning id as hh \gset
insert into forge.household_member (household_id, profile_id, role) values (:hh, :'hal', 'owner'), (:hh, :'mo', 'member'), (:hh, :'ann', 'member');
insert into forge.collection_type (key, name) values ('test_box', 'TEST box');
insert into forge.collection (household_id, collection_type_id, name) select :hh, id, 'TEST c' from forge.collection_type where key = 'test_box' returning id as c \gset
insert into forge.collection_share (collection_id, profile_id, role) values (:c, :'sue', 'viewer'), (:c, :'tim', 'editor');

select tests.authenticate_as(:'hal'::uuid);
select is((select count(*) from public.profile where id = :'mo'::uuid), 1::bigint, 'a household member sees another member');
select is((select count(*) from public.profile where id = :'sue'::uuid), 1::bigint, 'a household member sees a holder of a share on their collection');
select is((select count(*) from public.profile where id = :'una'::uuid), 0::bigint, 'an unconnected user is invisible');
select throws_ok(format($$select is_admin from public.profile where id = %L$$, :'ann'), '42501', null, 'no other user''s is_admin can be read');
select is(forge.is_current_user_admin(), false, 'is_current_user_admin() is false for a normal user');

select tests.authenticate_as(:'sue'::uuid);
select is((select count(*) from public.profile where id = :'tim'::uuid), 1::bigint, 'co-holders of a share see each other');
select is((select count(*) from public.profile where id = :'hal'::uuid), 1::bigint, 'a holder sees the members of the collection''s household');
select is((select count(*) from public.profile where id = :'una'::uuid), 0::bigint, 'a holder does not see unconnected users');

select tests.authenticate_as(:'una'::uuid);
select is((select array_agg(id) from public.profile), array[:'una'::uuid], 'an unconnected user sees only themselves');

select tests.authenticate_as(:'ann'::uuid);
select is(forge.is_current_user_admin(), true, 'is_current_user_admin() reports an admin');
select throws_ok($$select id, is_admin from public.profile$$, '42501', null, 'even an admin cannot select is_admin');
select tests.clear_authentication();

select * from finish();
rollback;
