-- Local development seed: the four dev users, their households and their
-- GearForge settings. Local only, and safe to re-run: fixed ids for users and
-- "only if missing" for everything else. Every block checks that its tables
-- exist first (to_regclass), so the seed works at every stage of the build.
-- The users have reserved .test emails and dev-only passwords (the README
-- lists them), so the loop's console check and the review app can sign in on
-- a local stack. Never use them, or these users, anywhere else.

-- Users. GoTrue's token columns must be '' and never NULL, or sign-in breaks.
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change,
  email_change_token_current, phone_change, phone_change_token, reauthentication_token
)
select v.id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', v.email,
  extensions.crypt(v.secret, extensions.gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}'::jsonb, jsonb_build_object('display_name', v.display_name), now(), now(),
  '', '', '', '', '', '', '', ''
from (values
  ('9ea70000-0000-4000-8000-000000000001'::uuid, 'admin@gearforge.test', 'Ada Admin', 'gearforge-admin'),
  ('9ea70000-0000-4000-8000-000000000002'::uuid, 'pat@gearforge.test', 'Pat Paddler', 'gearforge-pat'),
  ('9ea70000-0000-4000-8000-000000000003'::uuid, 'sam@gearforge.test', 'Sam Hiker', 'gearforge-sam'),
  ('9ea70000-0000-4000-8000-000000000004'::uuid, 'robin@gearforge.test', 'Robin River', 'gearforge-robin')
) as v (id, email, display_name, secret)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select u.id, u.id, u.id::text, 'email',
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
from auth.users u
where u.id in ('9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003',
  '9ea70000-0000-4000-8000-000000000004')
on conflict do nothing;

-- The dev admin. is_admin can't be set through the API; the seed runs as the owner.
do $$
begin
  if to_regclass('public.profile') is not null then
    update public.profile set is_admin = true
    where id = '9ea70000-0000-4000-8000-000000000001' and not is_admin;
  end if;
end $$;

-- Households: the same path as the app, forge.ensure_profile(), run as each user.
do $$
declare
  v_id uuid;
begin
  if to_regprocedure('forge.ensure_profile()') is null then
    return;
  end if;
  foreach v_id in array array['9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002',
                              '9ea70000-0000-4000-8000-000000000003', '9ea70000-0000-4000-8000-000000000004']::uuid[] loop
    perform set_config('request.jwt.claims', json_build_object('sub', v_id, 'role', 'authenticated')::text, true);
    perform forge.ensure_profile();
  end loop;
  perform set_config('request.jwt.claims', '', true);
end $$;

-- GearForge settings, so the dev users skip first-time setup. Sam uses metric,
-- so both unit systems can be seen in the review app.
do $$
begin
  if to_regclass('gear.profile_setting') is null then
    return;
  end if;
  insert into gear.profile_setting (profile_id, weight_unit) values
    ('9ea70000-0000-4000-8000-000000000001', 'imperial'),
    ('9ea70000-0000-4000-8000-000000000002', 'imperial'),
    ('9ea70000-0000-4000-8000-000000000003', 'metric'),
    ('9ea70000-0000-4000-8000-000000000004', 'imperial')
  on conflict (profile_id) do nothing;
end $$;

-- Sample gear, kits and trips, so every screen has something to show.
-- Pat: about 25 items across the types (one with no weight), two kits (Base
-- kit, and Cook kit with a nested Fuel bag), and two trips. Boundary Waters is
-- part-ticked and has trip-only entries: a worn rain jacket (which overrides
-- the Base kit's entry), boots and food. Sam: a small set (a kit with a nested
-- kit, and a trip), so the loop's console check, which follows at most 25
-- links per person, reaches every kind of page; Pat's item links alone would
-- use up that budget. Admin has nothing, so the empty states show.
-- Each person's sample data goes in only while their household is empty (no
-- items and no lists), so a re-run adds nothing, and renaming or deleting a
-- sample trip in the review app never brings back a second set.
create or replace function pg_temp.seed_list(p_household_id int, p_type_key text, p_name text) returns int
language sql as $$
  insert into forge.collection (household_id, collection_type_id, name)
  select p_household_id, t.id, p_name from forge.collection_type t where t.key = p_type_key
  returning id;
$$;

create or replace function pg_temp.seed_item(p_household_id int, p_type_key text, p_name text, p_brand text,
                                             p_grams numeric, p_is_consumable boolean) returns int
