-- v1.7 (spec 2026-12-12, photos, sections 4 and 5): photos of gear. A row per
-- photo in gear.item_photo; the file in the private Storage bucket
-- item-photos, under <household_id>/<item_id>/<uuid>.jpg. GearForge's own
-- table, in gear (no ForgeDB change).
--
-- Household-only, like gear.item_event (D80): members of the item's household
-- read the rows and the files (a suspended or never-set-up member included,
-- D91); members who are set up and not suspended add, change and delete them.
-- Nobody else: not another household, not a person a collection is shared
-- with, not anon.

create table gear.item_photo (
  id int generated always as identity primary key,
  item_id int not null references forge.item (id) on delete cascade,
  storage_path text not null unique,
  caption text check (char_length(caption) <= 200),
  is_main boolean not null default false,
  created_by uuid default auth.uid() references public.profile (id) on delete set null,
  created_at timestamptz not null default now()
);
comment on table gear.item_photo is 'A photo of an item: the file is in the item-photos bucket at storage_path.';
comment on constraint item_photo_item_id_fkey on gear.item_photo is
  'cascade: a photo means nothing without its item (the app removes its file first).';
comment on constraint item_photo_created_by_fkey on gear.item_photo is
  'set null: an audit column; deleting an account never deletes data.';
create index item_photo_item_id_idx on gear.item_photo (item_id, created_at desc, id desc);
create index item_photo_created_by_idx on gear.item_photo (created_by);
-- At most one main photo per item; the triggers below keep exactly one.
create unique index item_photo_one_main_idx on gear.item_photo (item_id) where is_main;

-- A valid photo path for an item in a household the caller belongs to:
-- <household_id>/<item_id>/<uuid>.jpg, ids as written without leading zeros.
-- A path of any other shape, or an id past int's range, is false, never an
-- error: the case tests each condition before the next one casts anything.
create function gear.is_photo_path_mine(p_path text)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select case
    when p_path is null
      or p_path !~ '^[1-9][0-9]{0,9}/[1-9][0-9]{0,9}/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.jpg$' then false
    when pg_catalog.split_part(p_path, '/', 1)::bigint > 2147483647
      or pg_catalog.split_part(p_path, '/', 2)::bigint > 2147483647 then false
    else exists (
      select 1 from forge.item i
      where i.id = pg_catalog.split_part(p_path, '/', 2)::int
        and i.household_id = pg_catalog.split_part(p_path, '/', 1)::int
        and forge_private.is_household_member(i.household_id))
  end;
$$;
comment on function gear.is_photo_path_mine(text) is 'True when the path is <household_id>/<item_id>/<uuid>.jpg for an item of a household the caller belongs to.';
revoke execute on function gear.is_photo_path_mine(text) from public, anon;
grant execute on function gear.is_photo_path_mine(text) to authenticated, service_role;

-- Every change to an item's photos takes this lock first, so concurrent
-- uploads see each other's rows: the 20 limit and the main photo hold.
create function gear.lock_item_photos(p_item_id int)
returns void
language sql
volatile
security invoker
set search_path = ''
as $$
  select pg_catalog.pg_advisory_xact_lock(20261212, p_item_id);
$$;
comment on function gear.lock_item_photos(int) is 'Serialises changes to one item''s photos for the rest of the transaction.';
revoke execute on function gear.lock_item_photos(int) from public, anon;
grant execute on function gear.lock_item_photos(int) to authenticated, service_role;

-- Insert: at most 20 photos per item, and the first one is the main photo.
create function gear.before_item_photo_insert()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  perform gear.lock_item_photos(new.item_id);
  if (select count(*) from gear.item_photo p where p.item_id = new.item_id) >= 20 then
    raise exception 'An item holds up to 20 photos.' using errcode = '23514';
  end if;
  new.is_main := not exists (select 1 from gear.item_photo p where p.item_id = new.item_id and p.is_main);
  return new;
end;
$$;
revoke execute on function gear.before_item_photo_insert() from public, anon;
create trigger item_photo_before_insert
  before insert on gear.item_photo
  for each row execute function gear.before_item_photo_insert();

-- Update of is_main: making a photo main clears the item's other main photo;
-- the main photo changes only that way, never by unsetting it.
create function gear.before_item_photo_main()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  perform gear.lock_item_photos(new.item_id);
  -- Unsetting is allowed only from this trigger's own update below (depth 2).
  if old.is_main and not new.is_main and pg_catalog.pg_trigger_depth() = 1 then
    raise exception 'Make another photo the main one instead.' using errcode = '23514';
  end if;
  if new.is_main and not old.is_main then
    update gear.item_photo set is_main = false where item_id = new.item_id and is_main and id <> new.id;
  end if;
  return new;
end;
$$;
revoke execute on function gear.before_item_photo_main() from public, anon;
create trigger item_photo_before_main
  before update of is_main on gear.item_photo
  for each row when (old.is_main is distinct from new.is_main)
  execute function gear.before_item_photo_main();

