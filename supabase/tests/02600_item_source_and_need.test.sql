-- v1.9 (spec 2026-12-15, sections 4, 6 and 12): where an item came from in the
-- library, what a person still needs, and what both do to weights, ticks and
-- care. Pat's kit: a tent of his own weight (1600), a headlamp at its typical
-- weight, hand-typed tape with none, and a stove he still needs. Vic sees the
-- kit through a share; Sam is in another household; Sue is suspended; Lee
-- never finished setup.
begin;
select plan(46);

select tests.create_user('src-pat@example.test') as pat \gset
select tests.create_user('src-vic@example.test') as vic \gset
select tests.create_user('src-sam@example.test') as sam \gset
select tests.create_user('src-sue@example.test') as sue \gset
select tests.create_user('src-lee@example.test') as lee \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'vic'::uuid), (:'sam'::uuid), (:'sue'::uuid);
update gear.library_item set weight_g = 80 where key = 'headlamp';
update gear.library_item set weight_g = 2000 where key = 'tent_2p';
update gear.library_item set weight_g = 90 where key = 'stove_canister';
select id as lib_headlamp from gear.library_item where key = 'headlamp' \gset
select id as lib_tent from gear.library_item where key = 'tent_2p' \gset
select id as lib_stove from gear.library_item where key = 'stove_canister' \gset

select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile() as pat_hh \gset
select gear.save_item('TEST Tent', 'tent', '{"weight": 1600}') as tent \gset
select gear.save_item('TEST Lamp', 'headlamp') as lamp \gset
select gear.save_item('TEST Tape', 'other') as tape \gset
select gear.save_item('TEST Stove', 'stove') as stove \gset
insert into forge.collection (collection_type_id, name) select id, 'TEST Kit' from forge.collection_type where key = 'kit' returning id as kit \gset
insert into forge.collection (collection_type_id, name) select id, 'TEST Trip' from forge.collection_type where key = 'trip' returning id as trip \gset
insert into forge.collection_member (parent_collection_id, child_collection_id) values (:trip, :kit);
insert into forge.item_collection (item_id, collection_id, quantity) values (:tent, :kit, 1), (:lamp, :kit, 2), (:tape, :kit, 1), (:stove, :kit, 1);
select results_eq(format('select * from gear.list_weight(%s)', :kit),
  $$values (1600::numeric, 1600::numeric, 0::numeric, 0::numeric, 4, 0, 3, 0, 0, 0::numeric)$$,
  'a list with no library gear adds up as it always did');

-- Linking gear to the library, and needing some of it.
select lives_ok(format($$insert into gear.item_source (item_id, library_item_id) values (%s, %s), (%s, %s), (%s, %s)$$,
  :tent, :lib_tent, :lamp, :lib_headlamp, :stove, :lib_stove), 'Pat links his gear to library items');
select is((select string_agg(is_separate::text, ',') from gear.item_source where item_id in (:tent, :lamp, :stove)), 'false,false,false',
  'which other kits may share unless told otherwise');
select lives_ok(format($$insert into gear.item_need (item_id) values (%s)$$, :stove), 'and marks one as still needed');

-- The weight rule: his own, else the typical one, else none.
select results_eq(
  format($$select item_name, weight_g, line_weight_g, is_typical_weight, is_needed from gear.list_contents(%s) order by item_name collate "C"$$, :kit),
  $$values ('TEST Lamp'::text, 80::numeric, 160::numeric, true, false),
           ('TEST Stove', 90, 90, true, true),
           ('TEST Tape', null, null, false, false),
           ('TEST Tent', 1600, 1600, false, false)$$,
  'a weight of his own wins, then the library''s, then none; and what he needs is marked');
select results_eq(format('select * from gear.list_weight(%s)', :kit),
  $$values (1760::numeric, 1760::numeric, 0::numeric, 0::numeric, 3, 0, 1, 1, 1, 90::numeric)$$,
  'needed gear is out of every figure but its own two, and one counted weight is typical');
select results_eq(format('select * from gear.list_weight(%s)', :trip),
  $$values (1760::numeric, 1760::numeric, 0::numeric, 0::numeric, 3, 0, 1, 1, 1, 90::numeric)$$,
  'a trip that takes the kit adds up the same');
