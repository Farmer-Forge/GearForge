-- GearForge's own rules, checked from the catalog like ForgeDB's 00100, so
-- they hold for every gear table and function later migrations add. Each
-- test lists the offenders, so a failure names exactly what to fix.
-- v1.1 (spec 2026-11-21, section 4): test 9 names the only gear functions
-- that may be security definer (the admin functions and redeem_invite), and
-- tests 16 to 19 hold those to their rules: the check comes first, before
-- anything else runs (no default in a declare section, no block before it),
-- and only authenticated may call them.
-- v1.9 (spec 2026-12-15, section 4): one trigger function may be security
-- definer too, gear.clear_item_ticks. It runs when an item goes, with nobody
-- signed in when an account is deleted, so it can't refuse a signed-out
-- caller and nobody may call it: tests 17 and 19 leave it out, and test 20
-- holds it to its own rule instead.
-- v1.10 (spec 2026-12-20, sections 5 to 7): the eleven library admin
-- functions, gear.admin_check_start_over and gear.admin_start_over join the
-- list in test 9. They are
-- admin functions, so tests 16 to 19 hold them to the same rules.
-- v1.16 (spec 2026-12-28, section 3): gear.admin_waiting_people joins them.
begin;
select plan(20);

create temporary view gear_table as
  select c.oid, c.relname, c.relrowsecurity
  from pg_catalog.pg_class c
  where c.relnamespace = 'gear'::regnamespace and c.relkind in ('r', 'p');

create temporary view gear_function as
  select p.oid, p.proname, p.proconfig, p.prosecdef, p.proacl, p.prosrc, l.lanname
  from pg_catalog.pg_proc p
  join pg_catalog.pg_language l on l.oid = p.prolang
  where p.pronamespace = 'gear'::regnamespace;

-- The only gear functions that may run as their owner (spec section 4).
create temporary table definer_allowed (proname text primary key);
insert into definer_allowed values
  ('admin_add_type'), ('admin_create_invite'), ('admin_list_invites'), ('admin_list_types'),
  ('admin_rename_type'), ('admin_report'), ('admin_revoke_invite'), ('admin_set_admin'),
  ('admin_set_suspended'), ('admin_users'), ('redeem_invite'),
  -- v1.10: the library admin functions and Start over.
  ('admin_add_kit_entry'), ('admin_add_kit_template'), ('admin_add_library_item'), ('admin_check_start_over'), ('admin_list_library_items'),
  ('admin_move_kit_entry'), ('admin_remove_kit_entry'), ('admin_set_kit_template_active'),
  ('admin_set_library_item_active'), ('admin_start_over'), ('admin_update_kit_entry'),
  ('admin_update_kit_template'), ('admin_update_library_item'),
  -- v1.16: the people waiting for an invite.
  ('admin_waiting_people');
-- The only one of them that is a trigger function (v1.9).
create temporary table definer_trigger (proname text primary key);
insert into definer_trigger values ('clear_item_ticks');

-- Nothing in public (ADR 0003): ForgeDB's profile table and its sign-up
-- trigger function are the only objects there that any migration made.
-- These four checks (tests 1 to 3 here, test 15 below) hold in GearForge's own
-- database, where GearForge's migrations are the only ones. In the shared
-- project's copy (the outdoor-db repo: Campsites' migrations too), public is
-- Campsites', so they skip, saying so. GearForge's own gate still runs them
-- on every PR, on the same migration files (2026-12-17, Stage A).
create temporary view shared_project as
  select to_regclass('public.campgrounds') is not null as is_shared;

select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(c.relname::text order by c.relname collate "C") from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and c.relname <> 'profile'),
  null, 'public holds no table, view or sequence except ForgeDB''s profile') end;

select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname <> 'create_profile_for_auth_user'
     and not exists (select 1 from pg_catalog.pg_depend d
                     where d.classid = 'pg_catalog.pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')),
  null, 'public holds no function except ForgeDB''s sign-up trigger function (extensions aside)') end;

select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(t.typname::text order by t.typname collate "C") from pg_catalog.pg_type t
   where t.typnamespace = 'public'::regnamespace and t.typtype in ('e', 'd', 'c')
     and t.typrelid = 0),
  null, 'public holds no enum, domain or composite type') end;

select is(
  (select array_agg(relname::text order by relname collate "C") from gear_table where not relrowsecurity),
  null, 'every gear table has row level security enabled');

select is(
  (select array_agg(relname::text order by relname collate "C") from gear_table
   where has_table_privilege('anon', oid, 'select, insert, update, delete, truncate, references, trigger')),
  null, 'anon has no privilege on any gear table');

select ok(not has_schema_privilege('anon', 'gear', 'usage'), 'anon has no usage on gear');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where proconfig is null or not ('search_path=""' = any (proconfig))),
  null, 'every gear function sets search_path to an empty string');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where has_function_privilege('anon', oid, 'execute')),
  null, 'anon can execute no gear function');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname not in (select d.proname from definer_allowed d union all select t.proname from definer_trigger t)),
  null, 'no gear function is security definer except the admin functions, redeem_invite and the one trigger function');

select is(
  (select array_agg(t.relname || '.' || c.conname order by t.relname collate "C", c.conname collate "C")
   from pg_catalog.pg_constraint c join gear_table t on t.oid = c.conrelid
   where c.contype = 'f' and obj_description(c.oid, 'pg_constraint') is null),
  null, 'every gear foreign key has a comment saying why it cascades, blocks or unlinks');

