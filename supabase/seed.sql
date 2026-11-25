-- Local development seed: the three dev users, their households and their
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
  ('9ea70000-0000-4000-8000-000000000003'::uuid, 'sam@gearforge.test', 'Sam Hiker', 'gearforge-sam')
) as v (id, email, display_name, secret)
on conflict (id) do nothing;

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select u.id, u.id, u.id::text, 'email',
  jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true), now(), now(), now()
from auth.users u
where u.id in ('9ea70000-0000-4000-8000-000000000001', '9ea70000-0000-4000-8000-000000000002', '9ea70000-0000-4000-8000-000000000003')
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
                              '9ea70000-0000-4000-8000-000000000003']::uuid[] loop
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
    ('9ea70000-0000-4000-8000-000000000003', 'metric')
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