select gear.save_item('TEST Lamp', 'headlamp', '{"weight": 0}', :lamp);
select is((select weight_g || ':' || is_typical_weight from gear.list_contents(:kit) where item_id = :lamp), '0:false',
  'a weight of 0 is a weight of his own, not a missing one');
select gear.save_item('TEST Lamp', 'headlamp', '{"weight": 101}', :lamp);
select is((select weight_g || ':' || is_typical_weight from gear.list_contents(:kit) where item_id = :lamp), '101:false', 'so is any other');
select gear.save_item('TEST Lamp', 'headlamp', '{}', :lamp);
select is((select weight_g || ':' || is_typical_weight from gear.list_contents(:kit) where item_id = :lamp), '80:true',
  'and taking it out goes back to the typical one: saving an item keeps its link');
insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool)
  select :stove, :kit, id, true from forge.trait where key = 'worn';
select is((select worn_g || ':' || needed_g from gear.list_weight(:kit)), '0:90', 'worn gear he needs is in no worn weight either');

-- Ticks on gear he needs.
select forge.set_item_checked(:trip, :tent, true);
select forge.set_item_checked(:trip, :lamp, true);
select is((select checked_count from gear.list_weight(:trip)), 2, 'two things are ticked');
select lives_ok(format($$insert into gear.item_need (item_id) values (%s)$$, :lamp), 'marking a ticked one as needed');
select is((select count(*) from forge.collection_check where item_id = :lamp), 0::bigint, 'takes its tick off');
select is((select checked_count || ':' || item_count || ':' || needed_count from gear.list_weight(:trip)), '1:2:2', 'and out of the counts');
select is((select count(*) from forge.collection_check where item_id = :tent), 1::bigint, 'and nothing else''s');
select forge.set_item_checked(:trip, :lamp, true);
select is((select (checked_at is null)::text from gear.list_contents(:trip) where item_id = :lamp), 'true', 'a tick made through the API on needed gear isn''t reported');
select is((select checked_count from gear.list_weight(:trip)), 1, 'or counted');
select lives_ok(format($$delete from gear.item_need where item_id = %s$$, :lamp), 'Got it: the need goes');
select is((select (checked_at is null)::text || ':' || is_needed from gear.list_contents(:trip) where item_id = :lamp), 'true:false', 'and the lamp starts unticked');
select throws_ok($$select gear.clear_item_ticks()$$, '42501', null, 'nobody can call the trigger''s function');

-- What is due leaves out gear he doesn't have.
insert into gear.care_task (item_id, title, interval_days, starts_on) values (:stove, 'TEST Clean', 30, '2026-01-01'), (:tent, 'TEST Seal', 30, '2026-01-01');
select is((select string_agg(title || ':' || next_due_on, ',') from gear.care_due where item_id in (:stove, :tent)), 'TEST Seal:2026-01-31',
  'care on needed gear isn''t due');
select is((select count(*) from gear.care_task where item_id = :stove), 1::bigint, 'but the task stays');

-- What can't be written.
select throws_ok(format($$update gear.item_source set is_separate = true where item_id = %s$$, :lamp), '42501', null, 'a link is never changed');
select throws_ok(format($$delete from gear.item_source where item_id = %s$$, :lamp), '42501', null, 'or removed');
select throws_ok(format($$insert into gear.item_source (item_id, library_item_id) values (%s, %s)$$, :lamp, :lib_tent), '23505', null, 'or added twice');
select throws_ok(format($$update gear.item_need set item_id = %s$$, :tape), '42501', null, 'a need never moves');
select throws_ok(format($$insert into gear.item_need (item_id, created_at) values (%s, '2020-01-01')$$, :tape), '42501', null, 'and its time is not writable');
select tests.clear_authentication();
insert into forge.collection_share (collection_id, profile_id, role) values (:kit, :'vic'::uuid, 'editor');

