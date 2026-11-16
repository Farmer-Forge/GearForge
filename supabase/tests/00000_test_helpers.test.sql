-- Test helpers for switching users. They live HERE, never in
-- supabase/migrations/, so they can't reach a production database.
--
-- Why this is a "test" file: pgTAP files roll back, but these functions must
-- outlive this file so every later test can call them. This file runs first
-- (the 00000_ prefix; both `supabase test db` and pg_prove run files in name
-- order), commits, and proves its own functions exist. It is idempotent
-- (create or replace), so running it twice, or by either runner, is safe. The
-- tests schema lasts until the next `supabase db reset`.
--
-- Usage in a test file (which begins with `begin;` and ends with `rollback;`):
--   select tests.create_user('alice@example.test');   -- returns the new auth.users id
--   select tests.authenticate_as(<that id>);           -- role authenticated, auth.uid() = id
--   select tests.authenticate_as_anon();               -- role anon, auth.uid() is null
--   select tests.authenticate_as_service_role();       -- role service_role
--   select tests.clear_authentication();               -- back to the connecting role
-- Switch back with clear_authentication() before calling finish().

create extension if not exists pgtap with schema extensions;

create schema if not exists tests;
-- The helpers are called while already switched to another role, so every
-- API role needs to reach them.
grant usage on schema tests to anon, authenticated, service_role;

create or replace function tests.create_user(p_email text default null)
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  -- GoTrue's token columns must be '' and never NULL, or sign-in breaks.
  insert into auth.users (
    id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change,
    email_change_token_current, phone_change, phone_change_token, reauthentication_token
  ) values (
    v_id, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
    coalesce(p_email, v_id::text || '@forgedb.test'), '', now(),
    '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now(),
    '', '', '', '', '', '', '', ''
  );
  return v_id;
end;
$$;

create or replace function tests.authenticate_as(p_user_id uuid)
returns void
language plpgsql
set search_path = ''
as $$
begin
  perform set_config('request.jwt.claims',
    json_build_object('sub', p_user_id, 'role', 'authenticated', 'aud', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', p_user_id::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  set local role authenticated;
end;
$$;

create or replace function tests.authenticate_as_anon()
returns void
language plpgsql
set search_path = ''
as $$
begin
  perform set_config('request.jwt.claims', json_build_object('role', 'anon', 'aud', 'anon')::text, true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', 'anon', true);
  set local role anon;
end;
$$;

create or replace function tests.authenticate_as_service_role()
returns void
language plpgsql
set search_path = ''
as $$
begin
  perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', 'service_role', true);
  set local role service_role;
end;
$$;

create or replace function tests.clear_authentication()
returns void
language plpgsql
set search_path = ''
as $$
begin
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', '', true);
  reset role;
end;
$$;

select plan(6);
select has_schema('tests', 'the tests schema exists');
select has_function('tests', 'create_user', array['text'], 'create_user exists');
select has_function('tests', 'authenticate_as', array['uuid'], 'authenticate_as exists');
select has_function('tests', 'authenticate_as_anon', array[]::text[], 'authenticate_as_anon exists');
select has_function('tests', 'authenticate_as_service_role', array[]::text[], 'authenticate_as_service_role exists');
select has_function('tests', 'clear_authentication', array[]::text[], 'clear_authentication exists');
select * from finish();
