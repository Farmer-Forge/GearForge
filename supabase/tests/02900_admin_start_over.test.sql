-- v1.10 (spec 2026-12-20, sections 7 and 8): an admin starts over. Ada is the
-- admin, with gear, a kit, a trip, a location, an event, a care task, a
-- photo row, a source, a need and a kit request. Pat is another household,
-- with the same kinds of rows, and shares a kit with Ada. Sue is a paused
-- admin. Nothing of Pat's may change.
begin;
select plan(40);

select tests.create_user('so-ada@example.test') as ada \gset
select tests.create_user('so-pat@example.test') as pat \gset
select tests.create_user('so-sue@example.test') as sue \gset
update public.profile set is_admin = true where id in (:'ada'::uuid, :'sue'::uuid);
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid), (:'sue'::uuid);
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;

-- The same rows for each person: their gear, lists, events, care tasks,
-- photo rows, sources, needs and kit requests.
create function pg_temp.fill(p_who text) returns void language plpgsql as $$
declare
  v_item int;
  v_kit int;
  v_hh int;
begin
  perform forge.ensure_profile();
  v_hh := forge_private.get_default_household_id();
  v_item := gear.save_item_with_location('TEST ' || p_who || ' lamp', 'lantern', '{}', null, null, 'headlamp');
  perform gear.save_item('TEST ' || p_who || ' tent', 'tent');
  insert into forge.collection (collection_type_id, name) select id, 'TEST ' || p_who || ' kit' from forge.collection_type where key = 'kit'
    returning id into v_kit;
  insert into forge.collection (collection_type_id, name) select id, 'TEST ' || p_who || ' trip' from forge.collection_type where key = 'trip';
  insert into forge.collection (collection_type_id, name) select id, 'TEST ' || p_who || ' shed' from forge.collection_type where key = 'location';
  insert into forge.item_collection (item_id, collection_id, quantity) values (v_item, v_kit, 1);
  insert into gear.item_event (item_id, title) values (v_item, 'TEST ' || p_who || ' event');
  insert into gear.care_task (item_id, title) values (v_item, 'TEST ' || p_who || ' care');
  insert into gear.item_photo (item_id, storage_path) values (v_item, pg_catalog.format('%s/%s/%s.jpg', v_hh, v_item, gen_random_uuid()));
  insert into gear.item_need (item_id) values (v_item);
  insert into gear.kit_request (request_id, result) values (gen_random_uuid(), '[]');
end;
$$;
-- Everything of one household, and the person's kit requests, as one line.
create function pg_temp.has(p_hh int, p_who uuid) returns text language sql as $$
  select concat_ws(',',
    (select count(*) from forge.item where household_id = p_hh),
    (select count(*) from forge.collection where household_id = p_hh),
    (select count(*) from forge.item_collection ic join forge.item i on i.id = ic.item_id where i.household_id = p_hh),
    (select count(*) from gear.item_event e join forge.item i on i.id = e.item_id where i.household_id = p_hh),
    (select count(*) from gear.care_task where household_id = p_hh),
    (select count(*) from gear.item_photo p join forge.item i on i.id = p.item_id where i.household_id = p_hh),
    (select count(*) from gear.item_source s join forge.item i on i.id = s.item_id where i.household_id = p_hh),
    (select count(*) from gear.item_need n join forge.item i on i.id = n.item_id where i.household_id = p_hh),
    (select count(*) from forge.household_member where household_id = p_hh),
    (select count(*) from gear.kit_request where profile_id = p_who))
$$;
-- Pat's rows themselves, so a change to any of them shows.
create function pg_temp.pat_rows(p_hh int) returns text language sql as $$
  select md5(concat_ws('|',
    (select string_agg(id || name, ',' order by id) from forge.item where household_id = p_hh),
    (select string_agg(id || name, ',' order by id) from forge.collection where household_id = p_hh),
    (select string_agg(e.id || e.title, ',' order by e.id) from gear.item_event e join forge.item i on i.id = e.item_id where i.household_id = p_hh),
    (select string_agg(p.id || p.storage_path, ',' order by p.id) from gear.item_photo p join forge.item i on i.id = p.item_id where i.household_id = p_hh),
    (select string_agg(c.collection_id || ':' || c.profile_id, ',' order by c.collection_id) from forge.collection_share c
     join forge.collection k on k.id = c.collection_id where k.household_id = p_hh)))
$$;

