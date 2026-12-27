-- v1.15 (spec 2026-12-26, section 5): the photo files that go with an account.
--
-- Deleting a user takes their row, and a household with no members left goes
-- with everything in it. Files in Storage have no foreign key to any of that,
-- so they would stay. The two Edge Functions that delete an account (they
-- live in Campsites' repo: one login serves both apps) ask here which files
-- to remove first, remove them through the Storage API, and ask again until
-- nothing is left. Only then do they delete the user.
--
-- A file counts when it is in the item-photos bucket, under the folder of a
-- household this person is the only member of. That includes a file whose
-- photo row or item is gone. A household with another member keeps its files.
--
-- Security invoker: only service_role may call it, and that role can read
-- both tables already, so the function lends nobody any rights.
create function gear.account_photo_files(p_profile_id uuid)
returns setof text
language sql
stable
security invoker
set search_path = ''
as $$
  select o.name
  from storage.objects o
  where o.bucket_id = 'item-photos'
    and exists (
      select 1 from forge.household_member m
      where m.profile_id = p_profile_id
        and pg_catalog.starts_with(o.name, m.household_id::text || '/')
        and not exists (
          select 1 from forge.household_member other
          where other.household_id = m.household_id and other.profile_id <> p_profile_id))
  order by o.name collate "C"
  limit 1000;
$$;
comment on function gear.account_photo_files(uuid) is
  'Up to 1,000 item-photos files of the households this person is the only member of: removed before the account is deleted. service_role only.';
revoke execute on function gear.account_photo_files(uuid) from public, anon, authenticated;
grant execute on function gear.account_photo_files(uuid) to service_role;
