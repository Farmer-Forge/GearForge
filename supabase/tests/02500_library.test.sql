-- v1.9 (spec 2026-12-15, sections 4 and 12): the gear library and the kit
-- templates: what they hold, who reads them, and how they are corrected.
-- The counts and checksums come from the content file the spec approved, not
-- from the migration. A later migration that corrects the library changes
-- them here in the same step.
begin;
select plan(34);

-- What the migrations loaded, one line per row.
create temporary view library_line as
  select 'types' as part, ty.key || '|' || ty.name as line from forge.type ty
  where ty.key in ('hammock', 'camp_furniture', 'cooler', 'lantern', 'rope_hardware', 'safety_signal', 'boat_accessory', 'vehicle_gear', 'rv_gear')
  union all
  select 'items', concat_ws('|', li.key, li.name, ty.key, li.weight_g, li.is_consumable::text)
  from gear.library_item li join forge.type ty on ty.id = li.type_id
  union all
  select 'kits', concat_ws('|', k.key, k.name, k.description, k.group_name, k.sort_order, k.is_always_separate::text)
  from gear.kit_template k
  union all
  select 'entries', concat_ws('|', k.key, li.key, e.quantity, e.is_worn::text, e.sort_order)
  from gear.kit_template_entry e
  join gear.kit_template k on k.id = e.kit_template_id
  join gear.library_item li on li.id = e.library_item_id
  union all
  select 'members', concat_ws('|', p.key, c.key, m.copy_name, m.sort_order)
  from gear.kit_template_member m
  join gear.kit_template p on p.id = m.parent_kit_template_id
  join gear.kit_template c on c.id = m.child_kit_template_id;

select results_eq(
  $$select part, count(*)::int from library_line group by part order by part collate "C"$$,
  $$values ('entries', 285), ('items', 199), ('kits', 16), ('members', 17), ('types', 9)$$,
  'the library holds what the content file holds: the counts');
select is((select md5(string_agg(line, E'\n' order by line collate "C")) from library_line where part = 'types'),
  'a7b3ba4c333e1ae3bcb485194f4cd310', 'every new gear type, key and name');
select is((select md5(string_agg(line, E'\n' order by line collate "C")) from library_line where part = 'items'),
  'ef35e4e2cccb790e521e2b37a8c775fd', 'every library item: key, name, type, weight and consumable');
select is((select md5(string_agg(line, E'\n' order by line collate "C")) from library_line where part = 'kits'),
  '244886a4a518b0443b27821891295acb', 'every kit template: name, description, group, order and whether it is always separate');
select is((select md5(string_agg(line, E'\n' order by line collate "C")) from library_line where part = 'entries'),
  '6bf18877e6f7657ab34e7f12ce2374cb', 'every entry: kit, item, quantity, worn and order');
select is((select md5(string_agg(line, E'\n' order by line collate "C")) from library_line where part = 'members'),
  '3442a7c2011cc370b64cd0182d797c46', 'every small kit inside a kit, with the name its copy gets');
select is((select count(*) from gear.library_item where not is_active), 0::bigint, 'every library item starts active');

-- The new types offer what an admin's new type offers, in the same order.
select is(
  (select string_agg(distinct x.traits, ' / ') from (
     select string_agg(tr.key || ':' || tt.sort_order || ':' || tt.is_required, ',' order by tt.sort_order, tr.key collate "C") as traits
     from forge.type ty join forge.type_trait tt on tt.type_id = ty.id join forge.trait tr on tr.id = tt.trait_id
     where ty.key in ('hammock', 'camp_furniture', 'cooler', 'lantern', 'rope_hardware', 'safety_signal', 'boat_accessory', 'vehicle_gear', 'rv_gear')
     group by ty.id) x),
  'weight:1:false,brand:2:false,model:3:false,consumable:4:false,purchase_date:10:false,purchase_price:11:false,vendor:12:false,serial_number:13:false,warranty_until:14:false,condition:15:false,manual_url:16:false',
  'each new type offers the 11 traits an admin''s new type gets');
