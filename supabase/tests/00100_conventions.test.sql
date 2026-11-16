-- Rules every table and function in the model must keep, checked from the
-- catalog, so they hold for tables added by later migrations too. Each test
-- lists the offenders, so a failure names exactly what to fix.
-- The model's tables: everything in forge, plus public.profile.
begin;
select plan(13);

create temporary view model_table as
  select c.oid, n.nspname, c.relname, c.relrowsecurity
  from pg_catalog.pg_class c
  join pg_catalog.pg_namespace n on n.oid = c.relnamespace
  where c.relkind in ('r', 'p')
    and (n.nspname = 'forge' or (n.nspname = 'public' and c.relname = 'profile'));

create temporary view model_function as
  select p.oid, n.nspname, p.proname, p.proconfig, p.prosecdef
  from pg_catalog.pg_proc p
  join pg_catalog.pg_namespace n on n.oid = p.pronamespace
  where n.nspname in ('forge', 'forge_private')
     or (n.nspname = 'public' and p.proname = 'create_profile_for_auth_user');

select ok((select count(*) from model_table where nspname = 'public') = 1, 'public.profile exists');

select is(
  (select array_agg(nspname || '.' || relname order by relname) from model_table where not relrowsecurity),
  null, 'every model table has row level security enabled');

select is(
  (select array_agg(nspname || '.' || relname order by relname) from model_table
   where has_table_privilege('anon', oid, 'select, insert, update, delete, truncate, references, trigger')),
  null, 'anon has no privilege on any model table');

select is(
  (select array_agg(nspname order by nspname) from pg_catalog.pg_namespace
   where nspname in ('forge', 'forge_private') and has_schema_privilege('anon', oid, 'usage')),
  null, 'anon has no usage on forge or forge_private');

select is(
  (select array_agg(nspname || '.' || proname order by proname) from model_function
   where proconfig is null or not ('search_path=""' = any (proconfig))),
  null, 'every model function sets search_path to an empty string');

select is(
  (select array_agg(nspname || '.' || proname order by proname) from model_function
   where has_function_privilege('anon', oid, 'execute')),
  null, 'anon can execute no model function (execute is revoked from public)');

select is(
  (select array_agg(t.relname || '.' || c.conname order by t.relname, c.conname)
   from pg_catalog.pg_constraint c join model_table t on t.oid = c.conrelid
   where c.contype = 'f' and obj_description(c.oid, 'pg_constraint') is null),
  null, 'every foreign key has a comment saying why it cascades, blocks or unlinks');

select is(
  (select array_agg(t.relname || '.' || c.conname order by t.relname, c.conname)
   from pg_catalog.pg_constraint c join model_table t on t.oid = c.conrelid
   where c.contype = 'f'
     and not exists (
       select 1 from pg_catalog.pg_index i
       where i.indrelid = c.conrelid and i.indkey[0] = c.conkey[1])),
  null, 'every foreign key column leads some index');

select is(
  (select array_agg(t.relname order by t.relname) from model_table t
   where exists (select 1 from pg_catalog.pg_attribute a
                 where a.attrelid = t.oid and a.attname = 'updated_at' and not a.attisdropped)
     and not exists (select 1 from pg_catalog.pg_trigger g
                     where g.tgrelid = t.oid and g.tgname = t.relname || '_touch_updated_at')),
  null, 'every table with updated_at has a <table>_touch_updated_at trigger');

-- created_at, or the one creation time the spec names for a link table
-- (joined_at, added_at, shared_at, checked_at), as timestamptz not null default now().
select is(
  (select array_agg(t.relname order by t.relname) from model_table t
   where not exists (
     select 1 from pg_catalog.pg_attribute a
     join pg_catalog.pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
     where a.attrelid = t.oid and not a.attisdropped and a.attnotnull
       and a.attname in ('created_at', 'joined_at', 'added_at', 'shared_at', 'checked_at')
       and a.atttypid = 'timestamptz'::regtype
       and pg_get_expr(d.adbin, d.adrelid) = 'now()')),
  null, 'every table records when a row was created');

select is(
  (select array_agg(relname order by relname) from model_table where relname ~ 's$'),
  null, 'no table name is plural');

select is(
  (select array_agg(t.relname || '.' || a.attname order by t.relname, a.attname)
   from model_table t join pg_catalog.pg_attribute a on a.attrelid = t.oid
   where a.atttypid = 'boolean'::regtype and not a.attisdropped and a.attnum > 0
     and a.attname !~ '^(is|has)_'
     and a.attname <> 'value_bool'),  -- a trait value column named by the spec, not a flag
  null, 'every boolean column starts with is_ or has_');

-- Times the model's rules depend on (joined_at picks who inherits a household
-- and which household becomes the default) are the server's, never the client's.
select is(
  (select array_agg(t.relname || '.' || a.attname order by t.relname, a.attname)
   from model_table t join pg_catalog.pg_attribute a on a.attrelid = t.oid
   where not a.attisdropped and a.attnum > 0
     and a.attname in ('created_at', 'updated_at', 'joined_at', 'added_at', 'shared_at', 'checked_at')
     and (has_column_privilege('authenticated', t.oid, a.attnum, 'insert')
          or has_column_privilege('authenticated', t.oid, a.attnum, 'update'))),
  null, 'authenticated can neither insert nor update any creation or update time');

select * from finish();
rollback;
