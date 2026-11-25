-- gear.save_item: one transaction, under the caller's row level security.
-- Pat saves his own items; Sam is another household.
begin;
select plan(18);

select tests.create_user('si-pat@example.test') as pat \gset
select tests.create_user('si-sam@example.test') as sam \gset
-- v1.1: the gear functions serve only people who have finished setup (a
-- settings row), so both are set up here, by the owner, as setup would.
insert into gear.profile_setting (profile_id) values (:'pat'::uuid), (:'sam'::uuid);
create temporary view saved as
  select i.id, i.name, ty.key as type_key,
         (select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_bool::text, v.value_date::text), ','
                            order by tr.key collate "C")
          from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = i.id) as traits
  from forge.item i
  left join forge.item_type it on it.item_id = i.id and it.is_primary
  left join forge.type ty on ty.id = it.type_id;
grant select on saved to authenticated;

select tests.authenticate_as(:'sam'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST Sam stove', 'stove', '{"weight": 85}') as sam_item \gset
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile() as pat_household \gset

-- A new item: name, primary type and trait values, in the caller's household.
select gear.save_item('TEST canteen', 'water_container', '{"weight": 354, "brand": " Nalgene ", "model": "", "consumable": false}') as item \gset
select is((select name || '|' || type_key || '|' || traits from saved where id = :item),
  'TEST canteen|water_container|brand=Nalgene,weight=354',
  'a new item gets its type and its values; an empty string and false store no row; text is trimmed');
select is((select household_id from forge.item where id = :item), :pat_household, 'a new item goes to the caller''s default household');
select is((select created_by from forge.item where id = :item), :'pat'::uuid, 'and is stamped with the caller');
select is((select count(*) from forge.item_type where item_id = :item and is_primary), 1::bigint, 'it has one primary type');

-- Saving again replaces the name, the type and every value.
select is(gear.save_item('TEST water', 'water', '{"weight": 1000, "consumable": true}', :item), :item, 'saving an item returns its id');
select is((select name || '|' || type_key || '|' || traits from saved where id = :item),
  'TEST water|water|consumable=true,weight=1000', 'a save replaces the name, the type and all the values (the brand is gone)');
select is((select count(*) from forge.item_type where item_id = :item), 1::bigint, 'the old type is gone, not kept beside the new one');
select gear.save_item('TEST water', 'water', '{"weight": 1000, "consumable": false}', :item);
select is((select traits from saved where id = :item), 'weight=1000', 'false removes a boolean value');

-- A bad value rolls the whole save back.
select throws_ok(format($$select gear.save_item('TEST renamed', 'tent', '{"weight": "heavy"}', %s)$$, :item), '22P02', null,
  'a weight that is not a number is refused');
select is((select name || '|' || type_key || '|' || traits from saved where id = :item), 'TEST water|water|weight=1000',
  'and nothing of that save is kept: not the name, the type or the values');
select throws_ok($$select gear.save_item('TEST tarp', 'no_such_type', '{}')$$, '22023', null, 'an unknown type is refused');
select throws_ok($$select gear.save_item('TEST tarp', 'tarp', '{"worn": true}')$$, '22023', null,
  'a trait the type doesn''t offer is refused (worn belongs to list entries)');
select throws_ok($$select gear.save_item('  ', 'tarp', '{}')$$, '23514', null, 'an empty name is refused');
select is((select count(*) from forge.item where name like 'TEST tarp%' or btrim(name) = ''), 0::bigint, 'and the refused new items were not created');

-- Another household's item: refused before anything changes.
select throws_ok(format($$select gear.save_item('TEST stolen', 'tent', '{"weight": 1}', %s)$$, :sam_item), '42501', null,
  'saving another household''s item is refused');
select tests.clear_authentication();
select is((select name || '|' || type_key || '|' || traits from saved where id = :sam_item), 'TEST Sam stove|stove|weight=85',
  'and that item keeps its name, type and values');
select is((select count(*) from forge.item where name = 'TEST water'), 1::bigint, 'Pat''s item is still there once');

select tests.authenticate_as_anon();
select throws_ok($$select gear.save_item('TEST anon', 'tent', '{}')$$, '42501', null, 'anon cannot call save_item');
select tests.clear_authentication();

select * from finish();
rollback;