select tests.authenticate_as(:'ada'::uuid);
select pg_temp.fill('Ada');
select default_household_id as ada_hh from forge.profile_setting where profile_id = :'ada'::uuid \gset
select tests.clear_authentication();
select tests.authenticate_as(:'pat'::uuid);
select pg_temp.fill('Pat');
select default_household_id as pat_hh from forge.profile_setting where profile_id = :'pat'::uuid \gset
select tests.clear_authentication();
insert into forge.collection_share (collection_id, profile_id, role)
select id, :'ada'::uuid, 'viewer' from forge.collection where name = 'TEST Pat kit';
select pg_temp.pat_rows(:pat_hh) as pat_before \gset

-- 1 and 2: what each has before.
select is(pg_temp.has(:ada_hh, :'ada'::uuid), '2,3,1,1,1,1,1,1,1,1', 'Ada has gear, lists, an event, a care task, a photo, a source, a need and a kit request');
select is(pg_temp.has(:pat_hh, :'pat'::uuid), '2,3,1,1,1,1,1,1,1,1', 'and so does Pat');

-- 3 to 8: who may not start over, nor ask whether they may.
select tests.authenticate_as(:'pat'::uuid);
select throws_ok($$select gear.admin_start_over()$$, '42501', null, 'a person who isn''t an admin can''t start over');
select throws_ok($$select gear.admin_check_start_over()$$, '42501', null, 'nor ask');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select throws_ok($$select gear.admin_start_over()$$, '42501', null, 'nor can anon');
select throws_ok($$select gear.admin_check_start_over()$$, '42501', null, 'nor ask');
select tests.clear_authentication();
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select gear.admin_start_over()$$, '42501', null, 'nor a paused admin');
select throws_ok($$select gear.admin_check_start_over()$$, '42501', null, 'nor ask');
select tests.clear_authentication();

-- 9 and 10: neither function takes an argument, so nothing can point it at another household.
select is((select pronargs::int from pg_catalog.pg_proc where oid = 'gear.admin_start_over'::regproc), 0, 'admin_start_over takes no argument');
select is((select pronargs::int from pg_catalog.pg_proc where oid = 'gear.admin_check_start_over'::regproc), 0, 'nor does admin_check_start_over');

-- 11 to 20: when Ada may not start over. The check the app asks first,
-- before it removes any photo file, refuses the same way.
insert into forge.household_member (household_id, profile_id, role) values (:ada_hh, :'pat'::uuid, 'member');
select tests.authenticate_as(:'ada'::uuid);
select throws_ok($$select gear.admin_start_over()$$, '22023', 'someone else shares this gear, so it can''t be deleted', 'not while someone else shares her household');
select throws_ok($$select gear.admin_check_start_over()$$, '22023', 'someone else shares this gear, so it can''t be deleted', 'and the check says so first');
select tests.clear_authentication();
delete from forge.household_member where household_id = :ada_hh and profile_id = :'pat'::uuid;
insert into forge.household_member (household_id, profile_id, role) values (:pat_hh, :'ada'::uuid, 'member');
select tests.authenticate_as(:'ada'::uuid);
select throws_ok($$select gear.admin_start_over()$$, '22023', 'you are also a member of someone else''s gear, so starting over isn''t possible',
  'not while she belongs to another household too');
select throws_ok($$select gear.admin_check_start_over()$$, '22023', 'you are also a member of someone else''s gear, so starting over isn''t possible',
  'and the check says so first');
select tests.clear_authentication();
update forge.profile_setting set default_household_id = :pat_hh where profile_id = :'ada'::uuid;
select tests.authenticate_as(:'ada'::uuid);
select throws_ok($$select gear.admin_start_over()$$, '22023', 'only the owner can start over', 'not from a household she doesn''t own');
select throws_ok($$select gear.admin_check_start_over()$$, '22023', 'only the owner can start over', 'and the check says so first');
select tests.clear_authentication();
update forge.profile_setting set default_household_id = :ada_hh where profile_id = :'ada'::uuid;
delete from forge.household_member where household_id = :pat_hh and profile_id = :'ada'::uuid;
insert into storage.objects (bucket_id, name)
select 'item-photos', i.household_id || '/' || i.id || '/00000000-0000-4000-8000-000000000001.jpg' from forge.item i where i.household_id = :ada_hh order by i.id limit 1;
select tests.authenticate_as(:'ada'::uuid);
select throws_ok($$select gear.admin_start_over()$$, '22023', 'remove the photo files first', 'not while her photo files are still in Storage');
select is(gear.admin_check_start_over(), :ada_hh, 'but the check passes then, and names the household whose files the app removes');
select tests.clear_authentication();
set local storage.allow_delete_query = 'true';
delete from storage.objects where bucket_id = 'item-photos' and name like :ada_hh || '/%/00000000-0000-4000-8000-000000000001.jpg';
-- Two files no member can reach: one whose item is gone, one not at a photo path.
insert into storage.objects (bucket_id, name) values
  ('item-photos', :ada_hh || '/2147483000/00000000-0000-4000-8000-000000000002.jpg'), ('item-photos', :ada_hh || '/1/left-behind.jpg');
