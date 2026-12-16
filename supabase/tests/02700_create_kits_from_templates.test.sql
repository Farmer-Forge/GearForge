-- v1.9 (spec 2026-12-15, sections 5, 8 and 12): copying kit templates into a
-- person's own kits, and saving a new item with its library item. Pat copies
-- two kits that share a headlamp; Sam is in another household; Sue is
-- suspended; Lee never finished setup. The overlapping-sessions case needs
-- two connections, so the plan's Verify step checks it, not this file.
begin;
select plan(86);

select tests.create_user('ck-pat@example.test') as pat \gset
select tests.create_user('ck-sam@example.test') as sam \gset
select tests.create_user('ck-sue@example.test') as sue \gset
select tests.create_user('ck-lee@example.test') as lee \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid), (:'sue'::uuid);
update gear.library_item set is_active = false where key = 'whistle';

-- What a household has, to show that a refused call leaves nothing behind.
create function pg_temp.have() returns text language sql as $$
  select concat_ws(',', (select count(*) from forge.item), (select count(*) from forge.item_type), (select count(*) from forge.item_trait),
    (select count(*) from forge.collection), (select count(*) from forge.item_collection), (select count(*) from forge.item_collection_trait),
    (select count(*) from forge.collection_member), (select count(*) from gear.item_source), (select count(*) from gear.item_need),
    (select count(*) from gear.kit_request))
$$;
create temporary view gear_line with (security_invoker = true) as
  select i.id, i.name, ty.key as type_key, li.key as library_item, s.is_separate, n.item_id is not null as is_needed, i.household_id,
         coalesce((select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_bool::text), ',' order by tr.key collate "C")
                   from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = i.id), '') as traits
  from forge.item i
  left join forge.item_type it on it.item_id = i.id and it.is_primary
  left join forge.type ty on ty.id = it.type_id
  left join gear.item_source s on s.item_id = i.id
  left join gear.library_item li on li.id = s.library_item_id
  left join gear.item_need n on n.item_id = i.id;
create temporary view kit_line with (security_invoker = true) as
  select c.id as kit_id, c.name as kit, i.name as item, ic.quantity, coalesce(w.value_bool, false) as is_worn, i.id as item_id
  from forge.collection c
  join forge.item_collection ic on ic.collection_id = c.id
  join forge.item i on i.id = ic.item_id
  left join forge.item_collection_trait w on w.item_id = ic.item_id and w.collection_id = ic.collection_id
    and w.trait_id = (select id from forge.trait where key = 'worn');
grant select on gear_line, kit_line to authenticated;

select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam lamp', 'headlamp') as sam_lamp \gset
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile() as pat_hh \gset
select gear.save_item('TEST Typed tent', 'tent', '{"weight": 1500, "brand": "Zed"}') as typed \gset

-- The first run: two kits, a small kit, a shared lamp and a separate one.
select set_config('test.items', '[
  {"ref": "boat", "library_item": "race_kayak", "name": "  TEST Boat ", "brand": " Ace ", "weight_g": 13000.5},
  {"ref": "lamp", "library_item": "headlamp"},
  {"ref": "lamp2", "library_item": "headlamp", "is_separate": true, "name": null, "brand": "  ", "weight_g": null},
  {"ref": "gps", "library_item": "gps", "is_needed": true},
  {"ref": "band", "library_item": "bandages", "is_separate": true, "is_needed": false},
  {"ref": "gel", "library_item": "energy_gel"},
  {"ref": "tent", "library_item": "tent_2p", "item_id": ' || :typed || '}]', true) \g /dev/null
select set_config('test.kits', '[
  {"ref": "race", "name": " TEST Race kit ", "children": ["aid"],
   "entries": [{"item_ref": "boat", "quantity": 1}, {"item_ref": "lamp", "quantity": 2, "is_worn": true}, {"item_ref": "gps", "quantity": 1}]},
  {"ref": "aid", "name": "TEST Race aid", "entries": [{"item_ref": "band", "quantity": 3, "is_worn": false}, {"item_ref": "gel", "quantity": 4}]},
  {"ref": "float", "name": "TEST Float kit", "entries": [{"item_ref": "lamp", "quantity": 1}, {"item_ref": "lamp2", "quantity": 1}, {"item_ref": "tent", "quantity": 1}]}]', true) \g /dev/null
