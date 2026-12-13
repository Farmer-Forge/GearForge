-- v1.7 (spec 2026-12-12, photos, sections 4 and 7): photos of gear. Pat keeps
-- a tent and a pack; Sam is in another household; Vic is shared a kit of
-- Pat's; Sue, a suspended member, and Lee, a member never set up, are in
-- Pat's household.
begin;
select plan(55);

select tests.create_user('ph-pat@example.test') as pat \gset
select tests.create_user('ph-sam@example.test') as sam \gset
select tests.create_user('ph-vic@example.test') as vic \gset
select tests.create_user('ph-sue@example.test') as sue \gset
select tests.create_user('ph-lee@example.test') as lee \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'vic'::uuid), (:'sue'::uuid);

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Tent', 'tent') as tent \gset
select gear.save_item('TEST Pack', 'backpack') as pack \gset
select default_household_id as pat_hh from forge.profile_setting where profile_id = :'pat'::uuid \gset
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam tent', 'tent') as sam_tent \gset
select default_household_id as sam_hh from forge.profile_setting where profile_id = :'sam'::uuid \gset
select tests.clear_authentication();
insert into forge.household_member (household_id, profile_id, role) values (:pat_hh, :'sue'::uuid, 'member'), (:pat_hh, :'lee'::uuid, 'member');
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;
insert into forge.item (id, household_id, name) overriding system value values (2147483647, :pat_hh, 'TEST Big id') returning id as big \gset
select format('%s/%s/%s.jpg', :pat_hh, :tent, gen_random_uuid()) as p1,
       format('%s/%s/%s.jpg', :pat_hh, :tent, gen_random_uuid()) as p2,
       format('%s/%s/%s.jpg', :pat_hh, :pack, gen_random_uuid()) as p_pack,
       format('%s/%s/%s.jpg', :pat_hh, :big, gen_random_uuid()) as p_big,
       format('%s/%s/%s.jpg', :sam_hh, :sam_tent, gen_random_uuid()) as p_sam,
       format('%s/%s/%s.jpg', :sam_hh, :tent, gen_random_uuid()) as p_wrong_hh \gset

-- 1 to 12: Pat's photos, the main photo and the rules on rows.
select tests.authenticate_as(:'pat'::uuid);
insert into gear.item_photo (item_id, storage_path, caption) values (:tent, :'p1', 'TEST Front') returning id as ph1 \gset
insert into gear.item_photo (item_id, storage_path) values (:tent, :'p2') returning id as ph2 \gset
select is((select array_agg(is_main order by id) from gear.item_photo where item_id = :tent), array[true, false],
  'an item''s first photo becomes its main photo, the next doesn''t');
select is((select (created_by = :'pat'::uuid and created_at is not null) from gear.item_photo where id = :ph1), true, 'the server keeps its author and time');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path, is_main) values (%s, '%s/%s/%s.jpg', true)$$, :tent, :pat_hh, :tent, gen_random_uuid()), '42501', null,
  'a client can''t choose the main photo on insert');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path) values (%s, '%s')$$, :tent, :'p_pack'), '42501', null,
  'nor store a path for another item');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path) values (%s, '%s')$$, :tent, :'p_wrong_hh'), '42501', null,
  'nor a path naming another household');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path) values (%s, 'not/a/path.jpg')$$, :tent), '42501', null,
  'nor a malformed path');
select throws_ok(format($$update gear.item_photo set item_id = %s where id = %s$$, :pack, :ph1), '42501', null, 'a photo never moves to another item');
select throws_ok(format($$update gear.item_photo set storage_path = '%s' where id = %s$$, :'p_pack', :ph1), '42501', null, 'nor to another file');
select throws_ok(format($$update gear.item_photo set caption = repeat('x', 201) where id = %s$$, :ph1), '23514', null, 'a caption is at most 200 characters');
update gear.item_photo set is_main = true where id = :ph2;
select is((select array_agg(is_main order by id) from gear.item_photo where item_id = :tent), array[false, true],
  'making a photo main clears the item''s other main photo');
select throws_ok(format($$update gear.item_photo set is_main = false where id = %s$$, :ph2), '23514', null,
  'the main photo can''t be unset, only replaced');
delete from gear.item_photo where id = :ph2;
select is((select array_agg(is_main order by id) from gear.item_photo where item_id = :tent), array[true],
  'deleting the main photo makes the newest remaining photo main');

-- 13 to 14: at most 20 photos per item.
insert into gear.item_photo (item_id, storage_path)
  select :tent, format('%s/%s/%s.jpg', :pat_hh, :tent, gen_random_uuid()) from generate_series(1, 19);
select is((select count(*) from gear.item_photo where item_id = :tent), 20::bigint, 'an item holds 20 photos');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path) values (%s, '%s/%s/%s.jpg')$$, :tent, :pat_hh, :tent, gen_random_uuid()), '23514', null,
  'but not a 21st');
select tests.clear_authentication();

