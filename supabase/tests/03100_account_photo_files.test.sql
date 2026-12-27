-- v1.15 (spec 2026-12-26, section 5): which photo files go with an account.
-- Ada is alone in her household. Pat shares theirs with Sam, who also has one of
-- their own. Nia never opened Gear. Every call is made as service_role, as the
-- Edge Functions make it, so its real rights are what is tested.
begin;
select plan(17);

select tests.create_user('apf-ada@example.test') as ada \gset
select tests.create_user('apf-pat@example.test') as pat \gset
select tests.create_user('apf-sam@example.test') as sam \gset
select tests.create_user('apf-nia@example.test') as nia \gset
insert into gear.profile_setting (profile_id) values (:'ada'::uuid), (:'pat'::uuid), (:'sam'::uuid);

-- Ada has a lamp with a photo.
select tests.authenticate_as(:'ada'::uuid);
select forge.ensure_profile();
select forge_private.get_default_household_id() as ada_hh \gset
select gear.save_item('TEST Ada lamp', 'lantern') as ada_item \gset
select format('%s/%s/%s.jpg', :ada_hh, :ada_item, gen_random_uuid()) as ada_file \gset
insert into gear.item_photo (item_id, storage_path) values (:ada_item, :'ada_file');
select tests.clear_authentication();
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select forge_private.get_default_household_id() as pat_hh \gset
select tests.clear_authentication();
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select forge_private.get_default_household_id() as sam_hh \gset
select tests.clear_authentication();
insert into forge.household_member (household_id, profile_id, role) values (:pat_hh, :'sam'::uuid, 'member');

-- The files: Ada's photo, one of hers with no photo row, and one of no known
-- shape; one that isn't in the photo bucket; one each of Pat's and Sam's; and
-- one in a folder whose name only starts like Ada's.
insert into storage.buckets (id, name) values ('apf-other', 'apf-other');
insert into storage.objects (bucket_id, name) values
  ('item-photos', :'ada_file'),
  ('item-photos', :'ada_hh' || '/999999/left-behind.jpg'),
  ('item-photos', :'ada_hh' || '/loose.jpg'),
  ('apf-other', :'ada_hh' || '/not-a-photo.jpg'),
  ('item-photos', :'pat_hh' || '/1/pat.jpg'),
  ('item-photos', :'sam_hh' || '/1/sam.jpg'),
  ('item-photos', :'ada_hh' || '0/1/longer.jpg');

create function pg_temp.files(p_who uuid) returns text language sql as $$
  select coalesce(string_agg(f, '|' order by n), 'none') from gear.account_photo_files(p_who) with ordinality u(f, n)
$$;
create function pg_temp.sorted(variadic p_names text[]) returns text language sql as $$
  select string_agg(n, '|' order by n collate "C") from unnest(p_names) n
$$;

-- 1 to 5: whose files come back.
select tests.authenticate_as_service_role();
select is(pg_temp.files(:'ada'::uuid),
  pg_temp.sorted(:'ada_file', :'ada_hh' || '/999999/left-behind.jpg', :'ada_hh' || '/loose.jpg'),
  'someone alone in their household: every photo file under it, with or without a photo row, and no other');
select is(pg_temp.files(:'pat'::uuid), 'none', 'a household with another member keeps its files, even when its owner is the one leaving');
select is(pg_temp.files(:'sam'::uuid), :'sam_hh' || '/1/sam.jpg', 'a member of someone else''s household gives up only their own household''s files');
select is(pg_temp.files(:'nia'::uuid), 'none', 'someone who never opened Gear has none');
select is(pg_temp.files(null), 'none', 'and nobody has none');
select tests.clear_authentication();

-- 6 and 7: the other member leaves, and then the household is Pat's alone.
delete from forge.household_member where household_id = :pat_hh and profile_id = :'sam'::uuid;
select tests.authenticate_as_service_role();
select is(pg_temp.files(:'pat'::uuid), :'pat_hh' || '/1/pat.jpg', 'once Pat is the only member, its files are theirs');
select is(pg_temp.files(:'sam'::uuid), :'sam_hh' || '/1/sam.jpg', 'and Sam''s stay Sam''s');
select tests.clear_authentication();

-- 8 to 10: at most 1,000 at a time, in name order, and the next ones after
-- those are gone. The last name goes in first, so the order isn't luck.
insert into storage.objects (bucket_id, name)
select 'item-photos', :'sam_hh' || '/2/' || lpad(n::text, 4, '0') || '.jpg' from generate_series(1004, 1, -1) n;
select tests.authenticate_as_service_role();
select is((select count(*)::int from gear.account_photo_files(:'sam'::uuid)), 1000, 'at most 1,000 names come back');
select is((select max(f collate "C") from gear.account_photo_files(:'sam'::uuid) f), :'sam_hh' || '/2/0999.jpg', 'the first 1,000 in name order');
select tests.clear_authentication();
-- Storage refuses a plain delete, so these ones move out of the way instead.
update storage.objects set bucket_id = 'apf-other' where bucket_id = 'item-photos'
  and name in (select f from gear.account_photo_files(:'sam'::uuid) f);
select tests.authenticate_as_service_role();
select is((select count(*)::int from gear.account_photo_files(:'sam'::uuid)), 5, 'and once those are gone, the rest');
select tests.clear_authentication();

-- 11 to 15: who may ask.
select tests.authenticate_as(:'ada'::uuid);
select throws_ok(format('select * from gear.account_photo_files(%L)', :'ada'), '42501', null, 'a signed-in person can''t ask, not even about themselves');
select throws_ok(format('select * from gear.account_photo_files(%L)', :'pat'), '42501', null, 'nor about anyone else');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select throws_ok(format('select * from gear.account_photo_files(%L)', :'ada'), '42501', null, 'nor can anon');
select tests.clear_authentication();
select is(
  (select string_agg(r || ':' || has_function_privilege(r, 'gear.account_photo_files(uuid)', 'execute'), ' ' order by n)
   from unnest(array['anon', 'authenticated', 'service_role']) with ordinality u(r, n)),
  'anon:false authenticated:false service_role:true', 'only service_role may run it');
select ok(not (select prosecdef from pg_catalog.pg_proc where oid = 'gear.account_photo_files(uuid)'::regprocedure),
  'and it runs with the caller''s rights, not its owner''s');

-- 16 and 17: why it is needed: deleting the account takes the household, and leaves the files.
delete from auth.users where id = :'ada'::uuid;
select is((select count(*)::int from forge.household where id = :ada_hh), 0, 'deleting the account deletes a household with no one left in it');
select is((select count(*)::int from storage.objects where bucket_id = 'item-photos' and starts_with(name, :'ada_hh' || '/')), 3,
  'but not its files, so they have to go first');

select * from finish();
rollback;