select tests.create_user('lib-ada@example.test') as ada \gset
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);
update public.profile set is_admin = true where id = :'ada'::uuid;
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_add_type('TEST Library type') as x \gset
select tests.clear_authentication();
select is(
  (select string_agg(tr.key || ':' || tt.sort_order, ',' order by tt.sort_order) from forge.type ty
   join forge.type_trait tt on tt.type_id = ty.id join forge.trait tr on tr.id = tt.trait_id where ty.name = 'TEST Library type'),
  (select string_agg(tr.key || ':' || tt.sort_order, ',' order by tt.sort_order) from forge.type ty
   join forge.type_trait tt on tt.type_id = ty.id join forge.trait tr on tr.id = tt.trait_id where ty.key = 'cooler'),
  'the same ones, in the same order, as gear.admin_add_type gives');

-- The content's own rules.
select is((select string_agg(li.key || ': ' || tr.key, ', ') from gear.library_item li
           join forge.trait tr on tr.key in ('weight', 'brand') or (tr.key = 'consumable' and li.is_consumable)
           where not exists (select 1 from forge.type_trait tt where tt.type_id = li.type_id and tt.trait_id = tr.id)),
  null, 'every library item''s type offers a weight and a brand, and consumable when the item is one');
select is((select string_agg(p.key || ' > ' || c.key, ', ') from gear.kit_template_member m
           join gear.kit_template p on p.id = m.parent_kit_template_id join gear.kit_template c on c.id = m.child_kit_template_id
           where exists (select 1 from gear.kit_template_member m2 where m2.parent_kit_template_id = m.child_kit_template_id)),
  null, 'kit templates nest one level: none inside another holds one');
select is((select string_agg(k.key || ': ' || li.key, ', ') from gear.kit_template_member m
           join gear.kit_template_entry a on a.kit_template_id = m.parent_kit_template_id
           join gear.kit_template_entry b on b.kit_template_id = m.child_kit_template_id and b.library_item_id = a.library_item_id
           join gear.kit_template k on k.id = a.kit_template_id join gear.library_item li on li.id = a.library_item_id),
  null, 'no item is both in a kit template and in a small kit inside it');
select is((select string_agg(key, ',' order by key collate "C") from gear.kit_template where is_always_separate),
  'first_aid_backpacking,first_aid_paddling,first_aid_race,first_aid_vehicle,repair_backpacking,repair_paddling',
  'the first aid and repair kits, and only those, always get gear of their own');
select is((select string_agg(k.key, ',') from gear.kit_template k
           where not exists (select 1 from gear.kit_template_entry e where e.kit_template_id = k.id)), null, 'no kit template is empty');
select is((select sum(li.weight_g * e.quantity) from gear.kit_template_entry e join gear.library_item li on li.id = e.library_item_id
           join gear.kit_template k on k.id = e.kit_template_id where k.key = 'kayak_race'
              or k.id in (select m.child_kit_template_id from gear.kit_template_member m
                          join gear.kit_template p on p.id = m.parent_kit_template_id where p.key = 'kayak_race')),
  24155::numeric, 'the kayak race kit weighs what the content file adds up to, small kits included');

-- Who may read and write: any signed-in person reads, nobody writes.
select tests.create_user('lib-new@example.test') as newcomer \gset
select tests.authenticate_as(:'newcomer'::uuid);
select is((select (select count(*) from gear.library_item) || ',' || (select count(*) from gear.kit_template) || ','
                  || (select count(*) from gear.kit_template_entry) || ',' || (select count(*) from gear.kit_template_member)),
  '199,16,285,17', 'any signed-in person reads the whole library, even before setup');
