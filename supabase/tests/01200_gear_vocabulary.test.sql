-- GearForge's vocabulary (spec section 5), looked up by key. v1.3 (spec
-- 2026-11-27): the standard four come first (sort orders 1 to 4); the detail
-- traits after them are checked in 01900.
begin;
select plan(6);

select results_eq(
  $$select key::text, name::text from forge.collection_type where key in ('trip', 'kit') order by key collate "C"$$,
  $$values ('kit'::text, 'Kit'::text), ('trip', 'Trip')$$,
  'the two list kinds exist');

select results_eq(
  $$select key::text, data_type::text, coalesce(unit, '')::text from forge.trait
    where key in ('weight', 'brand', 'model', 'consumable', 'worn', 'trip_start', 'trip_end')
    order by key collate "C"$$,
  $$values ('brand'::text, 'text'::text, ''::text), ('consumable', 'boolean', ''), ('model', 'text', ''),
           ('trip_end', 'date', ''), ('trip_start', 'date', ''), ('weight', 'number', 'g'), ('worn', 'boolean', '')$$,
  'the seven traits exist with the right data_type, and weight is in grams');

select results_eq(
  $$select string_agg(key, ',' order by key collate "C") from forge.type
    where key in ('tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
                  'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
                  'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
                  'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')$$,
  $$values ('backpack,bivy,boat,clothing,cookware,dry_bag,electronics,first_aid,food,footwear,fuel,headlamp,knife_tool,navigation,other,paddle,pfd,pillow,quilt,rain_gear,repair_kit,sleeping_bag,sleeping_pad,spray_skirt,stove,stuff_sack,tarp,tent,toiletries,utensil,water,water_container,water_filter'::text)$$,
  'all 33 starting types exist');

select is(
  (select array_agg(ty.key::text order by ty.key collate "C") from forge.type ty
   where ty.key in ('tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
                    'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
                    'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
                    'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')
     and (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
          where tt.type_id = ty.id and not tt.is_required and tt.sort_order < 10) is distinct from 'weight,brand,model,consumable'),
  null, 'every starting type offers weight, brand, model and consumable first, in that order, none required');

select is(
  (select count(*) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
   where tr.key in ('worn', 'trip_start', 'trip_end')),
  0::bigint, 'worn and the trip dates are not item traits: no type offers them');

select tests.authenticate_as(tests.create_user('vocab-reader@example.test'));
select is((select count(*) from forge.type where key = 'tent'), 1::bigint, 'any signed-in person reads the vocabulary');
select tests.clear_authentication();

select * from finish();
rollback;