-- Vic, who the kit is shared with (as an editor, the most a share gives):
-- reads both, so his totals are Pat's, and writes neither.
select tests.authenticate_as(:'vic'::uuid);
select forge.ensure_profile();
select is((select count(*) from gear.item_source) || ':' || (select count(*) from gear.item_need), '3:1', 'someone the kit is shared with reads its links and needs');
select is((select total_g || ':' || typical_count || ':' || needed_g from gear.list_weight(:kit)), '1760:1:90', 'so the kit adds up the same for them');
select throws_ok(format($$insert into gear.item_need (item_id) values (%s)$$, :tent), '42501', null, 'but can''t mark Pat''s gear as needed');
delete from gear.item_need;
select throws_ok(format($$insert into gear.item_source (item_id, library_item_id) values (%s, %s)$$, :tape, :lib_tent), '42501', null, 'or link it');
select tests.clear_authentication();
select is((select count(*) from gear.item_need where item_id = :stove), 1::bigint, 'or get it for him');

-- Another household.
select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select is((select count(*) from gear.item_source) || ':' || (select count(*) from gear.item_need), '0:0', 'another household reads no links and no needs');
select throws_ok(format($$insert into gear.item_need (item_id) values (%s)$$, :tent), '42501', null, 'and adds no need');
select throws_ok(format($$insert into gear.item_source (item_id, library_item_id) values (%s, %s)$$, :tape, :lib_tent), '42501', null, 'and no link');
delete from gear.item_need;
select tests.clear_authentication();
select is((select count(*) from gear.item_need where item_id = :stove), 1::bigint, 'and removes none');

-- Suspended, never set up, and anon.
select tests.authenticate_as(:'sue'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sue tent', 'tent') as sue_tent \gset
insert into gear.item_need (item_id) values (:sue_tent);
select tests.clear_authentication();
update gear.profile_setting set is_suspended = true where profile_id = :'sue'::uuid;
select tests.authenticate_as(:'sue'::uuid);
select throws_ok(format($$insert into gear.item_source (item_id, library_item_id) values (%s, %s)$$, :sue_tent, :lib_tent), '42501', null, 'a suspended person links nothing');
delete from gear.item_need;
select tests.clear_authentication();
select is((select count(*) from gear.item_need where item_id = :sue_tent), 1::bigint, 'and removes no need');
delete from gear.item_need where item_id = :sue_tent;
select tests.authenticate_as(:'sue'::uuid);
select throws_ok(format($$insert into gear.item_need (item_id) values (%s)$$, :sue_tent), '42501', null, 'and adds none');
select tests.authenticate_as(:'lee'::uuid);
select forge.ensure_profile();
insert into forge.item (name) values ('TEST Lee tent') returning id as lee_tent \gset
select throws_ok(format($$insert into gear.item_need (item_id) values (%s)$$, :lee_tent), '42501', null, 'someone who never finished setup needs nothing');
select throws_ok(format($$insert into gear.item_source (item_id, library_item_id) values (%s, %s)$$, :lee_tent, :lib_tent), '42501', null, 'and links nothing');
select tests.clear_authentication();

-- Both go with their item, and with the whole account.
select tests.authenticate_as(:'pat'::uuid);
select forge.set_item_checked(:trip, :tent, true);
delete from forge.item where id = :stove;
select tests.clear_authentication();
select is((select count(*) from gear.item_source where item_id = :stove) || ':' || (select count(*) from gear.item_need where item_id = :stove), '0:0',
  'deleting an item takes its link and its need with it');
insert into gear.item_need (item_id) values (:tent);
delete from forge.household where id = :pat_hh;
select is((select count(*) from gear.item_source where item_id in (:tent, :lamp)) || ':' || (select count(*) from gear.item_need where item_id = :tent), '0:0',
  'and deleting the household, with nobody signed in, takes the rest');
select ok(not has_table_privilege('anon', 'gear.item_source', 'select') and not has_table_privilege('anon', 'gear.item_need', 'select'),
  'anon reads neither');
select ok(not has_table_privilege('authenticated', 'gear.item_need', 'update') and not has_table_privilege('authenticated', 'gear.item_source', 'update, delete'),
  'and nobody updates them');

select * from finish();
rollback;