-- 15 to 22: gear.is_photo_path_mine answers membership, and never raises.
select tests.authenticate_as(:'pat'::uuid);
select is((select array_agg(coalesce(gear.is_photo_path_mine(p)::text, 'null') order by n) from unnest(array[
    null, '', 'abc/1/00000000-0000-0000-0000-000000000000.jpg', '1/abc/00000000-0000-0000-0000-000000000000.jpg',
    '../1/00000000-0000-0000-0000-000000000000.jpg', format('%s/%s/x.jpg', :pat_hh, :tent),
    format('%s/%s/00000000-0000-0000-0000-000000000000.png', :pat_hh, :tent), format('%s/%s/2/00000000-0000-0000-0000-000000000000.jpg', :pat_hh, :tent),
    format('0%s/%s/00000000-0000-0000-0000-000000000000.jpg', :pat_hh, :tent), format('%s/9999999999/00000000-0000-0000-0000-000000000000.jpg', :pat_hh),
    '99999999999/1/00000000-0000-0000-0000-000000000000.jpg']) with ordinality as t(p, n)),
  array['false','false','false','false','false','false','false','false','false','false','false'], 'a malformed path is false, never an error');
select is(gear.is_photo_path_mine(:'p1'), true, 'a path for an item of the caller''s household is true');
select is(gear.is_photo_path_mine(:'p_big'), true, 'including a ten-digit id within range');
select is(gear.is_photo_path_mine(:'p_sam'), false, 'a path for another household''s item is false');
select is(gear.is_photo_path_mine(:'p_wrong_hh'), false, 'and so is a path pairing an item with the wrong household');
select is(gear.is_photo_path_mine(format('%s/%s/%s.jpg', :pat_hh, 2147483646, gen_random_uuid())), false, 'and one for an item that doesn''t exist');
select tests.clear_authentication();
select tests.authenticate_as(:'sue'::uuid);
select is(gear.is_photo_path_mine(:'p1'), true, 'a suspended member is still a member to the helper');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select is(gear.is_photo_path_mine(:'p1'), false, 'someone outside the household is not');
select tests.clear_authentication();

-- 23 to 31: who else can read or change the rows.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.item_photo where item_id = :tent), 0::bigint, 'another household sees none of Pat''s photos');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path) values (%s, '%s')$$, :tent, :'p1'), '42501', null, 'nor adds one');
update gear.item_photo set caption = 'TEST Sneaky' where item_id = :tent;
delete from gear.item_photo where item_id = :tent;
select tests.clear_authentication();
select is((select count(*) from gear.item_photo where item_id = :tent and caption is distinct from 'TEST Sneaky'), 20::bigint, 'nor changes or deletes one');
select tests.authenticate_as(:'sue'::uuid);
select is((select count(*) from gear.item_photo where item_id = :tent), 20::bigint, 'a suspended member reads the household''s photos');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path) values (%s, '%s')$$, :pack, :'p_pack'), '42501', null, 'but can''t add one');
update gear.item_photo set caption = 'TEST Sneaky' where id = :ph1;
delete from gear.item_photo where id = :ph1;
select tests.clear_authentication();
select is((select caption from gear.item_photo where id = :ph1), 'TEST Front', 'nor change or delete one');
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
select is((select count(*) from gear.item_photo where item_id = :tent), 20::bigint, 'a member never set up reads them too');
select throws_ok(format($$insert into gear.item_photo (item_id, storage_path) values (%s, '%s')$$, :pack, :'p_pack'), '42501', null, 'but can''t add one');
update gear.item_photo set caption = 'TEST Sneaky' where id = :ph1;
delete from gear.item_photo where id = :ph1;
select tests.clear_authentication();
select is((select caption from gear.item_photo where id = :ph1), 'TEST Front', 'nor change or delete one');

-- 32 to 34: a collection share and anon.
insert into forge.collection (household_id, collection_type_id, name)
  select :pat_hh, id, 'TEST Shared kit' from forge.collection_type where key = 'kit' returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:tent, :kit);
insert into forge.collection_share (collection_id, profile_id, role) values (:kit, :'vic', 'viewer');
select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from forge.item where id = :tent), 1::bigint, 'Vic, shared a kit of Pat''s, sees the tent in it');
select is((select count(*) from gear.item_photo where item_id = :tent) + (select count(*)::int from (select gear.is_photo_path_mine(:'p1') as m) x where m),
  0::bigint, 'but none of its photos, and its paths aren''t Vic''s');
select tests.clear_authentication();
select ok(not has_table_privilege('anon', 'gear.item_photo', 'select')
          and not has_function_privilege('anon', 'gear.is_photo_path_mine(text)', 'execute')
          and not has_function_privilege('anon', 'gear.lock_item_photos(int)', 'execute'),
  'anon can''t read photos or call their functions');

-- 35 to 48: the files, as rows in storage.objects (no bytes). Storage refuses
-- direct deletes unless storage.allow_delete_query is on; with it on, the
-- delete policy decides, as it does for the Storage API.
select is((select (public, file_size_limit, allowed_mime_types)::text from storage.buckets where id = 'item-photos'),
  '(f,5242880,{image/jpeg})', 'the bucket is private, 5 MB, JPEG only');
