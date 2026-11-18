-- GearForge's own rules, checked from the catalog like ForgeDB's 00100, so
-- they hold for every gear table and function later migrations add. Each
-- test lists the offenders, so a failure names exactly what to fix.
begin;
select plan(15);

create temporary view gear_table as
  select c.oid, c.relname, c.relrowsecurity
  from pg_catalog.pg_class c
  where c.relnamespace = 'gear'::regnamespace and c.relkind in ('r', 'p');

create temporary view gear_function as
  select p.oid, p.proname, p.proconfig, p.prosecdef
  from pg_catalog.pg_proc p
  where p.pronamespace = 'gear'::regnamespace;

-- Nothing in public (ADR 0003): ForgeDB's profile table and its sign-up
-- trigger function are the only objects there that any migration made.
select is(
  (select array_agg(c.relname::text order by c.relname collate "C") from pg_catalog.pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p', 'v', 'm', 'f', 'S')
     and c.relname <> 'profile'),
  null, 'public holds no table, view or sequence except ForgeDB''s profile');

select is(
  (select array_agg(p.proname::text order by p.proname collate "C") from pg_catalog.pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname <> 'create_profile_for_auth_user'
     and not exists (select 1 from pg_catalog.pg_depend d
                     where d.classid = 'pg_catalog.pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')),
  null, 'public holds no function except ForgeDB''s sign-up trigger function (extensions aside)');

select is(
  (select array_agg(t.typname::text order by t.typname collate "C") from pg_catalog.pg_type t
   where t.typnamespace = 'public'::regnamespace and t.typtype in ('e', 'd', 'c')
     and t.typrelid = 0),
  null, 'public holds no enum, domain or composite type');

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
  (select array_agg(proname::text order by proname collate "C") from gear_function where prosecdef),
  null, 'no gear function is security definer (ForgeDB''s functions check access; gear runs as the caller)');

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
select is(
  (select array_agg(tablename || ': ' || policyname order by tablename collate "C", policyname collate "C")
   from pg_catalog.pg_policies where schemaname = 'public'),
  array['profile: people read the profiles they are connected to', 'profile: users read their own profile',
        'profile: users update their own profile'],
  'public has no policy except ForgeDB''s three on profile');

select * from finish();
rollback;
