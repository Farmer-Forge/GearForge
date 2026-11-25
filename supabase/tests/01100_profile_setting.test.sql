-- gear.profile_setting: your own row only (spec sections 6 and 13).
-- Pat and Sam are two people in separate households.
-- v1.1 (spec 2026-11-21, section 4): nobody inserts their own row any more;
-- first-time setup goes through gear.redeem_invite() (01500), so the rows
-- here are made by the owner, as the function would make them. Test 4 is
-- now that refusal; every other test is v1's.
begin;
select plan(19);

select tests.create_user('ps-pat@example.test') as pat \gset
select tests.create_user('ps-sam@example.test') as sam \gset

select has_table('gear', 'profile_setting', 'gear.profile_setting exists');
select col_default_is('gear', 'profile_setting', 'weight_unit', 'imperial', 'the weight unit defaults to imperial');

-- Pat creates and changes his own row through the API.
select tests.authenticate_as(:'pat'::uuid);
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 0::bigint,
  'before setup there is no row, which the app reads as the defaults');
select throws_ok(format($$insert into gear.profile_setting (profile_id) values (%L)$$, :'pat'), '42501', null,
  'a person cannot insert their own setting (setup goes through gear.redeem_invite)');
select tests.clear_authentication();
insert into gear.profile_setting (profile_id) values (:'pat'::uuid);
select tests.authenticate_as(:'pat'::uuid);
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'imperial', 'and gets imperial by default');
select throws_ok($$update gear.profile_setting set weight_unit = 'stones'$$, '23514', null, 'a weight unit other than metric or imperial is rejected');
update gear.profile_setting set weight_unit = 'metric' where profile_id = :'pat'::uuid;
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric', 'a person changes their own unit');
select has_trigger('gear', 'profile_setting', 'profile_setting_touch_updated_at', 'a change touches updated_at (the touch trigger)');
select throws_ok(format($$insert into gear.profile_setting (profile_id) values (%L)$$, :'sam'), '42501', null,
  'a person cannot create a setting for someone else');
select throws_ok(format($$update gear.profile_setting set profile_id = %L$$, :'sam'), '42501', null,
  'profile_id cannot be changed (no update grant)');
select throws_ok($$delete from gear.profile_setting$$, '42501', null, 'a setting cannot be deleted through the API');

-- Isolation: Sam can neither see nor change Pat's row.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.profile_setting), 0::bigint, 'another person reads no setting rows');
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 0::bigint,
  'another person cannot read a setting by its profile id');
update gear.profile_setting set weight_unit = 'imperial' where profile_id = :'pat'::uuid;
select tests.clear_authentication();
insert into gear.profile_setting (profile_id, weight_unit) values (:'sam'::uuid, 'imperial');
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric',
  'another person''s update changes nothing');
-- An update with no where clause reaches every row the update policy allows
-- (PostgREST refuses one, but SQL callers don't), so this guards the update
-- policy itself, not only the read policy.
select tests.authenticate_as(:'sam'::uuid);
update gear.profile_setting set weight_unit = 'imperial';
select tests.clear_authentication();
select is((select weight_unit from gear.profile_setting where profile_id = :'pat'::uuid), 'metric',
  'an update with no where clause changes only the caller''s own row');
select is((select count(*) from gear.profile_setting where profile_id in (:'pat'::uuid, :'sam'::uuid)), 2::bigint,
  'each person has exactly their own row');

-- anon gets nothing.
select tests.authenticate_as_anon();
select throws_ok($$select count(*) from gear.profile_setting$$, '42501', null, 'anon cannot read gear');
select tests.clear_authentication();

-- Deleting the account removes the setting (cascade through public.profile).
delete from auth.users where id = :'sam'::uuid;
select is((select count(*) from gear.profile_setting where profile_id = :'sam'::uuid), 0::bigint,
  'deleting the account deletes its setting');
select is((select count(*) from gear.profile_setting where profile_id = :'pat'::uuid), 1::bigint,
  'and leaves everyone else''s');

select * from finish();
rollback;
