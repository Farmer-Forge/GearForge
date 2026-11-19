-- GearForge's vocabulary (spec section 5): two list kinds, seven traits, and
-- the starting list of gear types, each offering weight, brand, model and
-- consumable. Data, not objects: it goes into ForgeDB's vocabulary tables,
-- which are global to the project, so it reaches the hosted project with the
-- migrations. Everything refers to vocabulary by key and skips rows that
-- already exist, so re-running it changes nothing. Adding types later is a
-- new migration.

insert into forge.collection_type (key, name) values
  ('trip', 'Trip'),
  ('kit', 'Kit')
on conflict (key) do nothing;

-- Weight is always stored in grams; the app converts for display.
insert into forge.trait (key, label, data_type, unit) values
  ('weight', 'Weight', 'number', 'g'),
  ('brand', 'Brand', 'text', null),
  ('model', 'Model', 'text', null),
  ('consumable', 'Consumable', 'boolean', null),
  ('worn', 'Worn', 'boolean', null),
  ('trip_start', 'Start date', 'date', null),
  ('trip_end', 'End date', 'date', null)
on conflict (key) do nothing;

insert into forge.type (key, name) values
  ('tent', 'Tent'),
  ('tarp', 'Tarp'),
  ('bivy', 'Bivy'),
  ('sleeping_bag', 'Sleeping bag'),
  ('quilt', 'Quilt'),
  ('sleeping_pad', 'Sleeping pad'),
  ('pillow', 'Pillow'),
  ('backpack', 'Backpack'),
  ('dry_bag', 'Dry bag'),
  ('stuff_sack', 'Stuff sack'),
  ('stove', 'Stove'),
  ('cookware', 'Cookware'),
  ('utensil', 'Utensil'),
  ('water_filter', 'Water filter'),
  ('water_container', 'Water container'),
  ('fuel', 'Fuel'),
  ('food', 'Food'),
  ('water', 'Water'),
  ('clothing', 'Clothing'),
  ('rain_gear', 'Rain gear'),
  ('footwear', 'Footwear'),
  ('headlamp', 'Headlamp'),
  ('navigation', 'Navigation'),
  ('first_aid', 'First aid'),
  ('repair_kit', 'Repair kit'),
  ('boat', 'Boat'),
  ('paddle', 'Paddle'),
  ('pfd', 'PFD'),
  ('spray_skirt', 'Spray skirt'),
  ('toiletries', 'Toiletries'),
  ('electronics', 'Electronics'),
  ('knife_tool', 'Knife or tool'),
  ('other', 'Other')
on conflict (key) do nothing;

-- Every type offers the same four item traits, none required.
insert into forge.type_trait (type_id, trait_id, is_required, sort_order)
select ty.id, tr.id, false, v.sort_order
from forge.type ty
cross join (values ('weight', 1), ('brand', 2), ('model', 3), ('consumable', 4)) as v (trait_key, sort_order)
join forge.trait tr on tr.key = v.trait_key
where ty.key in (
  'tent', 'tarp', 'bivy', 'sleeping_bag', 'quilt', 'sleeping_pad', 'pillow', 'backpack', 'dry_bag',
  'stuff_sack', 'stove', 'cookware', 'utensil', 'water_filter', 'water_container', 'fuel', 'food',
  'water', 'clothing', 'rain_gear', 'footwear', 'headlamp', 'navigation', 'first_aid', 'repair_kit',
  'boat', 'paddle', 'pfd', 'spray_skirt', 'toiletries', 'electronics', 'knife_tool', 'other')
on conflict (type_id, trait_id) do nothing;