language plpgsql as $$
declare
  v_id int;
begin
  insert into forge.item (household_id, name) values (p_household_id, p_name) returning id into v_id;
  insert into forge.item_type (item_id, type_id, is_primary) select v_id, t.id, true from forge.type t where t.key = p_type_key;
  if p_brand is not null then
    insert into forge.item_trait (item_id, trait_id, value_text) select v_id, t.id, p_brand from forge.trait t where t.key = 'brand';
  end if;
  if p_grams is not null then
    insert into forge.item_trait (item_id, trait_id, value_num) select v_id, t.id, p_grams from forge.trait t where t.key = 'weight';
  end if;
  if p_is_consumable then
    insert into forge.item_trait (item_id, trait_id, value_bool) select v_id, t.id, true from forge.trait t where t.key = 'consumable';
  end if;
  return v_id;
end;
$$;

do $$
declare
  v_pat uuid := '9ea70000-0000-4000-8000-000000000002';
  v_sam uuid := '9ea70000-0000-4000-8000-000000000003';
  v_hh int;
  v_items jsonb := '{}'::jsonb;
  v_base int;
  v_cook int;
  v_fuel_bag int;
  v_bwca int;
  v_sht int;
  v_day int;
  v_snack_bag int;
  v_lake int;
  r record;
