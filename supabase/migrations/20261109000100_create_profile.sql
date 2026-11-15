-- Core identity: public.profile, one row per auth.users row.
-- The profile row is made by a trigger at sign-up and by a backfill for users
-- who existed before this migration. Nothing here creates a household: app
-- data is created on first use (forge.ensure_profile(), a later migration).

-- Schema access. forge is the model and is exposed through the API;
-- forge_private holds helpers that RLS policies call as the caller, so
-- authenticated needs usage on it, but it is never in [api] schemas.
revoke all on schema forge from public, anon;
revoke all on schema forge_private from public, anon;
grant usage on schema forge to authenticated, service_role;
grant usage on schema forge_private to authenticated, service_role;

-- Shared trigger function: keeps updated_at current on user-edited tables.
create function forge_private.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := pg_catalog.now();
  return new;
end;
$$;
revoke execute on function forge_private.touch_updated_at() from public, anon, authenticated;

create table public.profile (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  avatar_url text,
  is_admin boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table public.profile is
  'One row per auth.users row: the shared identity every app in the project uses.';
comment on constraint profile_id_fkey on public.profile is
  'cascade: a profile means nothing without its auth user, so deleting the account deletes the profile.';

create trigger profile_touch_updated_at
  before update on public.profile
  for each row execute function forge_private.touch_updated_at();

-- RLS: enabled now. Reading other people's profiles (forge_private.can_see_profile)
-- is added with the other access helpers; until then a user sees only their own row.
alter table public.profile enable row level security;

create policy "users read their own profile" on public.profile
  for select to authenticated
  using (id = (select auth.uid()));

create policy "users update their own profile" on public.profile
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Grants. public tables get Supabase's default grants, so start from nothing.
-- is_admin is deliberately left out of the select grant: no user can read who
-- is an admin (forge.is_current_user_admin() tells a user about themselves),
-- and only display_name and avatar_url can be updated, so nobody can make
-- themselves admin. No insert or delete for any API role.
revoke all on table public.profile from public, anon, authenticated;
grant select (id, display_name, avatar_url, created_at, updated_at) on public.profile to authenticated;
grant update (display_name, avatar_url) on public.profile to authenticated;
grant all on table public.profile to service_role;

-- Sign-up: create the profile and nothing else.
-- Trigger functions can't be called directly (Postgres refuses), so this one
-- has no caller to authorize; it runs only as the trigger on auth.users.
create function public.create_profile_for_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profile (id, display_name)
  values (new.id, new.raw_user_meta_data ->> 'display_name')
  on conflict (id) do nothing;
  return new;
end;
$$;
revoke execute on function public.create_profile_for_auth_user() from public, anon, authenticated;

create trigger forge_auth_user_create_profile
  after insert on auth.users
  for each row execute function public.create_profile_for_auth_user();

-- Existing users: give every auth.users row a profile. Idempotent.
-- begin backfill
insert into public.profile (id, display_name)
select u.id, u.raw_user_meta_data ->> 'display_name'
from auth.users u
on conflict (id) do nothing;
-- end backfill

-- A user's own admin flag, which they can't select directly.
create function forge.is_current_user_admin()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Authorization: answers only about the caller; no signed-in user means false.
  if auth.uid() is null then
    return false;
  end if;
  return coalesce((select p.is_admin from public.profile p where p.id = auth.uid()), false);
end;
$$;
revoke execute on function forge.is_current_user_admin() from public, anon;
grant execute on function forge.is_current_user_admin() to authenticated;