select '11111111-1111-4111-8111-111111111111' as req \gset
create temporary table first_call as
  select * from gear.create_kits_from_templates(:'req'::uuid, current_setting('test.items')::jsonb, current_setting('test.kits')::jsonb);
select is((select string_agg(kit_ref || ':' || was_already_done, ',' order by kit_ref collate "C") from first_call), 'aid:false,float:false,race:false',
  'the call returns each kit''s ref, newly made');
select collection_id as race from first_call where kit_ref = 'race' \gset
select collection_id as aid from first_call where kit_ref = 'aid' \gset
select collection_id as float from first_call where kit_ref = 'float' \gset
select results_eq(
  $$select c.name, t.key, c.household_id, c.is_active from first_call f join forge.collection c on c.id = f.collection_id
    join forge.collection_type t on t.id = c.collection_type_id order by c.name collate "C"$$,
  format($$values ('TEST Float kit'::text, 'kit'::text, %1$s, true), ('TEST Race aid', 'kit', %1$s, true), ('TEST Race kit', 'kit', %1$s, true)$$, :pat_hh),
  'they are active kits in Pat''s household, with their names trimmed');
select results_eq(
  $$select kit, item, quantity, is_worn from kit_line order by kit collate "C", item collate "C", quantity$$,
  $$values ('TEST Float kit'::text, 'Headlamp'::text, 1, false), ('TEST Float kit', 'Headlamp', 1, false), ('TEST Float kit', 'TEST Typed tent', 1, false),
           ('TEST Race aid', 'Bandages, assorted', 3, false), ('TEST Race aid', 'Energy gel', 4, false),
           ('TEST Race kit', 'GPS unit', 1, false), ('TEST Race kit', 'Headlamp', 2, true), ('TEST Race kit', 'TEST Boat', 1, false)$$,
  'with their gear, quantities and worn settings');
select is((select string_agg(parent_collection_id || '>' || child_collection_id, ',') from forge.collection_member), :race || '>' || :aid,
  'and the small kit inside the one that asked for it');
select results_eq(
  $$select name, type_key, library_item, is_separate, is_needed, traits from gear_line order by name collate "C", is_separate$$,
  $$values ('Bandages, assorted'::text, 'first_aid'::text, 'bandages'::text, true, false, ''::text),
           ('Energy gel', 'food', 'energy_gel', false, false, 'consumable=true'),
           ('GPS unit', 'navigation', 'gps', false, true, ''),
           ('Headlamp', 'headlamp', 'headlamp', false, false, ''),
           ('Headlamp', 'headlamp', 'headlamp', true, false, ''),
           ('TEST Boat', 'boat', 'race_kayak', false, false, 'brand=Ace,weight=13000.5'),
           ('TEST Typed tent', 'tent', 'tent_2p', false, false, 'brand=Zed,weight=1500')$$,
  'each piece is one item of the library''s type: shared ones once, separate ones twice, and hand-typed gear linked with its own values kept');
select is((select count(distinct item_id) from kit_line where item = 'Headlamp'), 2::bigint, 'the shared headlamp is the same item in both kits');
select is((select count(distinct created_by) || ':' || bool_and(created_by = auth.uid()) from forge.item), '1:true', 'and everything is Pat''s');

-- The same request again: the same kits, nothing made.
select pg_temp.have() as before \gset
select is((select string_agg(kit_ref || ':' || collection_id || ':' || was_already_done, ',' order by kit_ref collate "C")
           from gear.create_kits_from_templates(:'req'::uuid, current_setting('test.items')::jsonb, current_setting('test.kits')::jsonb)),
  'aid:' || :aid || ':true,float:' || :float || ':true,race:' || :race || ':true', 'the same request again returns the same kits, already done');
select is((select count(*) from gear.create_kits_from_templates(:'req'::uuid, '[]', null) where was_already_done), 3::bigint,
  'whatever else it carries');
select is(pg_temp.have(), :'before', 'and makes nothing');

