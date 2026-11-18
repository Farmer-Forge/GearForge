-- gear.profile_setting: one person's GearForge settings. v1 holds only the
-- weight unit the app displays (spec section 6). Weights are always stored in
-- grams, whatever this says. A missing row means the defaults: the app creates
-- the row in first-time setup, and reads "no row" as "not set up yet".

create table gear.profile_setting (
  profile_id uuid primary key references public.profile (id) on delete cascade,
  weight_unit text not null default 'imperial' check (weight_unit in ('metric', 'imperial')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on table gear.profile_setting is 'One person''s GearForge settings: the weight unit the app displays.';
comment on constraint profile_setting_profile_id_fkey on gear.profile_setting is
  'cascade: settings mean nothing without their person, so deleting the account deletes them.';

-- ForgeDB's shared touch trigger function (copied model, unchanged).
create trigger profile_setting_touch_updated_at
  before update on gear.profile_setting
  for each row execute function forge_private.touch_updated_at();

alter table gear.profile_setting enable row level security;

create policy "people read their own unit setting" on gear.profile_setting
  for select to authenticated
  using (profile_id = (select auth.uid()));
create policy "people create their own unit setting" on gear.profile_setting
  for insert to authenticated
  with check (profile_id = (select auth.uid()));
create policy "people change their own unit setting" on gear.profile_setting
  for update to authenticated
  using (profile_id = (select auth.uid()))
  with check (profile_id = (select auth.uid()));
-- No delete policy and no delete grant: a setting is changed, never removed.

-- Grants name their columns, so the times are always the server's and
-- profile_id can't be changed after insert. anon gets nothing.
revoke all on table gear.profile_setting from public, anon, authenticated;
grant select on gear.profile_setting to authenticated;
grant insert (profile_id, weight_unit) on gear.profile_setting to authenticated;
grant update (weight_unit) on gear.profile_setting to authenticated;
grant all on table gear.profile_setting to service_role;