select is(
  (select array_agg(t.relname || '.' || c.conname order by t.relname collate "C", c.conname collate "C")
   from pg_catalog.pg_constraint c join gear_table t on t.oid = c.conrelid
   where c.contype = 'f'
     and not exists (select 1 from pg_catalog.pg_index i
                     where i.indrelid = c.conrelid and i.indkey[0] = c.conkey[1])),
  null, 'every gear foreign key column leads some index');

select is(
  (select array_agg(t.relname::text order by t.relname collate "C") from gear_table t
   where not exists (
     select 1 from pg_catalog.pg_attribute a
     join pg_catalog.pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
     where a.attrelid = t.oid and not a.attisdropped and a.attnotnull and a.attname = 'created_at'
       and a.atttypid = 'timestamptz'::regtype and pg_get_expr(d.adbin, d.adrelid) = 'now()')
     or (exists (select 1 from pg_catalog.pg_attribute a
                 where a.attrelid = t.oid and a.attname = 'updated_at' and not a.attisdropped)
         and not exists (select 1 from pg_catalog.pg_trigger g
                         where g.tgrelid = t.oid and g.tgname = t.relname || '_touch_updated_at'))),
  null, 'every gear table has created_at, and a touch trigger when it has updated_at');

select is(
  (select array_agg(t.relname || '.' || a.attname order by t.relname collate "C", a.attname collate "C")
   from gear_table t join pg_catalog.pg_attribute a on a.attrelid = t.oid
   where not a.attisdropped and a.attnum > 0 and a.attname in ('created_at', 'updated_at')
     and (has_column_privilege('authenticated', t.oid, a.attnum, 'insert')
          or has_column_privilege('authenticated', t.oid, a.attnum, 'update'))),
  null, 'authenticated can neither insert nor update a gear creation or update time');

select is(
  (select array_agg(t.relname || '.' || a.attname order by t.relname collate "C", a.attname collate "C")
   from gear_table t join pg_catalog.pg_attribute a on a.attrelid = t.oid
   where t.relname ~ 's$'
      or (a.atttypid = 'boolean'::regtype and not a.attisdropped and a.attnum > 0 and a.attname !~ '^(is|has)_')),
  null, 'no gear table name is plural, and every boolean column starts with is_ or has_');

-- Nothing in public, policies too: the only ones are ForgeDB's three on profile.
select case when (select is_shared from shared_project)
  then skip('shared project: public is Campsites''; GearForge''s own gate checks this', 1)
  else is(
  (select array_agg(tablename || ': ' || policyname order by tablename collate "C", policyname collate "C")
   from pg_catalog.pg_policies where schemaname = 'public'),
  array['profile: people read the profiles they are connected to', 'profile: users read their own profile',
        'profile: users update their own profile'],
  'public has no policy except ForgeDB''s three on profile') end;

-- v1.1: the rules for the security definer functions. The declare section
-- may hold only plain declarations (a name and a type: no default and no
-- block), so nothing can run before the checks.
select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname like 'admin\_%'
     and (lanname <> 'plpgsql'
          or pg_catalog.regexp_replace(prosrc, '\s+', ' ', 'g') !~
             '^ ?(declare( [a-z_][a-z0-9_]* [a-z0-9_.\[\]]+;)+ )?begin if not forge_private\.is_app_admin\(\) then raise exception ''[^'']*'' using errcode = ''42501''; end if; if gear\.is_caller_suspended\(\) then raise exception ''[^'']*'' using errcode = ''42501''; end if;')),
  null, 'every security definer admin function starts with the admin check, then the suspended check, before anything else runs');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname not like 'admin\_%' and proname not in (select t.proname from definer_trigger t)
     and (lanname <> 'plpgsql'
          or pg_catalog.regexp_replace(prosrc, '\s+', ' ', 'g') !~
             '^ ?(declare( [a-z_][a-z0-9_]* [a-z0-9_.\[\]]+;)+ )?begin if auth\.uid\(\) is null then raise exception ''[^'']*'' using errcode = ''42501''; end if;')),
  null, 'every other security definer gear function starts by refusing a caller who isn''t signed in');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where proacl is null
      or exists (select 1 from pg_catalog.aclexplode(proacl) a where a.grantee = 0 and a.privilege_type = 'EXECUTE')),
  null, 'no gear function can be executed by PUBLIC (execute is revoked, then granted by name)');

select is(
  (select array_agg(proname::text order by proname collate "C") from gear_function
   where prosecdef and proname not in (select t.proname from definer_trigger t)
     and not has_function_privilege('authenticated', oid, 'execute')),
  null, 'authenticated can execute every security definer gear function (anon can''t: test 8)');

select is(
  (select string_agg(p.proname || ' returns ' || pg_catalog.format_type(p.prorettype, null)
                     || case when has_function_privilege('authenticated', p.oid, 'execute') then ', callable' else ', not callable' end, '; ')
   from pg_catalog.pg_proc p
   where p.pronamespace = 'gear'::regnamespace and p.prosecdef and p.proname in (select t.proname from definer_trigger t)),
  'clear_item_ticks returns trigger, not callable',
  'the one security definer trigger function is only a trigger, and no API role can call it');

select * from finish();
rollback;
