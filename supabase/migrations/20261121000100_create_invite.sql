-- v1.1 (spec 2026-11-21, sections 3 and 4): invites, the beta gate on
-- first-time setup, and the suspend flag.
--
-- During the beta only someone with an invite (or an app admin) can finish
-- first-time setup. An admin creates a one-time code and sends the link
-- themselves; GearForge sends no email. The client can no longer insert its
-- own gear.profile_setting row: setup calls gear.redeem_invite(), which checks
-- the code, marks it used and creates the row in one transaction.

-- Suspend: pauses one person's GearForge access; their data stays. It is in
-- no insert or update grant, so only gear.admin_set_suspended() changes it.
-- The table-wide select grant lets a person read their own flag (row level
-- security still shows them only their own row), so the app can show the
-- paused page.
alter table gear.profile_setting add column is_suspended boolean not null default false;
comment on column gear.profile_setting.is_suspended is
  'true while an admin has paused this person''s GearForge access. Only gear.admin_set_suspended() changes it.';

-- Setup goes through gear.redeem_invite() now. The v1 insert policy and
-- grant (20261117000100) are removed here; that file is never edited.
drop policy "people create their own unit setting" on gear.profile_setting;
revoke insert on table gear.profile_setting from authenticated;

-- True when the signed-in caller's GearForge access is paused. Every gear
-- function that does something for the caller refuses a suspended caller.
-- Answers only about the caller: no signed-in user, or no settings row,
-- means false.
create function gear.is_caller_suspended()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce((select s.is_suspended from gear.profile_setting s where s.profile_id = (select auth.uid())), false);
$$;
revoke execute on function gear.is_caller_suspended() from public, anon;
grant execute on function gear.is_caller_suspended() to authenticated;

-- True when the signed-in caller has finished GearForge's first-time setup
-- (has a settings row), which during the beta needed an invite. The gear
-- functions that work on the caller's own gear refuse anyone who hasn't
-- (decisions file, D26).
create function gear.is_caller_set_up()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (select 1 from gear.profile_setting s where s.profile_id = (select auth.uid()));
$$;
revoke execute on function gear.is_caller_set_up() from public, anon;
grant execute on function gear.is_caller_set_up() to authenticated;

create table gear.invite (
  id int generated always as identity primary key,
  code text not null unique check (code ~ '^[A-Za-z0-9_-]{22}$'),
  note text check (note is null or char_length(note) <= 200),
  created_by uuid references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  used_by uuid references public.profile (id) on delete set null,
  used_at timestamptz,
  revoked_at timestamptz,
  check (used_at is null or revoked_at is null)
);
comment on table gear.invite is
  'A one-time invite to GearForge''s beta: pending until used or revoked. Only the gear functions read or write it.';
comment on constraint invite_created_by_fkey on gear.invite is
  'set null: an audit column; deleting the admin''s account keeps the invite.';
comment on constraint invite_used_by_fkey on gear.invite is
  'set null: an audit column; deleting the account that used it keeps the invite, still used.';
create index invite_created_by_idx on gear.invite (created_by);
create index invite_used_by_idx on gear.invite (used_by);

-- Row level security on, with no policy and no client grant at all: only the
-- security definer functions below, which check the caller first, touch it.
alter table gear.invite enable row level security;
revoke all on table gear.invite from public, anon, authenticated;
grant all on table gear.invite to service_role;

-- First-time setup for the signed-in caller: uses up a valid invite and
-- creates their settings row, in one transaction. An app admin may pass no
-- code. Someone already set up gets nothing done and uses up no invite.
-- Every refusal is 42501, with one message, so a code can't be probed.
create function gear.redeem_invite(p_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_invite_id int;
begin
  if auth.uid() is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  -- One setup at a time per person, so two tabs can't use up two invites.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('gear.redeem_invite:' || auth.uid()::text, 0));
  if exists (select 1 from gear.profile_setting s where s.profile_id = auth.uid()) then
    return;
  end if;
  if pg_catalog.btrim(coalesce(p_code, '')) = '' then
    if not forge_private.is_app_admin() then
      raise exception 'GearForge is invite-only during the beta' using errcode = '42501';
    end if;
  else
    update gear.invite i
    set used_by = auth.uid(), used_at = pg_catalog.now()
    where i.code = pg_catalog.btrim(p_code) and i.used_at is null and i.revoked_at is null
    returning i.id into v_invite_id;
    if v_invite_id is null then
      raise exception 'GearForge is invite-only during the beta' using errcode = '42501';
    end if;
  end if;
  insert into gear.profile_setting (profile_id) values (auth.uid());
end;
$$;
revoke execute on function gear.redeem_invite(text) from public, anon;
grant execute on function gear.redeem_invite(text) to authenticated;

-- Admin: a new invite. Returns its code, 22 URL-safe characters from 16
-- random bytes; the app builds the link from it.
create function gear.admin_create_invite(p_note text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code text;
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  v_code := pg_catalog.translate(
    pg_catalog.rtrim(pg_catalog.encode(extensions.gen_random_bytes(16), 'base64'), '='), '+/', '-_');
  insert into gear.invite (code, note, created_by)
  values (v_code, nullif(pg_catalog.btrim(p_note), ''), auth.uid());
  return v_code;
end;
$$;
revoke execute on function gear.admin_create_invite(text) from public, anon;
grant execute on function gear.admin_create_invite(text) to authenticated;

-- Admin: every invite, newest first. The code is shown only while the
-- invite is pending: once used or revoked it is no use to anyone.
create function gear.admin_list_invites()
returns table (
  invite_id int,
  code text,
  note text,
  status text,
  created_at timestamptz,
  created_by_name text,
  used_at timestamptz,
  used_by_email text,
  revoked_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  return query
  select i.id,
         case when i.used_at is null and i.revoked_at is null then i.code end,
         i.note,
         case when i.used_at is not null then 'used' when i.revoked_at is not null then 'revoked' else 'pending' end,
         i.created_at,
         cp.display_name,
         i.used_at,
         uu.email::text,
         i.revoked_at
  from gear.invite i
  left join public.profile cp on cp.id = i.created_by
  left join auth.users uu on uu.id = i.used_by
  order by i.created_at desc, i.id desc;
end;
$$;
revoke execute on function gear.admin_list_invites() from public, anon;
grant execute on function gear.admin_list_invites() to authenticated;

-- Admin: revoke a pending invite. A used or revoked one can't be.
create function gear.admin_revoke_invite(p_invite_id int)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not forge_private.is_app_admin() then
    raise exception 'only an app admin can do this' using errcode = '42501';
  end if;
  if gear.is_caller_suspended() then
    raise exception 'your access to GearForge is paused' using errcode = '42501';
  end if;
  update gear.invite i set revoked_at = pg_catalog.now()
  where i.id = p_invite_id and i.used_at is null and i.revoked_at is null;
  if not found then
    raise exception 'there is no pending invite %', p_invite_id using errcode = '22023';
  end if;
end;
$$;
revoke execute on function gear.admin_revoke_invite(int) from public, anon;
grant execute on function gear.admin_revoke_invite(int) to authenticated;