-- Later, with gear already there.
select id as lamp from gear_line where library_item = 'headlamp' and not is_separate \gset
select id as gps from gear_line where library_item = 'gps' \gset
select lives_ok(format($$select * from gear.create_kits_from_templates(gen_random_uuid(),
  '[{"ref": "a", "library_item": "headlamp", "item_id": %s, "is_needed": true, "name": "TEST No", "weight_g": 5},
    {"ref": "b", "library_item": "gps", "item_id": %s, "is_needed": true}]',
  '[{"ref": "k", "name": "TEST Third", "entries": [{"item_ref": "a", "quantity": 1}, {"item_ref": "b", "quantity": 1}]}]')$$, :lamp, :gps),
  'another kit uses gear he has and gear he needs');
select is((select name || ':' || is_needed || ':' || traits from gear_line where id = :lamp), 'Headlamp:false:',
  'a kit never turns gear he has into a need, or changes its name or weight');
select is((select is_needed from gear_line where id = :gps), true, 'and what he needs he still needs');
select lives_ok(format($$select * from gear.create_kits_from_templates(gen_random_uuid(),
  '[{"ref": "b", "library_item": "gps", "item_id": %s, "is_needed": false}]',
  '[{"ref": "k", "name": "TEST Fourth", "entries": [{"item_ref": "b", "quantity": 1}]}]')$$, :gps), 'ticking it in a later run');
select is((select is_needed from gear_line where id = :gps), false, 'means he got it');
select lives_ok(format($$select * from gear.create_kits_from_templates(gen_random_uuid(),
  '[{"ref": "t", "library_item": "tent_4p", "item_id": %s}]',
  '[{"ref": "k", "name": "TEST Fifth", "entries": [{"item_ref": "t", "quantity": 1}]}]')$$, :typed), 'his tent stands in for a second library item');
select is((select library_item from gear_line where id = :typed), 'tent_2p', 'and keeps its first one');
select lives_ok($$select * from gear.create_kits_from_templates(gen_random_uuid(), '[]', '[{"ref": "k", "name": "TEST Empty"}]')$$, 'a kit may start empty');

