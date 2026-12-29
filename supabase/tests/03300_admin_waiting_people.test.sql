-- v1.16 (spec 2026-12-28, section 3): the people waiting for an invite.
-- Fixture: Ada is an app admin who has finished setup, and Pat uses Gear.
-- Ola is an admin with no settings row, as Start over leaves one. Sue is a
-- suspended admin (only a direct update can make one). Then, after the
-- report is read once: Wes opened Gear just now and stopped at the invite,
-- four people did the same at one moment three days ago, and Cam has a login
-- but never opened Gear, like someone who only uses Campsites.
begin;
select plan(14);

select tests.create_user('aw-ada@example.test') as ada \gset
select tests.create_user('aw-pat@example.test') as pat \gset
select tests.create_user('aw-ola@example.test') as ola \gset
select tests.create_user('aw-sue@example.test') as sue \gset
update public.profile set is_admin = true where id in (:'ada'::uuid, :'ola'::uuid, :'sue'::uuid);
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid);
insert into gear.profile_setting (profile_id, is_suspended) values (:'sue'::uuid, true);
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();
select tests.authenticate_as(:'ola'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();
insert into gear.invite (code, note) values ('TESTwaitingAAAAAAAAAAA', 'TEST waiting');

select tests.authenticate_as(:'ada'::uuid);
select forge.ensure_profile();
create temporary table report_before as select * from gear.admin_report();
select tests.clear_authentication();

select tests.create_user('aw-wes@example.test') as wes \gset
select tests.create_user('aw-cam@example.test') as cam \gset
update public.profile set display_name = 'TEST Wes' where id = :'wes'::uuid;
update auth.users set created_at = now() - interval '5 days', last_sign_in_at = now() - interval '1 day' where id = :'wes'::uuid;
select tests.authenticate_as(:'wes'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();
create temporary table tied as select tests.create_user('aw-tie-' || n || '@example.test') as id from generate_series(1, 4) n;
insert into forge.profile_setting (profile_id, created_at) select t.id, now() - interval '3 days' from tied t;
grant select on tied to authenticated;

-- Only admins, before Wes finishes setup.
select tests.authenticate_as(:'wes'::uuid);
select throws_ok($$select * from gear.admin_waiting_people()$$, '42501', null, 'someone waiting cannot read the list');
select tests.clear_authentication();
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select * from gear.admin_waiting_people()$$, '42501', 'your access to Gear is paused', 'nor can a suspended admin');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select throws_ok($$select * from gear.admin_waiting_people()$$, '42501', null, 'nor can a visitor');
select tests.clear_authentication();

-- Who is on it.
select tests.authenticate_as(:'ada'::uuid);
select results_eq(
  format($$select email, display_name, signed_up_at, first_opened_at, last_sign_in_at
           from gear.admin_waiting_people() where profile_id = %L$$, :'wes'),
  $$values ('aw-wes@example.test'::text, 'TEST Wes'::text, now() - interval '5 days', now(), now() - interval '1 day')$$,
  'someone who stopped at the invite is listed, with when they signed up, first opened Gear and last signed in');
select is(
  (select array_agg(w.profile_id order by w.ord)
   from gear.admin_waiting_people() with ordinality
     as w (profile_id, email, display_name, signed_up_at, first_opened_at, last_sign_in_at, ord)
   where w.profile_id = :'wes'::uuid or w.profile_id in (select t.id from tied t)),
  (select array[:'wes'::uuid] || array_agg(t.id order by t.id) from tied t),
  'the newest comes first, and people who opened Gear at the same moment are in id order');
select is((select count(*) from gear.admin_waiting_people() where profile_id = :'pat'::uuid), 0::bigint,
  'someone who finished setup is not on it');
select is((select count(*) from gear.admin_waiting_people() where profile_id = :'cam'::uuid), 0::bigint,
  'nor is someone who never opened Gear');
select is((select count(*) from gear.admin_waiting_people() where profile_id = :'ola'::uuid), 0::bigint,
  'nor is an admin with no settings row');

-- The user list and the report don't change.
select is((select count(*) from gear.admin_users() where profile_id = :'wes'::uuid), 0::bigint,
  'someone waiting is not in the user list');
select results_eq($$select * from gear.admin_report()$$, $$select * from report_before$$,
  'and the report counts none of them');
select tests.clear_authentication();

-- Using an invite moves them over.
select tests.authenticate_as(:'wes'::uuid);
select lives_ok($$select gear.redeem_invite('TESTwaitingAAAAAAAAAAA')$$, 'someone waiting uses an invite');
select tests.clear_authentication();
select tests.authenticate_as(:'ada'::uuid);
select is((select count(*) from gear.admin_waiting_people() where profile_id = :'wes'::uuid), 0::bigint,
  'then they leave the waiting list');
select is((select count(*) from gear.admin_users() where profile_id = :'wes'::uuid), 1::bigint,
  'and join the user list');
select is((select count(*) from gear.admin_waiting_people() w where w.profile_id in (select t.id from tied t)), 4::bigint,
  'while the others stay');
select tests.clear_authentication();

select * from finish();
rollback;
