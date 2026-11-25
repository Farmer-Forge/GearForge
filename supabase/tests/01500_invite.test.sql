-- v1.1 (spec 2026-11-21, sections 3, 4 and 7): invites and the beta gate on
-- first-time setup. Ada is an app admin; Pat, Sam and Kim are new people
-- with no settings row yet.
begin;
select plan(29);

select tests.create_user('in-ada@example.test') as ada \gset
select tests.create_user('in-pat@example.test') as pat \gset
select tests.create_user('in-sam@example.test') as sam \gset
select tests.create_user('in-kim@example.test') as kim \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);

select has_table('gear', 'invite', 'gear.invite exists');
select is(
  (select array_agg(p.privilege_type::text order by p.privilege_type collate "C")
   from information_schema.role_table_grants p
   where p.table_schema = 'gear' and p.table_name = 'invite' and p.grantee in ('anon', 'authenticated', 'PUBLIC')),
  null, 'no client role has any grant on gear.invite');

-- An admin creates invites.
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_create_invite('TEST for Pat') as code_pat \gset
select gear.admin_create_invite('TEST for Sam') as code_sam \gset
select gear.admin_create_invite('  ') as code_blank \gset
select ok(:'code_pat' ~ '^[A-Za-z0-9_-]{22}$', 'an invite code is 22 URL-safe characters');
select isnt(:'code_pat'::text, :'code_sam'::text, 'each invite gets its own code');
select results_eq(
  format($$select status, code, note from gear.admin_list_invites() where code in (%L, %L) order by note collate "C"$$,
         :'code_pat', :'code_sam'),
  format($$values ('pending'::text, %L::text, 'TEST for Pat'::text), ('pending', %L, 'TEST for Sam')$$,
         :'code_pat', :'code_sam'),
  'a new invite is pending, and the admin sees its code and note');
select is((select i.note from gear.admin_list_invites() i where i.code = :'code_blank'), null,
  'a blank note is stored as no note');
select tests.clear_authentication();
select id as invite_pat from gear.invite where code = :'code_pat' \gset
select id as invite_sam from gear.invite where code = :'code_sam' \gset

-- Nobody else can create, list or revoke invites, or read the table.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_create_invite('TEST sneaky')$$, '42501', null, 'a non-admin cannot create an invite');
select throws_ok($$select * from gear.admin_list_invites()$$, '42501', null, 'a non-admin cannot list invites');
select throws_ok(format($$select gear.admin_revoke_invite(%s)$$, :invite_sam),
  '42501', null, 'a non-admin cannot revoke an invite');
select throws_ok($$select count(*) from gear.invite$$, '42501', null, 'a non-admin cannot read gear.invite');
select throws_ok(format($$update gear.invite set used_at = now() where code = %L$$, :'code_sam'), '42501', null,
  'a non-admin cannot mark an invite used by hand');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select throws_ok($$select gear.admin_create_invite('TEST anon')$$, '42501', null, 'anon cannot create an invite');
select throws_ok($$select gear.redeem_invite('x')$$, '42501', null, 'anon cannot redeem an invite');
select tests.clear_authentication();

-- Setup needs a valid invite.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.redeem_invite(null)$$, '42501', null, 'setup without an invite fails for a non-admin');
select throws_ok($$select gear.redeem_invite('')$$, '42501', null, 'and so does an empty code');
select throws_ok($$select gear.redeem_invite('AAAAAAAAAAAAAAAAAAAAAA')$$, '42501', null, 'a bad code fails');
select lives_ok(format($$select gear.redeem_invite(%L)$$, :'code_pat'), 'a valid code sets the person up');
select tests.clear_authentication();
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 1::bigint,
  'redeeming created the person''s settings row');
select is((select used_by::text || ',' || (used_at is not null) from gear.invite where code = :'code_pat'),
  :'pat' || ',true', 'the invite is marked used, by that person');

-- Single use.
select tests.authenticate_as(:'sam'::uuid);
select throws_ok(format($$select gear.redeem_invite(%L)$$, :'code_pat'), '42501', null, 'a used invite fails for anyone else');
select tests.clear_authentication();
select is((select count(*) from gear.profile_setting where profile_id = :'sam'::uuid), 0::bigint,
  'and sets nobody up');

-- Someone already set up uses up nothing.
select tests.authenticate_as(:'pat'::uuid);
select lives_ok(format($$select gear.redeem_invite(%L)$$, :'code_sam'), 'redeeming again once set up does nothing');
select tests.clear_authentication();
select is((select used_at from gear.invite where code = :'code_sam'), null, 'and leaves the other invite pending');

-- Revoked invites fail.
select tests.authenticate_as(:'ada'::uuid);
select lives_ok(format($$select gear.admin_revoke_invite(%s)$$, :invite_sam),
  'an admin revokes a pending invite');
select throws_ok(format($$select gear.admin_revoke_invite(%s)$$, :invite_pat),
  '22023', null, 'a used invite cannot be revoked');
select results_eq(
  format($$select status, coalesce(code, '-'), coalesce(used_by_email, '-') from gear.admin_list_invites()
           where invite_id in (%s, %s) order by note collate "C"$$, :invite_pat, :invite_sam),
  $$values ('used'::text, '-'::text, 'in-pat@example.test'::text), ('revoked', '-', '-')$$,
  'once used or revoked, the code is no longer shown, and a used invite shows who used it');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select throws_ok(format($$select gear.redeem_invite(%L)$$, :'code_sam'), '42501', null, 'a revoked invite fails');
select tests.clear_authentication();

-- An admin may set up without a code.
update public.profile set is_admin = true where id = :'kim'::uuid;
select tests.authenticate_as(:'kim'::uuid);
select lives_ok($$select gear.redeem_invite(null)$$, 'an admin sets up without an invite');
select tests.clear_authentication();
select is((select count(*) from gear.profile_setting where profile_id = :'kim'::uuid), 1::bigint,
  'and gets a settings row');

select * from finish();
rollback;