-- Delete: when the main photo goes and its item stays, the newest remaining
-- photo becomes main. An item's own delete cascades: nothing to promote.
-- Another transaction may be deleting that newest photo at the same moment:
-- the update then waits for it and, once it is gone, changes nothing. So the
-- trigger tries again, with a fresh look each time, until a photo is main or
-- none is left (at most 20 tries: an item holds 20).
create function gear.after_item_photo_delete()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if old.is_main and exists (select 1 from forge.item i where i.id = old.item_id) then
    perform gear.lock_item_photos(old.item_id);
    for attempt in 1 .. 20 loop
      exit when exists (select 1 from gear.item_photo q where q.item_id = old.item_id and q.is_main)
             or not exists (select 1 from gear.item_photo q where q.item_id = old.item_id);
      update gear.item_photo set is_main = true
      where id = (select p.id from gear.item_photo p where p.item_id = old.item_id
                  order by p.created_at desc, p.id desc limit 1);
      exit when found;
    end loop;
  end if;
  return null;
end;
$$;
revoke execute on function gear.after_item_photo_delete() from public, anon;
create trigger item_photo_after_delete
  after delete on gear.item_photo
  for each row execute function gear.after_item_photo_delete();

-- Make main and Delete as the app does them: the item's lock first, before
-- any row is touched. A plain update or delete locks its row before its
-- trigger can take the item's lock, so a delete of the main photo and a make
-- main at the same moment could each hold what the other waits for; these two
-- queue behind every other change to the item's photos instead. Both run as
-- the caller, so the row rules below still decide.
create function gear.make_item_photo_main(p_photo_id int)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int;
begin
  select p.item_id into v_item_id from gear.item_photo p where p.id = p_photo_id;
  if v_item_id is not null then
    perform gear.lock_item_photos(v_item_id);
    update gear.item_photo set is_main = true where id = p_photo_id;
  end if;
  if v_item_id is null or not found then
    raise exception 'That photo can''t be changed.' using errcode = '42501';
  end if;
end;
$$;
comment on function gear.make_item_photo_main(int) is 'Makes a photo its item''s main photo, under the item''s lock.';
revoke execute on function gear.make_item_photo_main(int) from public, anon;
grant execute on function gear.make_item_photo_main(int) to authenticated, service_role;

-- A photo already gone, or one the caller may not delete, changes nothing.
create function gear.delete_item_photo(p_photo_id int)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_item_id int;
begin
  select p.item_id into v_item_id from gear.item_photo p where p.id = p_photo_id;
  if v_item_id is not null then
    perform gear.lock_item_photos(v_item_id);
    delete from gear.item_photo where id = p_photo_id;
  end if;
end;
$$;
comment on function gear.delete_item_photo(int) is 'Deletes a photo''s row under its item''s lock (its file is removed first, by the app).';
revoke execute on function gear.delete_item_photo(int) from public, anon;
grant execute on function gear.delete_item_photo(int) to authenticated, service_role;

alter table gear.item_photo enable row level security;

create policy "members read their household's photos" on gear.item_photo
  for select to authenticated
  using (forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));
create policy "members add photos to their household's items" on gear.item_photo
  for insert to authenticated
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended()
              and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id))
              and gear.is_photo_path_mine(storage_path)
              and pg_catalog.split_part(storage_path, '/', 2) = item_id::text);
create policy "members change their household's photos" on gear.item_photo
  for update to authenticated
  using (gear.is_caller_set_up() and not gear.is_caller_suspended()
         and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)))
  with check (gear.is_caller_set_up() and not gear.is_caller_suspended()
              and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));
create policy "members delete their household's photos" on gear.item_photo
  for delete to authenticated
  using (gear.is_caller_set_up() and not gear.is_caller_suspended()
         and forge_private.is_household_member((select i.household_id from forge.item i where i.id = item_id)));

-- Grants name their columns: a photo never moves to another item or file,
-- is_main is the database's on insert, and the times and author are the
-- server's.
grant select, delete on gear.item_photo to authenticated;
grant insert (item_id, storage_path, caption) on gear.item_photo to authenticated;
grant update (caption, is_main) on gear.item_photo to authenticated;

-- The private bucket: JPEG only (the app converts every upload), 5 MB.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('item-photos', 'item-photos', false, 5242880, array['image/jpeg']);

-- The bucket's files: read by the household's members; uploaded and deleted
-- by members who are set up and not suspended; never overwritten (no update).
create policy "members read their household's item photo files" on storage.objects
  for select to authenticated
  using (bucket_id = 'item-photos' and gear.is_photo_path_mine(name));
create policy "members upload their household's item photo files" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'item-photos' and gear.is_caller_set_up() and not gear.is_caller_suspended()
              and gear.is_photo_path_mine(name));
create policy "members delete their household's item photo files" on storage.objects
  for delete to authenticated
  using (bucket_id = 'item-photos' and gear.is_caller_set_up() and not gear.is_caller_suspended()
         and gear.is_photo_path_mine(name));