select throws_ok($$insert into gear.library_item (key, name, type_id, weight_g) values ('test_x', 'TEST x', 1, 1)$$, '42501', null, 'nobody adds a library item');
select throws_ok($$update gear.library_item set weight_g = 1$$, '42501', null, 'or changes one');
select throws_ok($$delete from gear.library_item$$, '42501', null, 'or deletes one');
select throws_ok($$update gear.kit_template set name = 'TEST x'$$, '42501', null, 'or changes a kit template');
select throws_ok($$delete from gear.kit_template_entry$$, '42501', null, 'or what it holds');
select throws_ok($$delete from gear.kit_template_member$$, '42501', null, 'or its small kits');
select tests.clear_authentication();
select is(
  (select string_agg(t || ':' || p, ', ' order by t, p) from unnest(array['library_item', 'kit_template', 'kit_template_entry', 'kit_template_member']) t,
     unnest(array['insert', 'update', 'delete', 'truncate', 'references', 'trigger']) p
   where has_table_privilege('authenticated', 'gear.' || t, p)),
  null, 'authenticated has no privilege on the library tables but select');
select is((select array_agg(tablename::text order by tablename collate "C") from pg_catalog.pg_policies
           where schemaname = 'gear' and (qual = 'true' or with_check = 'true')),
  array['kit_template', 'kit_template_entry', 'kit_template_member', 'library_item'],
  'and they are the only gear tables with a policy that lets everyone read');

-- The tables' own checks.
select throws_ok($$insert into gear.library_item (key, name, type_id, weight_g) select 'test_zero', 'TEST zero', id, 0 from forge.type where key = 'tent'$$,
  '23514', null, 'a library item weighs more than nothing');
select throws_ok($$insert into gear.kit_template_member select id, id, 'TEST loop' from gear.kit_template where key = 'rv'$$, '23514', null,
  'a kit template can''t hold itself');
select throws_ok($$delete from gear.library_item where key = 'headlamp'$$, '23503', null, 'a library item a template uses can''t be deleted');

-- Correcting the library, as a later migration would: a weight, and a retired
-- item. Pat has a library headlamp, one of the same with its own weight, and
-- a library whistle.
select tests.create_user('lib-pat@example.test') as pat \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid);
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item_with_location('TEST Lamp', 'headlamp', '{}', null, null, 'headlamp') as lamp \gset
select gear.save_item_with_location('TEST Weighed lamp', 'headlamp', '{"weight": 100}', null, null, 'headlamp') as weighed \gset
select gear.save_item_with_location('TEST Whistle', 'safety_signal', '{}', null, null, 'whistle') as whistle \gset
insert into forge.collection (collection_type_id, name) select id, 'TEST Kit' from forge.collection_type where key = 'kit' returning id as kit \gset
insert into forge.item_collection (item_id, collection_id) values (:lamp, :kit), (:weighed, :kit), (:whistle, :kit);
select tests.clear_authentication();
select weight_g as whistle_g from gear.library_item where key = 'whistle' \gset
update gear.library_item set weight_g = 95 where key = 'headlamp';
update gear.library_item set is_active = false where key = 'whistle';
select tests.authenticate_as(:'pat'::uuid);
select is((select string_agg(item_name || ':' || weight_g, ',' order by item_name collate "C") from gear.list_contents(:kit)),
  'TEST Lamp:95,TEST Weighed lamp:100,TEST Whistle:' || :whistle_g,
  'a corrected typical weight reaches gear never weighed and no other, and gear from a retired item keeps its weight');
select is((select total_g from gear.list_weight(:kit)), 195 + :whistle_g::numeric, 'and the total follows');
select throws_ok($$select gear.save_item_with_location('TEST Second whistle', 'safety_signal', '{}', null, null, 'whistle')$$, '22023', null,
  'a retired library item can''t be used for new gear');
select throws_ok($$select * from gear.create_kits_from_templates(gen_random_uuid(),
    '[{"ref": "a", "library_item": "whistle"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 1}]}]')$$, '22023', null,
  'or in a new kit');
select tests.clear_authentication();
select ok((select updated_at >= created_at from gear.library_item where key = 'headlamp'), 'a correction keeps the creation time');
select is((select count(*) from gear.item_source s join gear.library_item li on li.id = s.library_item_id where li.key = 'whistle' and s.item_id = :whistle), 1::bigint,
  'and the link from the gear to the retired item stays');
select throws_ok($$delete from gear.library_item where key = 'whistle'$$, '23503', null, 'which is why a library item is never deleted');

select * from finish();
rollback;
