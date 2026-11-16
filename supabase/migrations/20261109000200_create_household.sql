-- Households: who owns things, and who belongs to which household.
-- RLS is enabled on every table here; the policies come with the access
-- helpers in a later migration, and until then API roles see nothing.

-- Shared trigger function: sets audit columns (created_by, updated_by,
-- added_by, shared_by, invited_by, checked_by) from auth.uid(), overriding
-- whatever the client sent. The trigger's arguments name the columns.
-- On insert every named column is set; on update updated_by is set and every
-- other named column keeps its old value. With a null auth.uid() (seeds, the
-- service role) it changes nothing, so they may supply their own values.
create function forge_private.stamp_audit_columns()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_set jsonb := '{}'::jsonb;
  v_col text;
begin
  if v_uid is null then
    return new;
  end if;
  foreach v_col in array tg_argv loop
    if tg_op = 'INSERT' or v_col = 'updated_by' then
      v_set := v_set || pg_catalog.jsonb_build_object(v_col, v_uid);
    else
      v_set := v_set || pg_catalog.jsonb_build_object(v_col, pg_catalog.to_jsonb(old) -> v_col);
    end if;
  end loop;
  return pg_catalog.jsonb_populate_record(new, v_set);
end;
$$;
revoke execute on function forge_private.stamp_audit_columns() from public, anon, authenticated;

create table forge.household (
  id int generated always as identity primary key,
  name text not null check (pg_catalog.btrim(name) <> ''),
  created_by uuid references public.profile (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table forge.household is 'A group of people who own things together.';
comment on constraint household_created_by_fkey on forge.household is
  'set null: an audit column; deleting an account never deletes the household it created.';
create index household_created_by_idx on forge.household (created_by);

create trigger household_touch_updated_at
  before update on forge.household
  for each row execute function forge_private.touch_updated_at();
create trigger household_stamp_audit
  before insert or update on forge.household
  for each row execute function forge_private.stamp_audit_columns('created_by');

create table forge.household_member (
  household_id int not null references forge.household (id) on delete cascade,
  profile_id uuid not null references public.profile (id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'admin', 'member')),
  invited_by uuid references public.profile (id) on delete set null,
  joined_at timestamptz not null default now(),
  primary key (household_id, profile_id)
);
comment on table forge.household_member is 'Membership of a profile in a household, with its role.';
comment on constraint household_member_household_id_fkey on forge.household_member is
  'cascade: a membership means nothing without its household.';
comment on constraint household_member_profile_id_fkey on forge.household_member is
  'cascade: a membership means nothing without its person; the last-owner trigger handles what is left.';
comment on constraint household_member_invited_by_fkey on forge.household_member is
  'set null: an audit column; deleting the inviter keeps the membership.';
create index household_member_profile_id_idx on forge.household_member (profile_id);
create index household_member_invited_by_idx on forge.household_member (invited_by);

create trigger household_member_stamp_audit
  before insert or update on forge.household_member
  for each row execute function forge_private.stamp_audit_columns('invited_by');

create table forge.profile_setting (
  profile_id uuid primary key references public.profile (id) on delete cascade,
  default_household_id int references forge.household (id) on delete set null,
  created_at timestamptz not null default now()
);
comment on table forge.profile_setting is 'Per-person model settings: the default household for new items and collections.';
comment on constraint profile_setting_profile_id_fkey on forge.profile_setting is
  'cascade: settings mean nothing without their person.';
comment on constraint profile_setting_default_household_id_fkey on forge.profile_setting is
  'set null: losing the household unlinks the default; the repoint trigger and ensure_profile() pick a new one.';
create index profile_setting_default_household_id_idx on forge.profile_setting (default_household_id);

-- Last owner: every household keeps at least one owner. Runs after the
-- statement's rows are changed, so a multi-row change is judged as a whole.
-- Exceptions: the household itself is being deleted (its row is gone), and
-- the account is being deleted (the profile row is gone), in which case the
-- oldest admin, else the oldest member, becomes owner, and a household with
-- nobody left is deleted with everything in it.
-- security definer so it judges the real rows, not what the caller can see.
-- Trigger functions can't be called directly (Postgres refuses), so there is
-- no caller to authorize.
create function forge_private.keep_household_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_next uuid;
begin
  if tg_op = 'UPDATE' and (old.role <> 'owner' or new.role = 'owner') then
    return null;
  end if;
  if tg_op = 'DELETE' and old.role <> 'owner' then
    return null;
  end if;
  -- Lock the household row so two concurrent changes can't both pass.
  perform 1 from forge.household h where h.id = old.household_id for update;
  if not found then
    return null;  -- the household is being deleted
  end if;
  if exists (select 1 from forge.household_member m
             where m.household_id = old.household_id and m.role = 'owner') then
    return null;
  end if;
  if tg_op = 'DELETE' and not exists (select 1 from public.profile p where p.id = old.profile_id) then
    -- The account is being deleted.
    select m.profile_id into v_next
    from forge.household_member m
    where m.household_id = old.household_id
    order by (m.role = 'admin') desc, m.joined_at, m.profile_id
    limit 1;
    if v_next is null then
      delete from forge.household h where h.id = old.household_id;
    else
      update forge.household_member m set role = 'owner'
      where m.household_id = old.household_id and m.profile_id = v_next;
    end if;
    return null;
  end if;
  raise exception 'household % must keep at least one owner', old.household_id
    using errcode = '23514';
end;
$$;
revoke execute on function forge_private.keep_household_owner() from public, anon, authenticated;

create trigger household_member_keep_owner
  after update or delete on forge.household_member
  for each row execute function forge_private.keep_household_owner();

-- Default household: when a membership goes, a default that pointed at that
-- household (or was already unlinked by the household's deletion) moves to the
-- person's oldest remaining membership, or null when they have none.
-- security definer so it sees all of the person's memberships.
create function forge_private.repoint_default_household()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update forge.profile_setting s
  set default_household_id = (
    select m.household_id from forge.household_member m
    where m.profile_id = old.profile_id
    order by m.joined_at, m.household_id
    limit 1)
  where s.profile_id = old.profile_id
    and (s.default_household_id = old.household_id or s.default_household_id is null);
  return null;
end;
$$;
revoke execute on function forge_private.repoint_default_household() from public, anon, authenticated;

create trigger household_member_repoint_default
  after delete on forge.household_member
  for each row execute function forge_private.repoint_default_household();

alter table forge.household enable row level security;
alter table forge.household_member enable row level security;
alter table forge.profile_setting enable row level security;

-- Grants: what the API roles may touch at all. RLS decides which rows.
-- No insert on household: forge.create_household() is the only way to make one.
-- No insert on household_member in this phase (Shawn, 2026-11-08): adding a
-- member needs an invite-and-accept step, which is later work. Until then a
-- client could add any profile id it knows to its household without consent.
-- Memberships come only from ensure_profile() and create_household().
grant select, delete on forge.household to authenticated;
grant update (name) on forge.household to authenticated;
grant select, delete on forge.household_member to authenticated;
grant update (role) on forge.household_member to authenticated;
grant select on forge.profile_setting to authenticated;
grant update (default_household_id) on forge.profile_setting to authenticated;
grant all on forge.household, forge.household_member, forge.profile_setting to service_role;