begin
  -- Needs the vocabulary and ForgeDB v0.2.0 (list entry quantity and traits).
  if to_regclass('forge.item_collection_trait') is null
     or not exists (select 1 from forge.collection_type where key = 'trip') then
    return;
  end if;

  v_hh := (select s.default_household_id from forge.profile_setting s where s.profile_id = v_pat);
  if v_hh is not null and not exists (select 1 from forge.item i where i.household_id = v_hh)
     and not exists (select 1 from forge.collection c where c.household_id = v_hh) then
    for r in select * from (values
        ('tent', 'Tent, 2P', 'Big Agnes', 1640, false),
        ('tarp', 'Tarp', 'Sea to Summit', 340, false),
        ('sleeping_bag', 'Sleeping bag 20°F', 'Western Mountaineering', 1050, false),
        ('sleeping_pad', 'Sleeping pad', 'Therm-a-Rest', 480, false),
        ('pillow', 'Pillow', null, 85, false),
        ('backpack', 'Backpack 60 L', 'Granite Gear', 1250, false),
        ('dry_bag', 'Dry bag 20 L', null, 120, false),
        ('stove', 'Stove', 'MSR', 85, false),
        ('cookware', 'Cook pot 1 L', 'Toaks', 150, false),
        ('utensil', 'Spork', null, 15, false),
        ('water_filter', 'Water filter', 'Sawyer', 85, false),
        ('water_container', 'Water bottle 1 L', null, 180, false),
        ('fuel', 'Fuel canister', 'MSR', 180, true),
        ('food', 'Dinner, freeze-dried', null, 160, true),
        ('food', 'Trail mix', null, 450, true),
        ('clothing', 'Fleece jacket', null, 340, false),
        ('rain_gear', 'Rain jacket', 'Outdoor Research', 310, false),
        ('footwear', 'Boots', null, 1100, false),
        ('headlamp', 'Headlamp', 'Petzl', 90, false),
        ('navigation', 'Map and compass', null, 120, false),
        ('first_aid', 'First aid kit', null, 200, false),
        ('repair_kit', 'Duct tape', null, null, false),
        ('paddle', 'Canoe paddle', 'Bending Branches', 680, false),
        ('pfd', 'PFD', 'NRS', 700, false),
        ('toiletries', 'Toothbrush and paste', null, 60, false),
        ('electronics', 'Phone', null, 190, false),
        ('knife_tool', 'Pocket knife', null, 85, false)
      ) as v (type_key, name, brand, grams, is_consumable) loop
      v_items := v_items || jsonb_build_object(r.name, pg_temp.seed_item(v_hh, r.type_key, r.name, r.brand, r.grams, r.is_consumable));
    end loop;

    v_base := pg_temp.seed_list(v_hh, 'kit', 'Base kit');
    v_cook := pg_temp.seed_list(v_hh, 'kit', 'Cook kit');
    v_fuel_bag := pg_temp.seed_list(v_hh, 'kit', 'Fuel bag');
    v_bwca := pg_temp.seed_list(v_hh, 'trip', 'Boundary Waters');
    v_sht := pg_temp.seed_list(v_hh, 'trip', 'Superior Hiking Trail');

    insert into forge.item_collection (item_id, collection_id, quantity, added_by)
    select (v_items ->> v.name)::int, v.collection_id, v.quantity, v_pat
    from (values
      ('Tent, 2P', v_base, 1), ('Sleeping bag 20°F', v_base, 1), ('Sleeping pad', v_base, 1),
      ('Backpack 60 L', v_base, 1), ('Headlamp', v_base, 1), ('First aid kit', v_base, 1),
      ('Water filter', v_base, 1), ('Rain jacket', v_base, 1), ('Duct tape', v_base, 1),
      ('Cook pot 1 L', v_cook, 1), ('Spork', v_cook, 1),
      ('Stove', v_fuel_bag, 1), ('Fuel canister', v_fuel_bag, 2),
      ('Rain jacket', v_bwca, 1), ('Boots', v_bwca, 1), ('Dinner, freeze-dried', v_bwca, 4),
      ('Trail mix', v_bwca, 1), ('Canoe paddle', v_bwca, 1), ('PFD', v_bwca, 1),
      ('Boots', v_sht, 1), ('Trail mix', v_sht, 2), ('Water bottle 1 L', v_sht, 2)
    ) as v (name, collection_id, quantity);

    insert into forge.collection_member (parent_collection_id, child_collection_id, added_by) values
      (v_cook, v_fuel_bag, v_pat), (v_bwca, v_base, v_pat), (v_bwca, v_cook, v_pat),
      (v_sht, v_base, v_pat), (v_sht, v_cook, v_pat);

    -- Worn on Boundary Waters: the trip-only rain jacket and the boots.
    insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, created_by)
    select (v_items ->> v.name)::int, v_bwca, t.id, true, v_pat
    from (values ('Rain jacket'), ('Boots')) as v (name), forge.trait t where t.key = 'worn';
    insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, created_by)
    select (v_items ->> 'Boots')::int, v_sht, t.id, true, v_pat from forge.trait t where t.key = 'worn';

    insert into forge.collection_trait (collection_id, trait_id, value_date)
    select v.collection_id, t.id, v.day
    from (values (v_bwca, 'trip_start', date '2026-06-12'), (v_bwca, 'trip_end', date '2026-06-16'),
                 (v_sht, 'trip_start', date '2026-08-20'), (v_sht, 'trip_end', date '2026-08-27')) as v (collection_id, trait_key, day)
    join forge.trait t on t.key = v.trait_key;

    -- Boundary Waters is part-ticked.
    insert into forge.collection_check (collection_id, item_id, checked_by)
    select v_bwca, (v_items ->> v.name)::int, v_pat
    from (values ('Tent, 2P'), ('Sleeping bag 20°F'), ('Stove'), ('Boots')) as v (name);
  end if;

  v_hh := (select s.default_household_id from forge.profile_setting s where s.profile_id = v_sam);
  if v_hh is not null and not exists (select 1 from forge.item i where i.household_id = v_hh)
     and not exists (select 1 from forge.collection c where c.household_id = v_hh) then
    v_items := '{}'::jsonb;
    for r in select * from (values
        ('backpack', 'Day pack', null, 600, false),
        ('pfd', 'Life jacket', null, 650, false),
        ('paddle', 'Kayak paddle', null, 900, false),
        ('food', 'Snacks', null, 300, true),
        ('rain_gear', 'Rain shell', null, 280, false)
      ) as v (type_key, name, brand, grams, is_consumable) loop
      v_items := v_items || jsonb_build_object(r.name, pg_temp.seed_item(v_hh, r.type_key, r.name, r.brand, r.grams, r.is_consumable));
    end loop;
    v_day := pg_temp.seed_list(v_hh, 'kit', 'Day kit');
    v_snack_bag := pg_temp.seed_list(v_hh, 'kit', 'Snack bag');
    v_lake := pg_temp.seed_list(v_hh, 'trip', 'Lake day');
    insert into forge.item_collection (item_id, collection_id, quantity, added_by)
    select (v_items ->> v.name)::int, v.collection_id, v.quantity, v_sam
    from (values ('Day pack', v_day, 1), ('Life jacket', v_day, 1), ('Kayak paddle', v_day, 1),
                 ('Snacks', v_snack_bag, 2), ('Rain shell', v_lake, 1)) as v (name, collection_id, quantity);
    insert into forge.collection_member (parent_collection_id, child_collection_id, added_by) values
      (v_day, v_snack_bag, v_sam), (v_lake, v_day, v_sam);
    insert into forge.item_collection_trait (item_id, collection_id, trait_id, value_bool, created_by)
    select (v_items ->> 'Rain shell')::int, v_lake, t.id, true, v_sam from forge.trait t where t.key = 'worn';
    insert into forge.collection_trait (collection_id, trait_id, value_date)
    select v_lake, t.id, date '2026-07-04' from forge.trait t where t.key in ('trip_start', 'trip_end');
  end if;
