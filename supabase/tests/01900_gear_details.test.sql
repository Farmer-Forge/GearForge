-- v1.3 (spec 2026-11-27, sections 4 and 6): the purchase, condition, expiry
-- and size details, as traits, each group offered by the types it fits.
-- Looked up by key. Pat saves a tent with details; Ada is an app admin.
begin;
select plan(16);

select results_eq(
  $$select key::text, label::text, data_type::text, coalesce(unit, '')::text from forge.trait
    where key in ('purchase_date', 'purchase_price', 'vendor', 'serial_number', 'warranty_until', 'condition',
                  'manual_url', 'expires_on', 'material', 'length', 'packed_volume')
    order by key collate "C"$$,
  $$values ('condition'::text, 'Condition'::text, 'option'::text, ''::text),
           ('expires_on', 'Expires on', 'date', ''),
           ('length', 'Length', 'number', 'cm'),
           ('manual_url', 'Manual or product page', 'text', ''),
           ('material', 'Material', 'text', ''),
           ('packed_volume', 'Packed volume', 'number', 'L'),
           ('purchase_date', 'Purchase date', 'date', ''),
           ('purchase_price', 'Purchase price', 'number', 'USD'),
           ('serial_number', 'Serial number', 'text', ''),
           ('vendor', 'Bought from', 'text', ''),
           ('warranty_until', 'Warranty until', 'date', '')$$,
  'the eleven detail traits exist with their labels, data types and units (length in centimetres)');

select is(
  (select string_agg(o.value, ',' order by o.sort_order) from forge.trait_option o join forge.trait tr on tr.id = o.trait_id
   where tr.key = 'condition'),
  'New,Good,Worn,Needs repair', 'condition offers New, Good, Worn and Needs repair, in that order');

select is(
  (select array_agg(ty.key::text order by ty.key collate "C") from forge.type ty
   where (select string_agg(tr.key || ':' || tt.sort_order || ':' || tt.is_required, ',' order by tt.sort_order)
          from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
          where tt.type_id = ty.id and tt.sort_order between 10 and 19)
         is distinct from 'purchase_date:10:false,purchase_price:11:false,vendor:12:false,serial_number:13:false,warranty_until:14:false,condition:15:false,manual_url:16:false'),
  null, 'every type offers the seven purchase and condition fields, at sort orders 10 to 16, none required');

select is(
  (select string_agg(ty.key, ',' order by ty.key collate "C") from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id
   where tr.key = 'expires_on' and tt.sort_order = 20 and not tt.is_required),
  'electronics,first_aid,food,fuel,toiletries', 'expiry is offered by food, fuel, first aid, toiletries and electronics');

select is(
  (select count(*) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id where tr.key = 'expires_on'),
  5::bigint, 'and by no other type');

select results_eq(
  $$select tr.key::text, string_agg(ty.key, ',' order by ty.key collate "C")::text from forge.type_trait tt
    join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id
    where tr.key in ('material', 'length', 'packed_volume') and not tt.is_required
      and tt.sort_order = case tr.key when 'material' then 30 when 'length' then 31 else 32 end
    group by tr.key order by tr.key collate "C"$$,
  $$values ('length'::text, 'backpack,boat,dry_bag,paddle,quilt,sleeping_bag,sleeping_pad,tarp,tent'::text),
           ('material', 'backpack,boat,dry_bag,paddle,quilt,sleeping_bag,sleeping_pad,tarp,tent'),
           ('packed_volume', 'backpack,boat,dry_bag,paddle,quilt,sleeping_bag,sleeping_pad,tarp,tent')$$,
  'size and material are offered by the craft, shelter, pack and bag types, at sort orders 30 to 32');

select is(
  (select count(*) from forge.type_trait tt join forge.trait tr on tr.id = tt.trait_id
   where tr.key in ('material', 'length', 'packed_volume')),
  27::bigint, 'and by no other type');

select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'utensil'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url',
  'a utensil offers the standard fields and the purchase and condition fields only');

select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'food'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url,expires_on',
  'food adds expiry');

select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'tent'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url,material,length,packed_volume',
  'a tent adds size and material');

-- Saving details through gear.save_item.
select tests.create_user('gd-pat@example.test') as pat \gset
insert into gear.profile_setting (profile_id) values (:'pat'::uuid);
select tests.authenticate_as(:'pat'::uuid);
select forge.ensure_profile();
select gear.save_item('TEST tent', 'tent',
  '{"weight": 1640, "purchase_date": "2025-05-01", "purchase_price": 549.99, "vendor": "TEST shop",
    "condition": "Worn", "length": 254, "packed_volume": 4.5}') as tent \gset
select tests.clear_authentication();

select is(
  (select string_agg(tr.key || '=' || coalesce(v.value_text, v.value_num::text, v.value_date::text, v.value_bool::text), ','
                     order by tr.key collate "C")
   from forge.item_trait v join forge.trait tr on tr.id = v.trait_id where v.item_id = :tent),
  'condition=Worn,length=254,packed_volume=4.5,purchase_date=2025-05-01,purchase_price=549.99,vendor=TEST shop,weight=1640',
  'a tent saves its details, each in the column for its data type');

select tests.authenticate_as(:'pat'::uuid);
select throws_ok(
  format($$select gear.save_item('TEST tent', 'tent', '{"condition": "Broken"}', %s)$$, :tent),
  '23514', null, 'a condition that is not one of the options is refused');
select tests.clear_authentication();
select is(
  (select v.value_text from forge.item_trait v join forge.trait tr on tr.id = v.trait_id
   where v.item_id = :tent and tr.key = 'condition'),
  'Worn', 'and the item keeps its details');

select tests.authenticate_as(:'pat'::uuid);
select throws_ok(
  format($$select gear.save_item('TEST tent', 'tent', '{"expires_on": "2027-01-31"}', %s)$$, :tent),
  '22023', null, 'a tent has no expiry date to save');
select is(
  (select count(*) from forge.trait_option o join forge.trait tr on tr.id = o.trait_id where tr.key = 'condition'),
  4::bigint, 'a signed-in person reads the condition options (the form needs them)');
select tests.clear_authentication();

-- A type an admin adds gets the purchase and condition fields, not expiry or size.
select tests.create_user('gd-ada@example.test') as ada \gset
update public.profile set is_admin = true where id = :'ada'::uuid;
insert into gear.profile_setting (profile_id) values (:'ada'::uuid);
select tests.authenticate_as(:'ada'::uuid);
select gear.admin_add_type('Test canoe cart');
select tests.clear_authentication();
select is(
  (select string_agg(tr.key, ',' order by tt.sort_order) from forge.type_trait tt
   join forge.trait tr on tr.id = tt.trait_id join forge.type ty on ty.id = tt.type_id where ty.key = 'test_canoe_cart'),
  'weight,brand,model,consumable,purchase_date,purchase_price,vendor,serial_number,warranty_until,condition,manual_url',
  'a type an admin adds offers the standard fields and the purchase and condition fields');

select * from finish();
rollback;