select tests.authenticate_as(:'pat'::uuid);
select lives_ok(format($$insert into storage.objects (bucket_id, name) values ('item-photos', '%s')$$, :'p1'), 'a member uploads a file for the household''s item');
select throws_ok(format($$insert into storage.objects (bucket_id, name) values ('item-photos', '%s')$$, :'p_wrong_hh'), '42501', null,
  'but not under another household''s path');
select throws_ok($$insert into storage.objects (bucket_id, name) values ('item-photos', 'loose.jpg')$$, '42501', null, 'nor a malformed one');
update storage.objects set name = :'p2' where bucket_id = 'item-photos' and name = :'p1';
select is((select count(*) from storage.objects where bucket_id = 'item-photos' and name = :'p1'), 1::bigint, 'a file is never renamed or overwritten');
select tests.clear_authentication();
select tests.authenticate_as(:'sue'::uuid);
select is((select count(*) from storage.objects where bucket_id = 'item-photos' and name = :'p1'), 1::bigint, 'a suspended member reads the file');
select throws_ok(format($$insert into storage.objects (bucket_id, name) values ('item-photos', '%s')$$, :'p2'), '42501', null, 'but can''t upload one');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from storage.objects where bucket_id = 'item-photos'), 0::bigint, 'another household reads none of the files');
select tests.clear_authentication();
select tests.authenticate_as(:'vic'::uuid);
select is((select count(*) from storage.objects where bucket_id = 'item-photos'), 0::bigint, 'nor does a share viewer');
select tests.clear_authentication();
select tests.authenticate_as(:'lee'::uuid);
select throws_ok(format($$insert into storage.objects (bucket_id, name) values ('item-photos', '%s')$$, :'p2'), '42501', null,
  'a member never set up can''t upload a file');
select tests.clear_authentication();
set local storage.allow_delete_query = 'true';
select tests.authenticate_as(:'sam'::uuid);
delete from storage.objects where bucket_id = 'item-photos' and name = :'p1';
select tests.clear_authentication();
select is((select count(*) from storage.objects where bucket_id = 'item-photos' and name = :'p1'), 1::bigint, 'another household can''t delete the file');
select tests.authenticate_as(:'sue'::uuid);
delete from storage.objects where bucket_id = 'item-photos' and name = :'p1';
select tests.clear_authentication();
select is((select count(*) from storage.objects where bucket_id = 'item-photos' and name = :'p1'), 1::bigint, 'nor can a suspended member');
select tests.authenticate_as(:'lee'::uuid);
delete from storage.objects where bucket_id = 'item-photos' and name = :'p1';
select tests.clear_authentication();
select is((select count(*) from storage.objects where bucket_id = 'item-photos' and name = :'p1'), 1::bigint, 'nor a member never set up');
select tests.authenticate_as(:'pat'::uuid);
delete from storage.objects where bucket_id = 'item-photos' and name = :'p1';
select tests.clear_authentication();
select is((select count(*) from storage.objects where bucket_id = 'item-photos' and name = :'p1'), 0::bigint, 'a member deletes the household''s file');
reset storage.allow_delete_query;

-- 49 to 52: Make main and Delete as the app calls them (the item's lock first).
select tests.authenticate_as(:'pat'::uuid);
insert into gear.item_photo (item_id, storage_path) values (:pack, :'p_pack') returning id as pk1 \gset
insert into gear.item_photo (item_id, storage_path) values (:pack, format('%s/%s/%s.jpg', :pat_hh, :pack, gen_random_uuid())) returning id as pk2 \gset
select gear.make_item_photo_main(:pk2);
select is((select array_agg(is_main order by id) from gear.item_photo where item_id = :pack), array[false, true],
  'gear.make_item_photo_main makes a photo main and clears the other');
select gear.delete_item_photo(:pk2);
select is((select array_agg(is_main order by id) from gear.item_photo where item_id = :pack), array[true],
  'gear.delete_item_photo deletes it, and the remaining photo becomes main');
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select throws_ok(format('select gear.make_item_photo_main(%s)', :pk1), '42501', null, 'another household can''t make a photo main');
select gear.delete_item_photo(:pk1);
select tests.clear_authentication();
select is((select count(*) from gear.item_photo where id = :pk1 and is_main), 1::bigint, 'nor delete one');

-- 53 to 55: how it runs, and deleting an item.
select is((select array_agg(polcmd::text order by polcmd::text collate "C") from pg_policy where polrelid = 'storage.objects'::regclass and polname like '%item photo files'),
  array['a', 'd', 'r'], 'the bucket''s files have read, upload and delete policies, and no update policy');
select is((select count(*) from pg_proc where pronamespace = 'gear'::regnamespace and prosecdef
           and proname in ('is_photo_path_mine', 'lock_item_photos', 'before_item_photo_insert', 'before_item_photo_main', 'after_item_photo_delete',
                          'make_item_photo_main', 'delete_item_photo')),
  0::bigint, 'every photo function runs as the caller');
select tests.authenticate_as(:'pat'::uuid);
delete from forge.item where id = :tent;
select is((select count(*) from gear.item_photo where item_id = :tent), 0::bigint, 'deleting an item deletes its photos'' rows');
select tests.clear_authentication();

select * from finish();
rollback;