end $$;

-- v1.1: two sample invites, so the admin's invite page has something to
-- show: one pending, and one Sam used. Fixed codes, so a re-run adds nothing
-- (and never brings back one revoked in the review app). The pending code is
-- a real invite on a local stack: /sign-up?invite=devPendingInvite000001.
do $$
begin
  if to_regclass('gear.invite') is null then
    return;
  end if;
  insert into gear.invite (code, note, created_by, created_at) values
    ('devPendingInvite000001', 'Sample: a pending invite', '9ea70000-0000-4000-8000-000000000001', now() - interval '2 days'),
    ('devUsedInvite000000001', 'Sample: Sam''s invite', '9ea70000-0000-4000-8000-000000000001', now() - interval '10 days')
  on conflict (code) do nothing;
  update gear.invite set used_by = '9ea70000-0000-4000-8000-000000000003', used_at = now() - interval '9 days'
  where code = 'devUsedInvite000000001' and used_at is null and revoked_at is null;
end $$;

-- v1.9: Robin River, who started from ready-made kits: Kayak float, Kayak race
-- and Vehicle, with their small kits, copied as Robin through
-- gear.create_kits_from_templates, the way the app does it. The paddling kits
-- share gear, except the race kit's headlamp, which is its own; some gear has
-- its own name, brand and weight, and eight things are still needed. Robin also
-- has a tree of locations, three years of history, care that is overdue, due
-- soon and later, a past trip, and a part-ticked one that takes two kits.
-- Every date counts from today, so what is overdue stays overdue. Like the
-- others' data, it goes in only while Robin's household is empty.
do $$
declare
  v_robin uuid := '9ea70000-0000-4000-8000-000000000004';
  v_hh int;
  v_items jsonb;
  v_kits jsonb;
  v_made jsonb;
  v_garage int;
  v_rack int;
  v_bin int;
  v_basement int;
  v_closet int;
  v_car int;
  v_trip int;
  v_past int;
  r record;
