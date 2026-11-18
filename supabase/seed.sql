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