-- Refusals. Each one is 22023 and leaves nothing behind.
select tests.clear_authentication();
insert into gear.item_source (item_id, library_item_id) select :sam_lamp, id from gear.library_item where key = 'headlamp';
insert into forge.household_member (household_id, profile_id, role)
  select household_id, :'pat'::uuid, 'member' from forge.item where id = :sam_lamp;
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item('TEST Archived lamp', 'headlamp') as archived \gset
update forge.item set is_active = false where id = :archived;
select is((select count(*) from forge.item where id = :sam_lamp), 1::bigint, 'Pat, now in Sam''s household too, can read Sam''s lamp');
select pg_temp.have() as before \gset
create temporary table refusal (n int generated always as identity, why text, items text, kits text);
insert into refusal (why, items, kits) values
  ('no kits', '[]', '[]'),
  ('kits that aren''t a list', '[]', '{"ref": "k"}'),
  ('kits left out', '[]', null),
  ('gear that isn''t a list', '{}', '[{"ref": "k", "name": "TEST k"}]'),
  ('gear left out', null, '[{"ref": "k", "name": "TEST k"}]'),
  ('gear that isn''t an object', '["a"]', '[{"ref": "k", "name": "TEST k"}]'),
  ('gear with no ref', '[{"library_item": "gps"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a gear ref used twice', '[{"ref": "a", "library_item": "gps"}, {"ref": "a", "library_item": "mug"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('an unknown library item', '[{"ref": "a", "library_item": "no_such_item"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('no library item', '[{"ref": "a"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a retired library item', '[{"ref": "a", "library_item": "whistle"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a retired library item for gear he has', format('[{"ref": "a", "library_item": "whistle", "item_id": %s}]', :lamp), '[{"ref": "k", "name": "TEST k"}]'),
  ('another household''s gear, even gear he can read', format('[{"ref": "a", "library_item": "headlamp", "item_id": %s}]', :sam_lamp), '[{"ref": "k", "name": "TEST k"}]'),
  ('archived gear', format('[{"ref": "a", "library_item": "headlamp", "item_id": %s}]', :archived), '[{"ref": "k", "name": "TEST k"}]'),
  ('gear that isn''t there', '[{"ref": "a", "library_item": "headlamp", "item_id": 2147483648}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('an item id that isn''t a number', format('[{"ref": "a", "library_item": "headlamp", "item_id": "%s"}]', :lamp), '[{"ref": "k", "name": "TEST k"}]'),
  ('a blank item name', '[{"ref": "a", "library_item": "gps", "name": "  "}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a brand that isn''t text', '[{"ref": "a", "library_item": "gps", "brand": 5}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a weight in text', '[{"ref": "a", "library_item": "gps", "weight_g": "90"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a weight of NaN', '[{"ref": "a", "library_item": "gps", "weight_g": "NaN"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a weight below 0', '[{"ref": "a", "library_item": "gps", "weight_g": -1}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a weight over 1000 kg', '[{"ref": "a", "library_item": "gps", "weight_g": 1000000.5}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a need that isn''t yes or no', '[{"ref": "a", "library_item": "gps", "is_needed": "yes"}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a separate that isn''t yes or no', '[{"ref": "a", "library_item": "gps", "is_separate": 1}]', '[{"ref": "k", "name": "TEST k"}]'),
  ('a kit with no ref', '[]', '[{"name": "TEST k"}]'),
  ('a kit ref used twice', '[]', '[{"ref": "k", "name": "TEST k"}, {"ref": "k", "name": "TEST k2"}]'),
  ('a kit with no name', '[]', '[{"ref": "k"}]'),
  ('a blank kit name', '[]', '[{"ref": "k", "name": " "}]'),
  ('a kit name that isn''t text', '[]', '[{"ref": "k", "name": 5}]'),
  ('entries that aren''t a list', '[]', '[{"ref": "k", "name": "TEST k", "entries": {}}]'),
  ('small kits that aren''t a list', '[]', '[{"ref": "k", "name": "TEST k", "children": "k"}]'),
  ('an entry for gear not in the call', '[]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 1}]}]'),
  ('a quantity of 0', '[{"ref": "a", "library_item": "gps"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 0}]}]'),
  ('a quantity of one and a half', '[{"ref": "a", "library_item": "gps"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 1.5}]}]'),
  ('a quantity in text', '[{"ref": "a", "library_item": "gps"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": "2"}]}]'),
  ('no quantity', '[{"ref": "a", "library_item": "gps"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a"}]}]'),
  ('a quantity past counting', '[{"ref": "a", "library_item": "gps"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 99999999999}]}]'),
  ('a worn that isn''t yes or no', '[{"ref": "a", "library_item": "gps"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 1, "is_worn": "yes"}]}]'),
  ('the same ref twice in a kit', '[{"ref": "a", "library_item": "gps"}]', '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 1}, {"item_ref": "a", "quantity": 1}]}]'),
  ('the same item twice in a kit by two refs', format('[{"ref": "a", "library_item": "headlamp", "item_id": %1$s}, {"ref": "b", "library_item": "headlamp", "item_id": %1$s}]', :lamp),
    '[{"ref": "k", "name": "TEST k", "entries": [{"item_ref": "a", "quantity": 1}, {"item_ref": "b", "quantity": 1}]}]'),
  ('a small kit not in the call', '[]', '[{"ref": "k", "name": "TEST k", "children": ["x"]}]'),
  ('a kit he has as a small kit', '[]', format('[{"ref": "k", "name": "TEST k", "children": ["%s"]}]', :race)),
  ('a kit inside itself', '[]', '[{"ref": "k", "name": "TEST k", "children": ["k"]}]'),
  ('a small kit in two kits', '[]', '[{"ref": "k", "name": "TEST k", "children": ["c"]}, {"ref": "k2", "name": "TEST k2", "children": ["c"]}, {"ref": "c", "name": "TEST c"}]'),
  ('a small kit twice in one', '[]', '[{"ref": "k", "name": "TEST k", "children": ["c", "c"]}, {"ref": "c", "name": "TEST c"}]'),
  ('a small kit that holds a kit', '[]', '[{"ref": "k", "name": "TEST k", "children": ["c"]}, {"ref": "c", "name": "TEST c", "children": ["d"]}, {"ref": "d", "name": "TEST d"}]'),
  ('51 kits', '[]', (select json_agg(json_build_object('ref', 'k' || g, 'name', 'TEST k' || g))::text from generate_series(1, 51) g)),
  ('1001 pieces of gear', (select json_agg(json_build_object('ref', 'a' || g, 'library_item', 'gps'))::text from generate_series(1, 1001) g), '[{"ref": "k", "name": "TEST k"}]');
select throws_ok(format('select * from gear.create_kits_from_templates(gen_random_uuid(), %L::jsonb, %L::jsonb)', items, kits), '22023', null, 'refused: ' || why)
from refusal order by n;
select throws_ok($$select * from gear.create_kits_from_templates(null, '[]', '[{"ref": "k", "name": "TEST k"}]')$$, '22023', null, 'refused: no request id');
select is(pg_temp.have(), :'before', 'and none of them left anything behind');

-- A refused call can be corrected and sent again with its id.
select '22222222-2222-4222-8222-222222222222' as req2 \gset
select throws_ok(format($$select * from gear.create_kits_from_templates(%L, '[]', '[{"ref": "k", "name": ""}]')$$, :'req2'), '22023', null, 'a refused call');
select is((select was_already_done from gear.create_kits_from_templates(:'req2'::uuid, '[]', '[{"ref": "k", "name": "TEST Fixed"}]')), false,
  'can be put right and sent again with the same id');
select throws_ok($$update gear.kit_request set result = '[]'$$, '42501', null, 'a finished call''s record can''t be changed');
select throws_ok($$delete from gear.kit_request$$, '42501', null, 'or deleted');
select tests.clear_authentication();

-- Someone else's request id, and people who may not.
select tests.authenticate_as(:'sam'::uuid);
select is((select count(*) from gear.kit_request), 0::bigint, 'nobody reads another person''s requests');
select throws_ok(format($$select * from gear.create_kits_from_templates(%L, '[]', '[{"ref": "k", "name": "TEST Sam kit"}]')$$, :'req'), '23505', null,
  'or uses one''s id');
select is((select count(*) from forge.collection where name = 'TEST Sam kit'), 0::bigint, 'and that saves nothing');
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
select tests.clear_authentication();
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;
select tests.authenticate_as(:'sue'::uuid);
select throws_ok($$select * from gear.create_kits_from_templates(gen_random_uuid(), '[]', '[{"ref": "k", "name": "TEST k"}]')$$, '42501', 'your access to Gear is paused', 'a suspended person makes no kits');
select throws_ok($$insert into gear.kit_request (request_id, result) values (gen_random_uuid(), '[]')$$, '42501', null, 'and records no request');
select tests.authenticate_as(:'lee'::uuid);
select throws_ok($$select * from gear.create_kits_from_templates(gen_random_uuid(), '[]', '[{"ref": "k", "name": "TEST k"}]')$$, '42501', 'finish setting up Gear first (during the beta it needs an invite)', 'nor does someone who never finished setup');
select tests.authenticate_as_anon();
select throws_ok($$select * from gear.create_kits_from_templates(gen_random_uuid(), '[]', '[{"ref": "k", "name": "TEST k"}]')$$, '42501', null, 'nor anyone signed out');
select tests.clear_authentication();

-- gear.save_item_with_location with a library item.
select tests.authenticate_as(:'pat'::uuid);
select gear.save_item_with_location('TEST Stove', 'stove', '{"weight": 70}', null, null, 'stove_canister') as stove \gset
select is((select type_key || ':' || library_item || ':' || is_separate || ':' || is_needed || ':' || traits from gear_line where id = :stove),
  'stove:stove_canister:false:false:weight=70', 'a new item is saved with its library item');
select gear.save_item_with_location('TEST Plain', 'stove', '{}', null) as plain \gset
select is((select library_item from gear_line where id = :plain), null, 'and without one when none is given');
select pg_temp.have() as before \gset
select throws_ok(format($$select gear.save_item_with_location('TEST Plain 2', 'stove', '{}', null, %s, 'stove_canister')$$, :plain), '22023', null, 'an item he has takes none');
select throws_ok($$select gear.save_item_with_location('TEST x', 'stove', '{}', null, null, 'no_such_item')$$, '22023', null, 'an unknown one is refused');
select is((select name from forge.item where id = :plain) || ':' || pg_temp.have(), 'TEST Plain:' || :'before', 'and neither saves anything');
select gear.save_item_with_location('TEST Stove 2', 'stove', '{}', null, :stove);
select is((select name || ':' || library_item from gear_line where id = :stove), 'TEST Stove 2:stove_canister', 'saving it again keeps its library item');
select tests.clear_authentication();

select * from finish();
rollback;
