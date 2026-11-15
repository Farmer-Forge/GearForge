-- public.profile: created at sign-up, column grants, own-row access, admin flag.
begin;
select plan(24);

select has_table('public', 'profile', 'public.profile exists');
select col_is_pk('public', 'profile', 'id', 'profile.id is the primary key');
select col_type_is('public', 'profile', 'id', 'uuid', 'profile.id is a uuid');
select has_trigger('auth', 'users', 'forge_auth_user_create_profile', 'the sign-up trigger is on auth.users');

-- Sign-up creates the profile, with display_name from the sign-up metadata.
select tests.create_user('p-alice@example.test') as alice \gset
select tests.create_user('p-bob@example.test') as bob \gset
select is((select count(*) from public.profile where id = :'alice'::uuid), 1::bigint, 'sign-up creates a profile');
select is((select display_name from public.profile where id = :'alice'::uuid), null, 'display_name stays null without metadata');
select is((select is_admin from public.profile where id = :'alice'::uuid), false, 'is_admin defaults to false');

insert into auth.users (id, instance_id, aud, role, email, raw_user_meta_data, raw_app_meta_data,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values ('00000000-0000-4000-8000-0000000000c1', '00000000-0000-0000-0000-000000000000',
  'authenticated', 'authenticated', 'p-carol@example.test', '{"display_name":"Carol"}', '{}', '', '', '', '');
select is((select display_name from public.profile where id = '00000000-0000-4000-8000-0000000000c1'),
  'Carol', 'display_name comes from raw_user_meta_data');

-- The touch trigger moves updated_at forward.
update public.profile set updated_at = now() - interval '1 day' where id = :'alice'::uuid;
update public.profile set display_name = 'Alice' where id = :'alice'::uuid;
select ok((select updated_at > now() - interval '1 minute' from public.profile where id = :'alice'::uuid),
  'profile_touch_updated_at moves updated_at forward');

-- As a signed-in user.
select tests.authenticate_as(:'alice'::uuid);
select is((select display_name from public.profile where id = :'alice'::uuid), 'Alice', 'a user reads their own profile');
select is((select count(*) from public.profile where id = :'bob'::uuid), 0::bigint, 'a user cannot read an unconnected profile');

-- Reading is_admin: refused for every user.
select throws_ok($$select is_admin from public.profile$$, '42501', null, 'is_admin cannot be selected');
select throws_ok($$select * from public.profile$$, '42501', null, 'select * fails because is_admin is not granted');
select is(has_column_privilege('authenticated', 'public.profile', 'is_admin', 'select'), false, 'authenticated has no select grant on is_admin');

-- Writing is_admin, or anything but display_name and avatar_url: refused.
select throws_ok($$update public.profile set is_admin = true where id = auth.uid()$$, '42501', null, 'a user cannot set their own is_admin');
select throws_ok(format($$insert into public.profile (id, is_admin) values (%L, true)$$, :'bob'), '42501', null, 'a user cannot insert a profile');
select throws_ok($$delete from public.profile where id = auth.uid()$$, '42501', null, 'a user cannot delete a profile');
update public.profile set display_name = 'Mallory' where id = :'bob'::uuid;
update public.profile set avatar_url = 'https://example.test/a.png' where id = :'alice'::uuid;
select is(forge.is_current_user_admin(), false, 'is_current_user_admin() is false for a normal user');

select tests.clear_authentication();
select is((select display_name from public.profile where id = :'bob'::uuid), null, 'a user cannot update another profile');
select is((select avatar_url from public.profile where id = :'alice'::uuid), 'https://example.test/a.png', 'a user can update their own avatar_url');
select is((select is_admin from public.profile where id = :'alice'::uuid), false, 'is_admin is still false');

update public.profile set is_admin = true where id = :'alice'::uuid;
select tests.authenticate_as(:'alice'::uuid);
select is(forge.is_current_user_admin(), true, 'is_current_user_admin() reports a real admin');

select tests.authenticate_as_anon();
select throws_ok($$select id from public.profile$$, '42501', null, 'anon cannot read profiles');

select tests.clear_authentication();
delete from auth.users where id = :'bob'::uuid;
select is((select count(*) from public.profile where id = :'bob'::uuid), 0::bigint, 'deleting the account deletes the profile');

select * from finish();
rollback;
