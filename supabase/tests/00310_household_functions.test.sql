-- First use: ensure_profile() and create_household().
begin;
select plan(20);

select has_function('forge', 'ensure_profile', array[]::text[], 'forge.ensure_profile() exists');
select has_function('forge', 'create_household', array['text'], 'forge.create_household(text) exists');

-- Sign-up creates only the profile.
insert into auth.users (id, instance_id, aud, role, email, raw_user_meta_data, raw_app_meta_data,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-4000-8000-0000000000f1', '00000000-0000-0000-0000-000000000000',
  'authenticated', 'authenticated', 'f-fay@example.test', '{"display_name":"Fay"}', '{}', '', '', '', '');
select is((select count(*) from public.profile where id = '00000000-0000-4000-8000-0000000000f1'), 1::bigint, 'sign-up creates a profile');
select is((select count(*) from forge.household_member where profile_id = '00000000-0000-4000-8000-0000000000f1'), 0::bigint, 'sign-up creates no household');
select is((select count(*) from forge.profile_setting where profile_id = '00000000-0000-4000-8000-0000000000f1'), 0::bigint, 'sign-up creates no profile_setting');

-- ensure_profile() creates the rest; a second call changes nothing.
select tests.authenticate_as('00000000-0000-4000-8000-0000000000f1');
select forge.ensure_profile() as fay_h \gset
select tests.clear_authentication();
select is((select name from forge.household where id = :fay_h), 'Fay''s household', 'the personal household is named after the user');
select is((select role from forge.household_member where household_id = :fay_h and profile_id = '00000000-0000-4000-8000-0000000000f1'), 'owner', 'the caller owns it');
select is((select default_household_id from forge.profile_setting where profile_id = '00000000-0000-4000-8000-0000000000f1'), :fay_h, 'it becomes the default household');
select is((select created_by from forge.household where id = :fay_h), '00000000-0000-4000-8000-0000000000f1'::uuid, 'created_by is the caller');

create temporary table snapshot as
  select (select count(*) from forge.household) as households,
         (select count(*) from forge.household_member) as members,
         (select count(*) from forge.profile_setting) as settings;
select tests.authenticate_as('00000000-0000-4000-8000-0000000000f1');
select is(forge.ensure_profile(), :fay_h, 'a second call returns the same household');
select tests.clear_authentication();
select is((select households || ',' || members || ',' || settings from snapshot),
  (select count(*) from forge.household) || ',' || (select count(*) from forge.household_member) || ',' || (select count(*) from forge.profile_setting),
  'a second call creates nothing');

-- A user with no display name gets "My household".
select tests.create_user('f-noname@example.test') as noname \gset
select tests.authenticate_as(:'noname'::uuid);
select forge.ensure_profile() as noname_h \gset
select tests.clear_authentication();
select is((select name from forge.household where id = :noname_h), 'My household', 'with no display name the household is "My household"');

-- Existing users: an auth user with no profile row.
select tests.create_user('f-old@example.test') as old \gset
delete from public.profile where id = :'old'::uuid;
select tests.authenticate_as(:'old'::uuid);
select lives_ok($$select forge.ensure_profile()$$, 'ensure_profile() works for an auth user with no profile');
select tests.clear_authentication();
select is((select count(*) from public.profile where id = :'old'::uuid), 1::bigint, 'and creates the missing profile');

-- A stale default (not a member any more) is repaired.
insert into forge.household (name) values ('Elsewhere') returning id as elsewhere \gset
update forge.profile_setting set default_household_id = :elsewhere where profile_id = :'noname'::uuid;
select tests.authenticate_as(:'noname'::uuid);
select is(forge.ensure_profile(), :noname_h, 'a stale default is repaired to a real membership');

-- With no memberships left, ensure_profile() creates a new household.
select tests.clear_authentication();
delete from forge.household where id = :noname_h;
select tests.authenticate_as(:'noname'::uuid);
select forge.ensure_profile() as noname_h2 \gset
select tests.clear_authentication();
select isnt(:noname_h2, :noname_h, 'with no memberships, ensure_profile() creates a new household');

-- create_household() makes the caller owner.
select tests.authenticate_as(:'noname'::uuid);
select forge.create_household('Workshop') as workshop \gset
select tests.clear_authentication();
select is((select role from forge.household_member where household_id = :workshop and profile_id = :'noname'::uuid), 'owner',
  'create_household() makes the caller owner');
select is((select name from forge.household where id = :workshop), 'Workshop', 'with the given name');

-- Without a signed-in user, neither function does anything.
select tests.authenticate_as_anon();
select throws_ok($$select forge.ensure_profile()$$, '42501', null, 'anon cannot call ensure_profile()');
select throws_ok($$select forge.create_household('x')$$, '42501', null, 'anon cannot call create_household()');

select * from finish();
rollback;