begin
  if to_regprocedure('gear.create_kits_from_templates(uuid,jsonb,jsonb)') is null then
    return;
  end if;
  v_hh := (select s.default_household_id from forge.profile_setting s where s.profile_id = v_robin);
  if v_hh is null or exists (select 1 from forge.item i where i.household_id = v_hh)
     or exists (select 1 from forge.collection c where c.household_id = v_hh) then
    return;
  end if;

  -- What Robin chose: one ref per piece of gear (a library key when kits share
  -- it, kit/key when a kit has its own), as the app sends it.
  create temporary table robin_line on commit drop as
  with kit as (
    select p.key as ref, p.id, p.name, null::text as parent_ref, p.is_always_separate, p.sort_order * 100 as place
    from gear.kit_template p where p.key in ('kayak_float', 'kayak_race', 'vehicle')
    union all
    select p.key || '/' || c.key, c.id, m.copy_name, p.key, c.is_always_separate, p.sort_order * 100 + m.sort_order
    from gear.kit_template_member m
    join gear.kit_template p on p.id = m.parent_kit_template_id
    join gear.kit_template c on c.id = m.child_kit_template_id
    where p.key in ('kayak_float', 'kayak_race', 'vehicle')
  )
  select kit.ref as kit_ref, kit.name as kit_name, kit.parent_ref, kit.place, e.sort_order, li.key as item_key, e.quantity, e.is_worn,
         kit.is_always_separate or (kit.ref = 'kayak_race' and li.key = 'headlamp') as is_separate,
         case when kit.is_always_separate or (kit.ref = 'kayak_race' and li.key = 'headlamp')
              then kit.ref || '/' || li.key else li.key end as item_ref
  from kit
  join gear.kit_template_entry e on e.kit_template_id = kit.id
  join gear.library_item li on li.id = e.library_item_id and li.is_active;

  select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
           'ref', l.item_ref, 'library_item', l.item_key, 'is_separate', l.is_separate,
           'is_needed', l.item_ref in ('gps', 'satellite_messenger', 'boat_lights', 'jump_starter', 'road_triangles', 'fire_extinguisher',
                                       'vehicle/first_aid_vehicle/tourniquet', 'kayak_float/first_aid_paddling/splint'),
           'name', own.name, 'brand', own.brand, 'weight_g', own.weight_g)) order by l.place, l.sort_order)
  into v_items
  from (select distinct on (item_ref) * from robin_line order by item_ref, place) l
  left join (values
    ('rec_kayak', 'Big red', 'Wilderness Systems', 23590),
    ('race_kayak', 'The Epic', 'Epic', 13150),
    ('wing_paddle', 'Wing paddle, carbon', 'Epic', 680),
    ('kayak_paddle', null, 'Werner', 880),
    ('pfd', 'River PFD', 'NRS', 710),
    ('pfd_race', null, 'Mocke', 480),
    ('tent_2p', null, 'REI', null),
    ('headlamp', 'Camp headlamp', 'Petzl', 86),
    ('kayak_race/headlamp', 'Race headlamp', 'Black Diamond', 78),
    ('jumper_cables', null, null, 2300),
    ('rain_jacket', null, 'Patagonia', 370)
  ) as own (ref, name, brand, weight_g) on own.ref = l.item_ref;

  select jsonb_agg(jsonb_build_object('ref', k.kit_ref, 'name', k.kit_name, 'entries', k.entries,
           'children', (select coalesce(jsonb_agg(distinct c.kit_ref), '[]') from robin_line c where c.parent_ref = k.kit_ref)) order by k.place)
  into v_kits
  from (select l.kit_ref, l.kit_name, l.place,
               jsonb_agg(jsonb_build_object('item_ref', l.item_ref, 'quantity', l.quantity, 'is_worn', l.is_worn) order by l.sort_order) as entries
        from robin_line l group by l.kit_ref, l.kit_name, l.place) k;

  -- From here on, as Robin: the app's role and row level security.
  perform set_config('request.jwt.claims', json_build_object('sub', v_robin, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);

  select jsonb_object_agg(x.kit_ref, x.collection_id) into v_made
  from gear.create_kits_from_templates('9ea70000-0000-4000-8000-0000000000a1', v_items, v_kits) x;

  -- Where it is kept.
  v_garage := gear.save_location('Garage');
  v_rack := gear.save_location('Kayak rack', v_garage);
  v_bin := gear.save_location('Paddling bin', v_garage);
  v_basement := gear.save_location('Basement');
  v_closet := gear.save_location('Gear closet', v_basement);
  v_car := gear.save_location('Car trunk');
  insert into forge.item_collection (item_id, collection_id)
  select p.item_id, p.location_id
  from (select distinct on (i.id) i.id as item_id,
               case when ty.key in ('boat', 'paddle') then v_rack
                    when ic.collection_id in ((v_made ->> 'vehicle')::int, (v_made ->> 'vehicle/first_aid_vehicle')::int) then v_car
                    when ty.key in ('tent', 'sleeping_bag', 'sleeping_pad', 'cookware', 'stove') then v_closet
                    when ty.key in ('pfd', 'dry_bag', 'boat_accessory', 'first_aid', 'repair_kit') then v_bin end as location_id
        from forge.item i
        join forge.item_type it on it.item_id = i.id and it.is_primary
        join forge.type ty on ty.id = it.type_id
        join forge.item_collection ic on ic.item_id = i.id
        where i.household_id = v_hh and not exists (select 1 from gear.item_need n where n.item_id = i.id)
        order by i.id, ic.collection_id) p
  where p.location_id is not null;

  -- Gear of more than one type (v1.13).
  insert into forge.item_type (item_id, type_id)
  select i.id, ty.id
  from forge.item i
  join forge.type ty on ty.key = 'clothing'
  where i.household_id = v_hh and i.name = 'Rain jacket';

  -- Care: overdue, due soon, later, a type's default, and one with no interval.
  insert into gear.care_task (item_id, type_id, title, instructions, interval_days, starts_on)
  select i.id, null, v.title, v.instructions, v.interval_days, current_date - v.started_days_ago
  from (values
    ('Big red', 'Rinse and wax the hull', 'Fresh water first, then marine wax.', 90, 1000),
    ('The Epic', 'Check the rudder cables', 'Look for fraying at both ends.', 60, 900),
    ('Jumper cables', 'Check the clamps', null::text, 365, 700),
    ('River PFD', 'Float test', 'In the water, with a full breath out.', 365, 800),
    ('Rain jacket', 'Re-apply DWR', null, null, 400)
  ) as v (name, title, instructions, interval_days, started_days_ago)
  join forge.item i on i.name = v.name and i.household_id = v_hh;
  insert into gear.care_task (type_id, title, instructions, interval_days, starts_on)
  select ty.id, 'Put in fresh batteries', 'Or charge it fully.', 180, current_date - 600 from forge.type ty where ty.key = 'headlamp';

  insert into gear.item_event (item_id, care_task_id, kind, occurred_on, title, notes, cost, performed_by)
  select i.id, (select t.id from gear.care_task t where t.title = v.task_title and (t.item_id = i.id or t.item_id is null) limit 1),
         v.kind, current_date - v.days_ago, v.title, v.notes, v.cost, v.performed_by
  from (values
    ('Big red', null, 'purchase', 1080, 'Bought used', 'From a paddling club swap.', 450.00, null),
    ('Big red', 'Rinse and wax the hull', 'maintenance', 620, 'Waxed the hull', null, null, 'Robin'),
    ('Big red', null, 'repair', 410, 'Patched the keel', 'Plastic weld, two passes.', 35.00, 'River Outfitters'),
    ('Big red', 'Rinse and wax the hull', 'maintenance', 130, 'Waxed the hull', null, null, 'Robin'),
    ('The Epic', null, 'purchase', 760, 'Bought new', null, 3200.00, null),
    ('The Epic', null, 'modification', 700, 'Moved the footboard', 'Two notches forward.', null, 'Robin'),
    ('The Epic', null, 'milestone', 385, 'First 50-mile race', null, null, null),
    ('The Epic', 'Check the rudder cables', 'inspection', 45, 'Rudder cables fine', null, null, 'Robin'),
    ('River PFD', 'Float test', 'inspection', 350, 'Still floats high', null, null, null),
    ('Jumper cables', 'Check the clamps', 'inspection', 100, 'Cleaned the clamps', null, null, null),
    ('Camp headlamp', 'Put in fresh batteries', 'maintenance', 210, 'New batteries', null, 6.50, null),
    ('Race headlamp', 'Put in fresh batteries', 'maintenance', 20, 'New batteries', null, 6.50, null),
    ('Wing paddle, carbon', null, 'loan', 60, 'Lent to a friend', 'Back by the next race.', null, null),
    ('Rain jacket', null, 'note', 15, 'Wets out at the shoulders', null, null, null)
  ) as v (name, task_title, kind, days_ago, title, notes, cost, performed_by)
  join forge.item i on i.name = v.name and i.household_id = v_hh;

  -- A race last season, and a trip in three weeks with two kits, part-ticked.
  insert into forge.collection (collection_type_id, name) select t.id, 'River race' from forge.collection_type t where t.key = 'trip' returning id into v_past;
  insert into forge.collection (collection_type_id, name) select t.id, 'Weekend float' from forge.collection_type t where t.key = 'trip' returning id into v_trip;
  insert into forge.collection_member (parent_collection_id, child_collection_id) values
    (v_past, (v_made ->> 'kayak_race')::int), (v_trip, (v_made ->> 'kayak_float')::int), (v_trip, (v_made ->> 'vehicle')::int);
  insert into forge.collection_trait (collection_id, trait_id, value_date)
  select v.collection_id, t.id, current_date + v.days
  from (values (v_past, 'trip_start', -385), (v_past, 'trip_end', -384), (v_trip, 'trip_start', 21), (v_trip, 'trip_end', 23)) as v (collection_id, trait_key, days)
  join forge.trait t on t.key = v.trait_key;
  for r in
    select c.item_id from gear.list_contents(v_trip) c
    where not c.is_needed and c.type_key in ('boat', 'paddle', 'pfd', 'tent', 'sleeping_bag', 'vehicle_gear')
  loop
    perform forge.set_item_checked(v_trip, r.item_id, true);
  end loop;

  perform set_config('role', 'none', true);
  perform set_config('request.jwt.claims', '', true);
end $$;
