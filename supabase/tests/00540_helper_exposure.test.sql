-- forge_private can't be reached through the API. PostgREST only serves the
-- schemas in [api] schemas (checked over HTTP in the task's Verify step);
-- here: anon can't touch the schema at all, and the helpers only answer about
-- the caller, so calling one directly reveals nothing new.
begin;
select plan(8);

select has_schema('forge_private', 'forge_private exists');
select is(has_schema_privilege('anon', 'forge_private', 'usage'), false, 'anon has no usage on forge_private');
select is(has_function_privilege('authenticated', 'forge_private.collection_ancestors(int)', 'execute'), false,
  'authenticated cannot run the internal ancestor walk');
select is(
  (select array_agg(p.proname::text order by p.proname) from pg_catalog.pg_proc p
   where p.pronamespace = 'forge_private'::regnamespace and p.prosecdef and p.provolatile <> 's'
     and has_function_privilege('authenticated', p.oid, 'execute')),
  null, 'every definer helper authenticated can run is stable (it can only read)');

select tests.create_user('x-xena@example.test') as xena \gset
insert into forge.household (name) values ('X') returning id as hh \gset
select tests.authenticate_as(:'xena'::uuid);
select is(forge_private.is_household_member(:hh), false, 'a helper answers only about the caller');
select is(forge_private.is_app_admin(), false, 'is_app_admin() is false for a normal user');
select tests.authenticate_as_anon();
select throws_ok(format($$select forge_private.is_household_member(%s)$$, :hh), '42501', null, 'anon cannot call a helper');
select throws_ok($$select forge_private.is_app_admin()$$, '42501', null, 'anon cannot call is_app_admin()');
select tests.clear_authentication();

select * from finish();
rollback;