insert into storage.objects (bucket_id, name) values ('item-photos', :pat_hh || '/1/pat-file.jpg');
select is(pg_temp.has(:ada_hh, :'ada'::uuid) || ' ' || pg_temp.pat_rows(:pat_hh), '2,3,1,1,1,1,1,1,1,1 ' || :'pat_before',
  'a refused start over changes nothing');
-- Why the function deletes the household and not the membership: ForgeDB
-- refuses removing a household's last owner while the household exists.
select throws_ok(format($$delete from forge.household_member where household_id = %s and profile_id = %L$$, :ada_hh, :'ada'),
  '23514', null, 'removing the last owner first is refused');

-- 21 to 32: Ada starts over. Pat's file in Storage doesn't stop her, nor
-- files of hers that no member could reach.
select tests.authenticate_as(:'ada'::uuid);
select lives_ok($$select gear.admin_start_over()$$, 'an admin owning her household alone starts over');
select tests.clear_authentication();
select is(pg_temp.has(:ada_hh, :'ada'::uuid), '0,0,0,0,0,0,0,0,0,0', 'everything in her old household is gone, and her kit requests');
select is((select count(*)::int from forge.household where id = :ada_hh), 0, 'and the household itself');
select is(pg_temp.has(:pat_hh, :'pat'::uuid), '2,3,1,1,1,1,1,1,1,1', 'Pat still has everything');
select is(pg_temp.pat_rows(:pat_hh), :'pat_before', 'row for row, his kit still shared with Ada');
select is((select count(*)::int from storage.objects where bucket_id = 'item-photos' and name = :pat_hh || '/1/pat-file.jpg'), 1, 'and his file');
select is((select count(*)::int from storage.objects where bucket_id = 'item-photos' and name like :ada_hh || '/%'), 2,
  'files no member could reach didn''t stop her, and stay where they were');
select is((select default_household_id from forge.profile_setting where profile_id = :'ada'::uuid), null, 'Ada has no default household now');
select is((select count(*)::int from gear.profile_setting where profile_id = :'ada'::uuid), 0, 'and no settings, so she isn''t set up');
select is((select is_admin from public.profile where id = :'ada'::uuid), true, 'she keeps her profile and is still an admin');
select tests.authenticate_as(:'ada'::uuid);
select is(gear.is_caller_set_up(), false, 'Gear treats her as not set up');
select throws_ok($$select gear.admin_start_over()$$, '22023', 'you have no household to start over from', 'nor start over again with nothing to delete');
select tests.clear_authentication();

-- 33 to 40: back in, as a new person.
select tests.authenticate_as(:'ada'::uuid);
select forge.ensure_profile() as new_hh \gset
select isnt(:new_hh, :ada_hh, 'the next load makes her a fresh household');
select is((select role from forge.household_member where household_id = :new_hh and profile_id = :'ada'::uuid), 'owner', 'which she owns');
select is(pg_temp.has(:new_hh, :'ada'::uuid), '0,0,0,0,0,0,0,0,1,0', 'and which is empty');
select lives_ok($$select gear.redeem_invite('')$$, 'an admin sets up again without an invite');
select is(gear.is_caller_set_up(), true, 'and is set up');
select is(gear.save_item('TEST Ada new lamp', 'lantern') > 0, true, 'and can add gear');
select is((select count(*)::int from forge.item where household_id = :new_hh), 1, 'into the new household');
select is((select count(*)::int from forge.collection c join forge.collection_share s on s.collection_id = c.id
           where s.profile_id = :'ada'::uuid and c.household_id = :pat_hh), 1, 'and still sees Pat''s shared kit');
select tests.clear_authentication();

select * from finish();
rollback;
