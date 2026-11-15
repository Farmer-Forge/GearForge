-- Row level security policies for every model table. authenticated only;
-- anon has no grants at all. Table and column grants (earlier migrations)
-- decide which columns a role may touch; these decide which rows.
-- Writes on child tables are judged by the household of the parent row.

-- profile: the own-row policies from the profile migration stay.
create policy "people read the profiles they are connected to" on public.profile
  for select to authenticated
  using (forge_private.can_see_profile(id));

-- household
create policy "members read their households" on forge.household
  for select to authenticated
  using (forge_private.is_household_member(id));
create policy "admins and owners rename their household" on forge.household
  for update to authenticated
  using (forge_private.is_household_member(id, 'admin'))
  with check (forge_private.is_household_member(id, 'admin'));
create policy "owners delete their household" on forge.household
  for delete to authenticated
  using (forge_private.is_household_member(id, 'owner'));

-- household_member
create policy "members read their household's members" on forge.household_member
  for select to authenticated
  using (forge_private.is_household_member(household_id));
-- No insert policy: this phase has no client inserts into household_member (no grant either).
create policy "only owners change a role" on forge.household_member
  for update to authenticated
  using (forge_private.is_household_member(household_id, 'owner'))
  with check (forge_private.is_household_member(household_id, 'owner'));
create policy "owners remove anyone, admins remove admins and members, anyone removes themselves" on forge.household_member
  for delete to authenticated
  using (
    profile_id = (select auth.uid())
    or forge_private.is_household_member(household_id, 'owner')
    or (forge_private.is_household_member(household_id, 'admin') and role in ('admin', 'member')));

-- profile_setting
create policy "people read their own settings" on forge.profile_setting
  for select to authenticated
  using (profile_id = (select auth.uid()));
create policy "people point their default at a household they belong to" on forge.profile_setting
  for update to authenticated
  using (profile_id = (select auth.uid()))
  with check (profile_id = (select auth.uid()) and forge_private.is_household_member(default_household_id));

-- vocabulary: everyone signed in reads it, only app admins write it.
create policy "signed-in users read types" on forge.type for select to authenticated using (true);
create policy "only admins write types" on forge.type for all to authenticated
  using (forge_private.is_app_admin()) with check (forge_private.is_app_admin());
create policy "signed-in users read traits" on forge.trait for select to authenticated using (true);
create policy "only admins write traits" on forge.trait for all to authenticated
  using (forge_private.is_app_admin()) with check (forge_private.is_app_admin());
create policy "signed-in users read trait options" on forge.trait_option for select to authenticated using (true);
create policy "only admins write trait options" on forge.trait_option for all to authenticated
  using (forge_private.is_app_admin()) with check (forge_private.is_app_admin());
create policy "signed-in users read type traits" on forge.type_trait for select to authenticated using (true);
create policy "only admins write type traits" on forge.type_trait for all to authenticated
  using (forge_private.is_app_admin()) with check (forge_private.is_app_admin());
create policy "signed-in users read collection types" on forge.collection_type for select to authenticated using (true);
create policy "only admins write collection types" on forge.collection_type for all to authenticated
  using (forge_private.is_app_admin()) with check (forge_private.is_app_admin());

-- item
-- The row's own household_id is tested first: it is cheap, and it lets an
-- insert ... returning see the new row (a helper that looks the row up can't
-- see it yet).
create policy "people read items they can reach" on forge.item
  for select to authenticated
  using (forge_private.is_household_member(household_id) or forge_private.can_read_item(id));
create policy "members add items to their household" on forge.item
  for insert to authenticated
  with check (forge_private.is_household_member(household_id));
create policy "members edit their household's items" on forge.item
  for update to authenticated
  using (forge_private.is_household_member(household_id))
  with check (forge_private.is_household_member(household_id));
create policy "admins and owners delete their household's items" on forge.item
  for delete to authenticated
  using (forge_private.is_household_member(household_id, 'admin'));

-- item_type, item_trait
create policy "people read the types of items they can reach" on forge.item_type
  for select to authenticated
  using (forge_private.can_read_item(item_id));
create policy "members write the types of their household's items" on forge.item_type
  for all to authenticated
  using (forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_type.item_id)))
  with check (forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_type.item_id)));
create policy "people read the traits of items they can reach" on forge.item_trait
  for select to authenticated
  using (forge_private.can_read_item(item_id));
create policy "members write the traits of their household's items" on forge.item_trait
  for all to authenticated
  using (forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_trait.item_id)))
  with check (forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_trait.item_id)));

-- collection
create policy "people read collections they can reach" on forge.collection
  for select to authenticated
  using (forge_private.is_household_member(household_id) or forge_private.can_read_collection(id));
create policy "members add collections to their household" on forge.collection
  for insert to authenticated
  with check (forge_private.is_household_member(household_id));
create policy "members edit their household's collections" on forge.collection
  for update to authenticated
  using (forge_private.is_household_member(household_id))
  with check (forge_private.is_household_member(household_id));
create policy "admins and owners delete their household's collections" on forge.collection
  for delete to authenticated
  using (forge_private.is_household_member(household_id, 'admin'));

-- collection_trait, item_collection, collection_member
create policy "people read the traits of collections they can reach" on forge.collection_trait
  for select to authenticated
  using (forge_private.can_read_collection(collection_id));
create policy "members write the traits of their household's collections" on forge.collection_trait
  for all to authenticated
  using (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_trait.collection_id)))
  with check (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_trait.collection_id)));
create policy "people read what is in collections they can reach" on forge.item_collection
  for select to authenticated
  using (forge_private.can_read_collection(collection_id));
create policy "members put items in their household's collections" on forge.item_collection
  for all to authenticated
  using (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = item_collection.collection_id)))
  with check (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = item_collection.collection_id)));
create policy "people read what is listed in collections they can reach" on forge.collection_member
  for select to authenticated
  using (forge_private.can_read_collection(parent_collection_id));
create policy "members list collections in their household's collections" on forge.collection_member
  for all to authenticated
  using (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_member.parent_collection_id)))
  with check (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_member.parent_collection_id)));

-- collection_share
create policy "household admins and owners, and the holder, read a share" on forge.collection_share
  for select to authenticated
  using (
    profile_id = (select auth.uid())
    or forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_share.collection_id), 'admin'));
-- No insert policy: this phase has no client inserts into collection_share (no grant either).
create policy "household admins and owners change a share" on forge.collection_share
  for update to authenticated
  using (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_share.collection_id), 'admin'))
  with check (forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_share.collection_id), 'admin'));
create policy "household admins and owners remove a share, and holders remove their own" on forge.collection_share
  for delete to authenticated
  using (
    profile_id = (select auth.uid())
    or forge_private.is_household_member((select c.household_id from forge.collection c where c.id = collection_share.collection_id), 'admin'));

-- collection_check: read only. Writes go through the check-off functions.
create policy "people read checks on collections they can reach" on forge.collection_check
  for select to authenticated
  using (forge_private.can_read_collection(collection_id));
